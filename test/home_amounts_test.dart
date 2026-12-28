import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/database/app_database.dart' hide Member;
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/domain/repositories/profile_repository.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_register_providers.dart';
import 'package:mobile/features/home/presentation/pages/home_page.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:mobile/features/onboarding/presentation/providers/welcome_provider.dart';
import 'package:mobile/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

class _MockProfile extends Mock implements ProfileRepository {}

class _SignedIn extends Auth {
  _SignedIn(this._member);

  final Member _member;

  @override
  Future<AuthStatus> build() async => AuthAuthenticated(
    const User(id: 'u1', phoneNumber: '+2250700000001'),
    member: _member,
  );
}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique', isSubjectToVat: false);
}

class _NoSync extends SyncOrchestrator {
  @override
  SyncStatus build() => const SyncStatusIdle();
}

/// Montants de l'accueil par rôle, de la base locale jusqu'à l'écran : les
/// calculs et les droits ne dépendent pas de la mise en page.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);

  Future<void> sale(
    AppDatabase db,
    String id, {
    required String member,
    required String method,
    required DateTime at,
    required int quantity,
    required int unitPrice,
    required int cost,
  }) async {
    final total = '${quantity * unitPrice}';
    await db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            id: id,
            receiptNumber: 0,
            totalAmount: total,
            vatAmount: '0',
            paymentMethod: method,
            createdAt: at,
            performedByMemberId: Value(member),
          ),
        );
    await db
        .into(db.saleItems)
        .insert(
          SaleItemsCompanion.insert(
            id: 'item-$id',
            saleId: id,
            productId: 'p1',
            productName: 'Riz',
            unitPrice: '$unitPrice',
            quantity: quantity,
            lineTotal: total,
            purchaseUnitPrice: Value('$cost'),
          ),
        );
  }

  Future<void> seed(AppDatabase db) async {
    // 10 000 : la vente du propriétaire.
    await sale(
      db,
      'owner',
      member: 'o1',
      method: 'cash',
      at: today,
      quantity: 2,
      unitPrice: 5000,
      cost: 4000,
    );
    // 6 000 + 2 500 : les ventes de Koffi.
    await sale(
      db,
      'koffi-1',
      member: 'c1',
      method: 'wave',
      at: today,
      quantity: 3,
      unitPrice: 2000,
      cost: 1500,
    );
    await sale(
      db,
      'koffi-2',
      member: 'c1',
      method: 'cash',
      at: today.add(const Duration(seconds: 1)),
      quantity: 1,
      unitPrice: 2500,
      cost: 2000,
    );
    // Hier, à minuit : toujours avant « la même heure ».
    await sale(
      db,
      'yesterday',
      member: 'o1',
      method: 'cash',
      at: yesterday,
      quantity: 2,
      unitPrice: 5000,
      cost: 4000,
    );
    // Un article à 5 000 rendu et remis en rayon.
    await db
        .into(db.saleReturns)
        .insert(
          SaleReturnsCompanion.insert(
            id: 'r1',
            saleId: 'owner',
            reason: 'other',
            refundMethod: 'cash',
            refundAmount: '5000',
            createdAt: today,
            performedByMemberId: const Value('o1'),
          ),
        );
    await db
        .into(db.saleReturnItems)
        .insert(
          SaleReturnItemsCompanion.insert(
            id: 'ri1',
            returnId: 'r1',
            saleItemId: 'item-owner',
            quantity: 1,
            condition: 'resellable',
            restocked: true,
            refundAmount: '5000',
          ),
        );
  }

  Future<void> pump(WidgetTester tester, Member member) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await seed(db);
    final profile = _MockProfile();
    when(profile.firstStepsHidden).thenAnswer((_) async => true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _SignedIn(member)),
          profileRepositoryProvider.overrideWithValue(profile),
          storeConfigProvider.overrideWith(_Store.new),
          welcomePendingProvider.overrideWith((ref) async => false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
          syncOrchestratorProvider.overrideWith(_NoSync.new),
          activeCashSessionProvider.overrideWith((ref) => Stream.value(null)),
          localCashSessionHistoryProvider.overrideWith(
            (ref) => Stream.value(const []),
          ),
          stockProductsProvider.overrideWith((ref) => Stream.value(const [])),
          homeLowStockProvider.overrideWith((ref) => Stream.value(const [])),
          salesRepositoryProvider.overrideWithValue(
            SalesRepositoryImpl(
              db: db,
              syncQueue: SyncQueueRepository(db: db),
              dio: Dio(),
            ),
          ),
        ],
        retry: (_, _) => null,
        child: MaterialApp(theme: AppTheme.light(), home: const HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Démonte la page : les flux de la base et les minuteurs s'arrêtent.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  String money(int amount) => formatAmount(Decimal.fromInt(amount));

  for (final (role, member) in [
    (
      'propriétaire',
      const Member(
        id: 'o1',
        displayName: 'Awa',
        role: 'owner',
        credentialVersion: 1,
        pinSet: true,
      ),
    ),
    (
      'gérant',
      const Member(
        id: 'm1',
        displayName: 'Mariam',
        role: 'manager',
        credentialVersion: 1,
        pinSet: true,
        permissions: {
          AppPermission.salesCreate,
          AppPermission.salesViewAll,
          AppPermission.salesViewOwn,
          AppPermission.cashOpen,
        },
      ),
    ),
  ]) {
    testWidgets('$role : les ventes de toute la boutique', (tester) async {
      await pump(tester, member);
      // 18 500 vendus, 5 000 remboursés.
      expect(find.text('${money(13500)} FCFA'), findsOneWidget);
      expect(
        find.text('net de ${money(5000)} FCFA remboursés'),
        findsOneWidget,
      );
      // Brut contre brut : 18 500 contre 10 000.
      expect(find.textContaining('85 % de plus qu’hier à'), findsOneWidget);
      // (10 000 − 8 000) + (6 000 − 4 500) + (2 500 − 2 000) − 1 000 rendus.
      expect(find.text(money(3000)), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text(money(6167)), findsOneWidget);
      await unmount(tester);
    });
  }

  testWidgets('caissier : ses ventes du jour, rien de la boutique', (
    tester,
  ) async {
    await pump(
      tester,
      const Member(
        id: 'c1',
        displayName: 'Koffi',
        role: 'cashier',
        credentialVersion: 1,
        pinSet: true,
        permissions: {
          AppPermission.salesCreate,
          AppPermission.salesViewOwn,
          AppPermission.cashOpen,
          AppPermission.cashClose,
        },
      ),
    );
    expect(find.text('${money(8500)} FCFA'), findsOneWidget);
    expect(find.text('2 ventes, dernière vente à 00:00'), findsOneWidget);
    expect(find.text('Vente en attente'), findsNWidgets(2));
    expect(find.text(money(6000)), findsOneWidget);
    expect(find.text(money(2500)), findsOneWidget);
    for (final hidden in ['13', '18', '10', '3']) {
      expect(find.textContaining('$hidden\u202f'), findsNothing);
    }
    expect(find.textContaining('hier'), findsNothing);
    expect(find.textContaining('Bénéfice'), findsNothing);
    await unmount(tester);
  });
}
