import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/domain/repositories/profile_repository.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_summary.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_register_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/home/presentation/pages/home_page.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:mobile/features/onboarding/presentation/providers/welcome_provider.dart';
import 'package:mobile/features/sales/domain/entities/margin_summary.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';

import 'permission_fixtures.dart';

/// Évite que l'orchestrateur de synchro (écouté par la pastille réseau)
/// initialise la vraie authentification.
class MockProfile extends Mock implements ProfileRepository {}

class NoAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthUnauthenticated();
}

/// Session déverrouillée par [member] ; compte les verrouillages.
class Unlocked extends Auth {
  Unlocked(this.member);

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

const cashierMember = Member(
  id: 'c1',
  displayName: 'Koffi',
  role: 'cashier',
  credentialVersion: 1,
  pinSet: true,
);

/// Caissier : vend et voit sa caisse, pas les ventes des autres (TD-6).
final cashierPermissions = onlyPermissionsOverride({
  AppPermission.salesCreate,
  AppPermission.salesViewOwn,
  AppPermission.cashOpen,
  AppPermission.cashClose,
});

class _Store extends StoreConfig {
  _Store(this.name);

  final String? name;

  @override
  Future<Store?> build() async => Store(
    name: name ?? 'Boutique Chez Awa — Cocody Angré 8e tranche',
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

/// Chiffres affichés par l'accueil, quand un test a besoin des siens.
typedef HomeData = ({
  String storeName,
  DateTime today,
  DailyStats stats,
  String profit,
  Map<int, String> hourly,
  ({String amount, DateTime at}) yesterday,
  String drawer,
  List<Sale> recent,
  List<Product> lowStock,
});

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
  Override? permissions,
  Auth Function()? auth,
  CashSession? session,
  List<Override> extra = const [],
  bool online = true,
  Size size = const Size(360, 640),
  double textScale = 1,
  bool hasUnknownCost = false,
  AsyncValue<DailyStats>? stats,
  HomeData? data,
  DateTime? closedAt,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        permissions ?? allPermissionsOverride,
        authProvider.overrideWith(auth ?? NoAuth.new),
        ...extra,
        // Jour d'ouverture de `openSession` : la caisse du jour.
        todayProvider.overrideWithValue(data?.today ?? DateTime(2026, 11, 11)),
        welcomePendingProvider.overrideWith((ref) async => false),
        profileRepositoryProvider.overrideWithValue(profile ?? visibleSteps()),
        storeConfigProvider.overrideWith(() => _Store(data?.storeName)),
        isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(pending)),
        syncOrchestratorProvider.overrideWith(() => _Sync(sync)),
        activeCashSessionProvider.overrideWith(
          (ref) => Stream.value(registerOpen ? session ?? openSession : null),
        ),
        localCashSessionHistoryProvider.overrideWith(
          (ref) => Stream.value(
            withClosedSession
                ? [
                    closedSession.copyWith(
                      closedAt: closedAt ?? closedSession.closedAt,
                    ),
                  ]
                : [],
          ),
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
              expectedAmount: d(data?.drawer ?? (withData ? '50175' : '10000')),
            ),
          ),
        ),
        todayMarginSummaryProvider.overrideWith(
          (ref) => Stream.value(
            data != null
                ? MarginSummary(
                    revenue: d(data.profit),
                    coveredRevenue: d(data.profit),
                    cost: Decimal.zero,
                    hasUnknownCost: false,
                  )
                : MarginSummary(
                    revenue: d('12245000'),
                    coveredRevenue: d('10000000'),
                    cost: d('7700000'),
                    hasUnknownCost: hasUnknownCost,
                  ),
          ),
        ),
        dailySummaryProvider.overrideWith(
          (ref) => switch (stats) {
            AsyncError(:final error) => Stream.error(error),
            AsyncLoading() => const Stream.empty(),
            _ when data != null => Stream.value(data.stats),
            _ => Stream.value((
              saleCount: withData ? 45 : 0,
              totalAmount: Decimal.parse(withData ? '12245000' : '0'),
              cashTotal: Decimal.parse(withData ? '8000000' : '0'),
              mobileMoneyTotal: Decimal.parse(withData ? '4245000' : '0'),
              refundTotal: Decimal.parse(withData ? '15000' : '0'),
            )),
          },
        ),
        homeLowStockProvider.overrideWith(
          (ref) => Stream.value(
            data?.lowStock ??
                (withData
                    ? [
                        product(
                          'Riz parfumé Uncle Ben’s sac de 25 kilogrammes',
                          0,
                        ),
                        product('Coca-Cola 33cl', 3, min: 10),
                        product('Eau minérale 1,5L', 1, min: 5),
                        product('Sucre', 2, min: 5),
                      ]
                    : <Product>[]),
          ),
        ),
        todayHourlySalesProvider.overrideWith(
          (ref) => Stream.value(
            data != null
                ? [
                    for (var hour = 0; hour < 24; hour++)
                      d(data.hourly[hour] ?? '0'),
                  ]
                : salesByHour(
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
            amount: d(
              data?.yesterday.amount ?? (withData ? '11000000' : '4200'),
            ),
            count: withData ? 40 : 2,
            at: data?.yesterday.at ?? DateTime(2026, 9, 27, 19, 42),
          )),
        ),
        recentSalesProvider.overrideWith(
          (ref) => Stream.value(
            data?.recent ??
                (withData
                    ? [
                        sale(10452, '1250000'),
                        sale(0, '8000'),
                        sale(10450, '500'),
                      ]
                    : <Sale>[]),
          ),
        ),
      ],
      retry: (_, _) => null,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const HomePage(),
      ),
    ),
  );
  if (stats is AsyncLoading) {
    // Le squelette s'anime sans fin.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  } else {
    await tester.pumpAndSettle();
  }
}

/// Profil où les « Premiers pas » ne sont pas masqués.
MockProfile visibleSteps() {
  final profile = MockProfile();
  when(profile.firstStepsHidden).thenAnswer((_) async => false);
  when(profile.hideFirstSteps).thenAnswer((_) async {});
  return profile;
}
