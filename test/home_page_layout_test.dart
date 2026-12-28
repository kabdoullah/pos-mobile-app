import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:mobile/features/activity/presentation/providers/activity_providers.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/domain/repositories/profile_repository.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_summary.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_register_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/home/presentation/pages/home_page.dart';
import 'package:mobile/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/home/presentation/widgets/today_summary.dart';
import 'package:mobile/features/onboarding/presentation/providers/welcome_provider.dart';
import 'package:mobile/features/sales/domain/entities/margin_summary.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/entities/sale_item_brief.dart';
import 'permission_fixtures.dart';
import 'under_bar_harness.dart';

/// Évite que l'orchestrateur de synchro (écouté par la pastille réseau)
/// initialise la vraie authentification.
class _MockProfile extends Mock implements ProfileRepository {}

class _NoAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthUnauthenticated();
}

/// Session déverrouillée par [member] ; compte les verrouillages.
class _Unlocked extends Auth {
  _Unlocked(this.member);

  final Member member;
  int locks = 0;

  @override
  Future<AuthStatus> build() async => AuthAuthenticated(
    const User(id: 'u1', phoneNumber: '+2250700000000'),
    member: member,
  );

  @override
  void lock() => locks++;
}

const _cashierMember = Member(
  id: 'c1',
  displayName: 'Koffi',
  role: 'cashier',
  credentialVersion: 1,
  pinSet: true,
);

/// Caissier : vend et voit sa caisse, pas les ventes des autres (TD-6).
final _cashierPermissions = onlyPermissionsOverride({
  AppPermission.salesCreate,
  AppPermission.salesViewOwn,
  AppPermission.cashOpen,
  AppPermission.cashClose,
});

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async => const Store(
    name: 'Boutique Chez Awa — Cocody Angré 8e tranche',
    isSubjectToVat: false,
  );
}

Product product(String name, int stock, {int? min}) => Product(
  id: name,
  name: name,
  sellingPrice: Decimal.fromInt(500),
  currentStock: stock,
  minStock: min,
  updatedAt: DateTime(2026),
);

Sale sale(int receipt, String total) => Sale(
  discountAmount: Decimal.zero,
  id: 'sale-$receipt',
  receiptNumber: receipt,
  totalAmount: Decimal.parse(total),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 9, 27, 19, 42),
);

Decimal d(String value) => Decimal.parse(value);

final openSession = CashSession(
  id: 's1',
  deviceId: 'device-1',
  status: CashSessionStatus.open,
  openingAmount: d('10000'),
  openedAt: DateTime(2026, 11, 11, 7, 45),
  syncStatus: CashSyncStatus.synced,
  serverRecalculated: false,
);

final closedSession = openSession.copyWith(
  id: 's0',
  status: CashSessionStatus.closed,
  countedAmount: d('47000'),
  closedAt: DateTime.now().subtract(const Duration(days: 1)),
);

/// Sync simulée dans un état figé (erreur pour l'alerte d'envoi).
class _Sync extends SyncOrchestrator {
  _Sync(this.status);

  final SyncStatus status;

  @override
  SyncStatus build() => status;

  @override
  Future<void> syncNow({bool forceFullPull = false}) async {}
}

Future<void> pumpHome(
  WidgetTester tester, {
  required ThemeData theme,
  required bool withData,
  bool registerOpen = true,
  SyncStatus sync = const SyncStatusIdle(),
  int pending = 0,
  List<Product>? catalog,
  bool hasSale = true,
  bool withClosedSession = true,
  ProfileRepository? profile,
  int yesterdaySales = 0,
  Override? permissions,
  Auth Function()? auth,
  CashSession? session,
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        permissions ?? allPermissionsOverride,
        authProvider.overrideWith(auth ?? _NoAuth.new),
        ...extra,
        // Jour d'ouverture de `openSession` : la caisse du jour.
        todayProvider.overrideWithValue(DateTime(2026, 11, 11)),
        welcomePendingProvider.overrideWith((ref) async => false),
        profileRepositoryProvider.overrideWithValue(profile ?? _visibleSteps()),
        storeConfigProvider.overrideWith(_Store.new),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(pending)),
        syncOrchestratorProvider.overrideWith(() => _Sync(sync)),
        activeCashSessionProvider.overrideWith(
          (ref) => Stream.value(registerOpen ? session ?? openSession : null),
        ),
        localCashSessionHistoryProvider.overrideWith(
          (ref) => Stream.value(withClosedSession ? [closedSession] : []),
        ),
        stockProductsProvider.overrideWith(
          (ref) => Stream.value(catalog ?? [product('Riz', 10)]),
        ),
        hasAnySaleProvider.overrideWith((ref) => Stream.value(hasSale)),
        cashSummaryProvider('s1').overrideWith(
          (ref) => Stream.value(
            CashSummary(
              openingAmount: d('10000'),
              cashSales: d(withData ? '40175' : '0'),
              cashSalesCount: withData ? 3 : 0,
              mobileMoneySales: d(withData ? '1025' : '0'),
              cashIn: Decimal.zero,
              cashOut: Decimal.zero,
              cashRefunds: Decimal.zero,
              rejectedCashRefunds: Decimal.zero,
              expectedAmount: d(withData ? '50175' : '10000'),
            ),
          ),
        ),
        todayMarginSummaryProvider.overrideWith(
          (ref) => Stream.value(
            MarginSummary(
              revenue: d('12245000'),
              coveredRevenue: d('10000000'),
              cost: d('7700000'),
              hasUnknownCost: false,
            ),
          ),
        ),
        dailySummaryProvider.overrideWith(
          (ref) => Stream.value((
            saleCount: withData ? 45 : 0,
            totalAmount: Decimal.parse(withData ? '12245000' : '0'),
            cashTotal: Decimal.parse(withData ? '8000000' : '0'),
            mobileMoneyTotal: Decimal.parse(withData ? '4245000' : '0'),
            refundTotal: Decimal.parse(withData ? '15000' : '0'),
          )),
        ),
        homeLowStockProvider.overrideWith(
          (ref) => Stream.value(
            withData
                ? [
                    product('Riz parfumé Uncle Ben’s sac de 25 kilogrammes', 0),
                    product('Coca-Cola 33cl', 3, min: 10),
                    product('Eau minérale 1,5L', 1, min: 5),
                    product('Sucre', 2, min: 5),
                  ]
                : <Product>[],
          ),
        ),
        todayHourlySalesProvider.overrideWith(
          (ref) => Stream.value(
            salesByHour(
              withData
                  ? [
                      sale(10452, '1250000'),
                      sale(0, '8000'),
                      sale(10450, '500'),
                    ]
                  : <Sale>[],
            ),
          ),
        ),
        yesterdayAtSameTimeProvider.overrideWith(
          (ref) => Stream.value((
            amount: d(withData ? '11000000' : '4200'),
            count: withData ? 40 : 2,
            at: DateTime(2026, 9, 27, 19, 42),
          )),
        ),
        todaySaleItemsProvider.overrideWith(
          (ref) => Stream.value({
            'sale-10452': const [
              SaleItemBrief(productName: 'Riz', quantity: 2),
              SaleItemBrief(productName: 'Pain', quantity: 1),
            ],
          }),
        ),
        yesterdayRecapProvider.overrideWith(
          (ref) => Stream.value((count: yesterdaySales, gross: d('36800'))),
        ),
        yesterdayMarginSummaryProvider.overrideWith(
          (ref) => Stream.value(
            MarginSummary(
              revenue: d('36800'),
              coveredRevenue: d('36800'),
              cost: d('28700'),
              hasUnknownCost: false,
            ),
          ),
        ),
        recentSalesProvider.overrideWith(
          (ref) => Stream.value(
            withData
                ? [sale(10452, '1250000'), sale(0, '8000'), sale(10450, '500')]
                : <Sale>[],
          ),
        ),
      ],
      child: MaterialApp(theme: theme, home: const HomePage()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Profil où les « Premiers pas » ne sont pas masqués.
_MockProfile _visibleSteps() {
  final profile = _MockProfile();
  when(profile.firstStepsHidden).thenAnswer((_) async => false);
  when(profile.hideFirstSteps).thenAnswer((_) async {});
  return profile;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('caisse ouverte avec données, thème $name, petit écran', (
      tester,
    ) async {
      await pumpHome(tester, theme: theme, withData: true);
      expect(tester.takeException(), isNull);
      // Tout envoyé : pas d'indicateur de synchro.
      expect(find.text('À jour'), findsNothing);
      // Caisse ouverte avec des ventes : le chiffre d'affaires mène, la
      // date passe sous le nom de la boutique.
      expect(find.text('Chiffre d’affaires'), findsOneWidget);
      expect(find.textContaining('novembre'), findsOneWidget);
      // Brut du jour 12 260 000 contre 11 000 000 hier à la même heure.
      expect(find.text('+11 % par rapport à hier à 19:42'), findsOneWidget);
      expect(find.text('Pic 19 h'), findsOneWidget);
      // La vente passe par l'onglet « Vendre » : pas de bouton en double.
      expect(find.text('Nouvelle vente'), findsNothing);
      expect(find.text('Nouveau produit'), findsNothing);

      await tester.scrollUntilVisible(find.text('Marge'), 200);
      expect(find.text(formatFcfa(d('2300000'))), findsOneWidget);
      expect(find.text('23 %'), findsOneWidget);
      // Une seule comparaison avec hier, sous le chiffre d'affaires.
      expect(find.textContaining('hier :'), findsNothing);

      // La caisse, compacte, sous les chiffres du jour.
      await tester.scrollUntilVisible(
        find.textContaining('Espèces dans le tiroir'),
        200,
      );
      expect(find.text('Caisse ouverte'), findsOneWidget);
      expect(find.text(formatFcfa(d('50175'))), findsOneWidget);
      expect(
        find.textContaining(
          'Mobile money hors tiroir : ${formatFcfa(d('1025'))}',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextButton, 'Clôturer'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Rupture'), 200);
      expect(find.text('3 restants'), findsOneWidget);
      // Aperçu limité à 3 produits.
      expect(find.text('Sucre'), findsNothing);
      await tester.scrollUntilVisible(find.text('Vente n° 10452 · 19:42'), 200);
      // Les articles arrivent après la construction de la section.
      await tester.pumpAndSettle();
      expect(find.text('Riz ×2, Pain · Espèces'), findsOneWidget);
      expect(find.text('En attente de synchro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('caisse fermée, journée vide, thème $name', (tester) async {
      await pumpHome(
        tester,
        theme: theme,
        withData: false,
        registerOpen: false,
      );
      expect(find.text('Caisse fermée'), findsOneWidget);
      expect(find.textContaining('clôturée hier à'), findsOneWidget);
      expect(find.text('Dernier comptage'), findsOneWidget);
      expect(find.text(formatFcfa(d('47000'))), findsOneWidget);
      expect(
        find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Hier à la même heure : ${formatFcfa(d('4200'))}'),
        200,
      );
      // Aucune vente hier non plus : la journée du jour, à zéro, sans
      // emplacement vide pour le graphique.
      expect(find.text('Aujourd’hui'), findsOneWidget);
      expect(
        find.text('L’activité par heure s’affiche dès la première vente'),
        findsNothing,
      );
      // Aucune alerte de stock : pas de section.
      expect(find.text('Alertes de stock'), findsNothing);
      expect(
        find.text('Hier à la même heure : ${formatFcfa(d('4200'))}'),
        findsOneWidget,
      );
      expect(find.text('Dernières ventes'.toUpperCase()), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('caisse fermée, journée vide : récapitulatif d’hier', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      yesterdaySales: 19,
    );
    await tester.scrollUntilVisible(find.text('Bénéfice estimé'), 200);
    expect(find.text('Hier'), findsOneWidget);
    expect(find.text('Aujourd’hui'), findsNothing);
    expect(find.text(formatFcfa(d('36800'))), findsOneWidget);
    expect(
      find.text('19 ventes · panier moyen ${formatFcfa(d('1937'))}'),
      findsOneWidget,
    );
    expect(find.text(formatFcfa(d('8100'))), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('envoi en échec : alerte et réessai', (tester) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      sync: const SyncStatusError(message: 'serveur'),
      pending: 3,
    );
    expect(find.text('Envoi échoué'), findsOneWidget);
    expect(
      find.text(
        '3 envois en échec. Ils sont gardés sur ce téléphone.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('libellé de la dernière clôture', () {
    final now = DateTime(2026, 11, 12, 8);
    expect(
      closureLabel(DateTime(2026, 11, 12, 7), now: now),
      'aujourd’hui à 07:00',
    );
    expect(
      closureLabel(DateTime(2026, 11, 11, 19, 30), now: now),
      'hier à 19:30',
    );
    expect(
      closureLabel(DateTime(2026, 11, 3, 19, 30), now: now),
      'le 3 novembre à 19:30',
    );
  });

  test('pic de ventes : heure la plus forte, null sans vente', () {
    expect(peakHour(null), isNull);
    expect(peakHour(List.filled(24, Decimal.zero)), isNull);
    final hourly = List.filled(24, Decimal.zero)
      ..[10] = d('500')
      ..[15] = d('900');
    expect(peakHour(hourly), 15);
  });

  testWidgets('premiers pas : 0 sur 3, le bloc caisse demande un produit', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      catalog: const [],
      hasSale: false,
      withClosedSession: false,
    );
    expect(find.text('Premiers pas'), findsOneWidget);
    expect(find.text('0 sur 3'), findsOneWidget);
    expect(find.text('Ajouter un premier produit'), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, 'Ajouter un produit'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'),
      findsNothing,
    );
    // Un seul bouton plein : celui de l'étape en cours, dans les premiers
    // pas ; le bloc caisse n'affiche que son état.
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(
      find.text('Ajoutez un premier produit, puis ouvrez la caisse.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('premiers pas : 1 sur 3, l’étape en cours ouvre la caisse', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      hasSale: false,
      withClosedSession: false,
    );
    expect(find.text('1 sur 3'), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
  });

  testWidgets('premiers pas : 2 sur 3, étape suivante la vente', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      hasSale: false,
    );
    expect(find.text('2 sur 3'), findsOneWidget);
    expect(find.text('Fait'), findsNWidgets(2));
    expect(find.text('Faire une première vente'), findsOneWidget);
    expect(find.byType(PrimaryButton), findsNothing);
  });

  testWidgets('premiers pas : « Masquer » les cache et le retient', (
    tester,
  ) async {
    final profile = _visibleSteps();
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      hasSale: false,
      profile: profile,
    );
    final hide = find.text('Masquer les premiers pas');
    await tester.ensureVisible(hide);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(hide);
    await tester.pumpAndSettle();
    expect(find.text('Premiers pas'), findsNothing);
    verify(profile.hideFirstSteps).called(1);
  });

  testWidgets('premiers pas déjà masqués : section absente', (tester) async {
    final profile = _MockProfile();
    when(profile.firstStepsHidden).thenAnswer((_) async => true);
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      hasSale: false,
      profile: profile,
    );
    expect(find.text('Premiers pas'), findsNothing);
  });

  testWidgets('premiers pas masqués après la première vente', (tester) async {
    await pumpHome(tester, theme: AppTheme.light(), withData: true);
    expect(find.text('Premiers pas'), findsNothing);
  });

  testWidgets(
    'reconnexion : sessions passées absentes, ventes présentes → pas de '
    'premiers pas',
    (tester) async {
      // Après une reconnexion, l'historique des caisses n'est pas rechargé ;
      // une vente prouve pourtant que la caisse a déjà été ouverte.
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        registerOpen: false,
        withClosedSession: false,
      );
      expect(find.text('Premiers pas'), findsNothing);
    },
  );

  group('opérateur (Business V2)', () {
    testWidgets('chip de l’opérateur, menu « Verrouiller »', (tester) async {
      late _Unlocked auth;
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        auth: () => auth = _Unlocked(_cashierMember),
      );

      expect(
        find.bySemanticsLabel('Connecté : Koffi, caissier. Ouvrir le menu'),
        findsOneWidget,
      );
      await tester.tap(find.text('Koffi'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(RegExp(r'^Caissier · depuis \d')),
        findsOneWidget,
      );
      // Un seul profil actif : pas de « Changer d'utilisateur ».
      expect(find.text('Changer d’utilisateur'), findsNothing);

      await tester.tap(find.text('Verrouiller'));
      await tester.pumpAndSettle();
      expect(auth.locks, 1);
    });

    testWidgets('caissier, caisse ouverte par un autre : « Session d’Awa », '
        'dernière vente et « Nouvelle vente »', (tester) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        permissions: _cashierPermissions,
        auth: () => _Unlocked(_cashierMember),
        session: openSession.copyWith(openedByMemberId: 'm1'),
        extra: [
          memberDisplayNameProvider('m1').overrideWith((ref) async => 'Awa'),
        ],
      );

      expect(find.text('Session d’Awa · ouverte à 7:45'), findsOneWidget);
      expect(find.text('45 ventes · Dernière vente à 19:42'), findsOneWidget);
      expect(find.text('Nouvelle vente'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Mes dernières ventes'), 200);
    });

    testWidgets('caissier, sa propre caisse : pas de ligne « Session de »', (
      tester,
    ) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        permissions: _cashierPermissions,
        auth: () => _Unlocked(_cashierMember),
        session: openSession.copyWith(openedByMemberId: 'c1'),
      );
      expect(find.textContaining('Session d'), findsNothing);
    });

    testWidgets('caissier, caisse fermée : pas de « Nouvelle vente »', (
      tester,
    ) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        registerOpen: false,
        permissions: _cashierPermissions,
        auth: () => _Unlocked(_cashierMember),
      );
      expect(find.text('Nouvelle vente'), findsNothing);
    });

    testWidgets('propriétaire : pas de « Nouvelle vente »', (tester) async {
      await pumpHome(tester, theme: AppTheme.light(), withData: true);
      expect(find.text('Nouvelle vente'), findsNothing);
      await tester.scrollUntilVisible(find.text('Vente n° 10452 · 19:42'), 200);
      expect(find.text('Dernières ventes'), findsOneWidget);
    });
  });

  testWidgets('sous la barre d’iPhone : la fin de l’accueil reste visible', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light(), withData: true);
    await expectEndsAboveTabBar(tester, find.byType(ListView).first);
  });
}
