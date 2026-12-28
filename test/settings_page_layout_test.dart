import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/widgets/amount_display.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/auth/domain/entities/account_email.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/account_email_provider.dart';
import 'package:mobile/features/auth/providers/seller_profile_provider.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/settings/presentation/pages/rejected_operations_page.dart';
import 'package:mobile/features/settings/presentation/pages/settings_page.dart';
import 'package:mobile/features/settings/presentation/widgets/receipt_settings_sheet.dart';

import 'permission_fixtures.dart';
import 'under_bar_harness.dart';

class _Authenticated extends Auth {
  @override
  Future<AuthStatus> build() async =>
      const AuthAuthenticated(User(id: 'u1', phoneNumber: '+2250700000000'));
}

class _Seller extends SellerProfile {
  @override
  Future<String?> build() async => 'Awa Koné';
}

/// Email non confirmé et long : la ligne la plus chargée.
class _UnverifiedEmail extends AccountEmailStatus {
  @override
  Future<AccountEmail> build() async => const AccountEmail(
    email: 'awa.kone.boutique.cocody.angre@example.com',
    isVerified: false,
  );
}

/// Synchro figée (pas de timers ni d'appels réseau).
class _IdleSync extends SyncOrchestrator {
  @override
  SyncStatus build() =>
      SyncStatusIdle(lastSyncAt: DateTime(2026, 9, 27, 14, 32));
}

const _store = Store(
  name: 'Boutique Chez Awa — Cocody Angré 8e tranche',
  address: 'Rue des Jardins, près de la pharmacie, Abidjan',
  ncc: '1234567A',
  isSubjectToVat: false,
  receiptFooterText: 'Ouvert 7j/7 de 7h à 22h — Tél. 07 00 00 00 00',
);

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async => _store;
}

class _MockCashRegister extends Mock implements CashRegisterRepository {}

Future<void> pump(
  WidgetTester tester,
  Widget home,
  ThemeData theme, {
  GoRouter? router,
  List<RejectedOperation> rejected = const [],
  Override? permissions,
}) async {
  // Caisse fermée : la déconnexion reste possible
  // (`cash_register_guards_test.dart` couvre le refus).
  final cash = _MockCashRegister();
  when(cash.getActiveSession).thenAnswer((_) async => null);
  when(cash.hasPendingCashOperations).thenAnswer((_) async => false);
  when(cash.hasCloseAwaitingNote).thenAnswer((_) async => false);
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  FlutterSecureStorage.setMockInitialValues({
    'printer_mac': 'AA:BB:CC',
    'printer_name': 'Goojprt PT-210 comptoir principal',
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_Authenticated.new),
        storeConfigProvider.overrideWith(_Store.new),
        sellerProfileProvider.overrideWith(_Seller.new),
        accountEmailStatusProvider.overrideWith(_UnverifiedEmail.new),
        syncOrchestratorProvider.overrideWith(_IdleSync.new),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(3)),
        rejectedOperationsProvider.overrideWith(
          (ref) => Stream.value(rejected),
        ),
        cashRegisterRepositoryProvider.overrideWithValue(cash),
        ?permissions,
      ],
      child: router == null
          ? MaterialApp(theme: theme, home: home)
          : MaterialApp.router(theme: theme, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('paramètres, thème $name', (tester) async {
      await pump(tester, const SettingsPage(), theme);
      expect(tester.takeException(), isNull);
      expect(find.text('Commerce'), findsOneWidget);
      // Aucun refus : pas de tuile.
      expect(find.text('Opérations refusées'), findsNothing);
      // La file mêle ventes, retours, produits et caisse.
      expect(find.text('3 modifications en attente'), findsOneWidget);
      // Propriétaire : employés, activité et appareils regroupés dans
      // « Équipe ».
      await tester.scrollUntilVisible(find.text('Équipe'), 200);
      expect(find.text('Employés, activité, appareils'), findsOneWidget);
      expect(find.text('Activité'), findsNothing);
      expect(find.text('Appareils'), findsNothing);
      await tester.scrollUntilVisible(find.text('Se déconnecter'), 200);
      expect(
        find.text('+225 07 00 00 00 00 · Vendeur : Awa Koné'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Déconnexion avec ventes en attente : avertissement explicite.
      await tester.ensureVisible(find.text('Se déconnecter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se déconnecter'));
      await tester.pumpAndSettle();
      expect(find.textContaining('elles seront effacées'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('gérant avec activity.view : tuile « Activité », pas '
        'd’« Équipe », thème $name', (tester) async {
      await pump(
        tester,
        const SettingsPage(),
        theme,
        permissions: onlyPermissionsOverride({AppPermission.activityView}),
      );
      await tester.scrollUntilVisible(find.text('Activité'), 200);
      expect(find.text('Activité'), findsOneWidget);
      expect(find.text('Équipe'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('« Synchronisation » ouvre l’écran détaillé, thème $name', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SettingsPage()),
          GoRoute(
            path: Routes.syncStatus,
            builder: (_, _) => const Text('écran synchro'),
          ),
        ],
      );
      await pump(tester, const SizedBox(), theme, router: router);
      await tester.tap(find.text('Synchronisation'));
      await tester.pumpAndSettle();
      expect(find.text('écran synchro'), findsOneWidget);
    });

    testWidgets('opérations refusées : tuile et écran, thème $name', (
      tester,
    ) async {
      final rejected = [
        RejectedOperation(
          entityType: 'sale',
          entityId: 's1',
          code: 'member_disabled',
          createdAt: DateTime(2026, 12, 1, 9, 30),
          amount: Decimal.parse('12500'),
        ),
      ];
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SettingsPage()),
          GoRoute(
            path: Routes.rejectedOperations,
            builder: (_, _) => const RejectedOperationsPage(),
          ),
        ],
      );
      await pump(
        tester,
        const SizedBox(),
        theme,
        router: router,
        rejected: rejected,
      );
      await tester.scrollUntilVisible(find.text('Opérations refusées'), 200);
      expect(find.text('1 opération non enregistrée'), findsOneWidget);

      await tester.ensureVisible(find.text('Opérations refusées'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Opérations refusées'));
      await tester.pumpAndSettle();
      expect(find.text('Vente'), findsOneWidget);
      expect(find.text('Membre désactivé'), findsOneWidget);
      expect(
        tester.widget<AmountDisplay>(find.byType(AmountDisplay)).amount,
        Decimal.parse('12500'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('feuille Reçus avec aperçu, thème $name', (tester) async {
      await pump(
        tester,
        const Scaffold(body: ReceiptSettingsSheet(store: _store)),
        theme,
      );
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'Merci, à bientôt !');
      await tester.pump();
      // Le texte apparaît dans le champ et dans l'aperçu du ticket.
      expect(find.text('Merci, à bientôt !'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sous la barre d’iPhone : la fin des Paramètres reste visible', (
    tester,
  ) async {
    await pump(tester, const SettingsPage(), AppTheme.light());
    await expectEndsAboveTabBar(tester, find.byType(ListView).first);
  });
}
