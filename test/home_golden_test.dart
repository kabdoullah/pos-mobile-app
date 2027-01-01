import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/account_email.dart';
import 'package:mobile/features/auth/providers/account_email_provider.dart';
import 'package:mobile/features/auth/presentation/providers/profile_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';

import 'golden_harness.dart';
import 'home_harness.dart';
import 'onboarding_tour_harness.dart';

/// Journée des maquettes : dimanche 27 décembre, 11:50.
final _now = DateTime(2026, 12, 27, 11, 50);

const _awa = Member(
  id: 'o1',
  displayName: 'Awa',
  role: 'owner',
  credentialVersion: 1,
  pinSet: true,
);

class _EmailToConfirm extends EmailReminder {
  @override
  Future<AccountEmail?> build() async =>
      const AccountEmail(email: 'awa@example.com', isVerified: false);
}

Sale _sale(int number, int hour, int minute, String total, String method) =>
    Sale(
      id: 's$number',
      receiptNumber: number,
      totalAmount: d(total),
      discountAmount: Decimal.zero,
      vatAmount: Decimal.zero,
      paymentMethod: PaymentMethod.values.byName(method),
      createdAt: DateTime(2026, 12, 27, hour, minute),
    );

Product _low(String name, int stock) => product(name, stock, min: 5);

HomeData _data({
  bool cashier = false,
  bool empty = false,
  bool alerts = true,
}) => (
  storeName: 'Boutique Chez Awa',
  today: DateTime(2026, 12, 27),
  stats: (
    saleCount: empty
        ? 0
        : cashier
        ? 5
        : 13,
    totalAmount: d(
      empty
          ? '0'
          : cashier
          ? '18200'
          : '46500',
    ),
    cashTotal: Decimal.zero,
    mobileMoneyTotal: Decimal.zero,
    refundTotal: Decimal.zero,
  ),
  profit: '10140',
  hourly: empty
      ? const {}
      : const {8: '10500', 9: '7000', 10: '12400', 11: '16600'},
  yesterday: (amount: '41500', at: _now),
  drawer: '64000',
  recent: empty
      ? const []
      : cashier
      ? [
          _sale(12, 11, 41, '1700', 'cash'),
          _sale(10, 11, 20, '3700', 'wave'),
          _sale(9, 10, 48, '4200', 'orangeMoney'),
        ]
      : [
          _sale(13, 11, 42, '9000', 'cash'),
          _sale(12, 11, 41, '1700', 'cash'),
          _sale(11, 11, 33, '2300', 'cash'),
        ],
  lowStock: alerts && !cashier
      ? [
          _low('Papier hygiénique', 0),
          _low('Bougies x6', 3),
          _low('Sucre en morceaux', 4),
        ]
      : const [],
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  final session = openSession.copyWith(openedAt: DateTime(2026, 12, 27, 8, 2));

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await withClock(Clock.fixed(_now), () async {
          await pump(tester);
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/home_$name.png'),
          );
        });
      }, skip: skipGoldens);

  Future<void> home(
    WidgetTester tester, {
    HomeData? data,
    bool dark = false,
    // Hauteur utile d'un téléphone, barre d'onglets retirée.
    Size size = const Size(390, 764),
    bool open = true,
    bool withData = true,
    bool online = true,
    int pending = 0,
    SyncStatus sync = const SyncStatusIdle(),
    AsyncValue<DailyStats>? stats,
    bool hasSale = true,
    bool newStore = false,
    bool cashier = false,
    bool email = false,
    double textScale = 1,
    FakeTours? tours,
  }) => pumpHome(
    tester,
    textScale: textScale,
    tours: tours,
    theme: dark ? AppTheme.dark() : AppTheme.light(),
    withData: withData,
    data: data ?? _data(cashier: cashier),
    size: size,
    registerOpen: open,
    session: session,
    closedAt: DateTime(2026, 12, 26, 19, 12),
    online: online,
    pending: pending,
    sync: sync,
    stats: stats,
    hasSale: hasSale,
    withClosedSession: hasSale,
    catalog: newStore ? const [] : null,
    permissions: cashier ? cashierPermissions : null,
    auth: () => Unlocked(cashier ? cashierMember : _awa),
    extra: [
      hasSeveralProfilesProvider.overrideWithValue(true),
      if (email) emailReminderProvider.overrideWith(_EmailToConfirm.new),
    ],
  );

  // Visite de l'accueil.
  Future<void> tour(
    WidgetTester t,
    int step, {
    bool dark = false,
    Size size = const Size(390, 764),
    double textScale = 1,
  }) async {
    await home(
      t,
      dark: dark,
      size: size,
      textScale: textScale,
      tours: FakeTours(),
    );
    if (step == 2) {
      await waitForBubble(t);
      await t.tap(find.text('Suivant'));
    }
    await waitForBubble(t);
  }

  const small = Size(360, 560);
  const tablet = Size(1088, 820);
  golden('tour_1', (t) => tour(t, 1));
  golden('tour_1_dark', (t) => tour(t, 1, dark: true));
  golden('tour_1_text_200', (t) => tour(t, 1, size: small, textScale: 2));
  golden('tour_2', (t) => tour(t, 2));
  golden('tour_2_small', (t) => tour(t, 2, size: small));
  golden('tour_1_tablet', (t) => tour(t, 1, size: tablet));
  golden('tour_2_tablet', (t) => tour(t, 2, size: tablet));
  golden('tour_2_landscape', (t) => tour(t, 2, size: const Size(752, 390)));

  Future<void> expectTour(
    WidgetTester tester,
    List<TourStop> stops, {
    bool cashier = false,
    bool open = true,
    bool newStore = false,
  }) async {
    await withClock(Clock.fixed(_now), () async {
      await home(
        tester,
        cashier: cashier,
        open: open,
        newStore: newStore,
        tours: FakeTours(),
      );
      expect(await followTour(tester), stops);
    });
  }

  testWidgets('visite : vendre, puis le tiroir', (tester) async {
    await expectTour(tester, [TourStop.newSale, TourStop.drawer]);
  });

  testWidgets('visite du caissier : sans les entrées et sorties', (
    tester,
  ) async {
    await expectTour(tester, [TourStop.newSale], cashier: true);
  });

  testWidgets('visite : elle attend une caisse ouverte', (tester) async {
    await expectTour(tester, [], open: false);
  });

  testWidgets('visite : elle attend un premier produit', (tester) async {
    await expectTour(tester, [], newStore: true);
  });

  golden('open', home);
  golden('open_dark', (t) => home(t, dark: true));
  golden('cashier', (t) => home(t, cashier: true));
  golden(
    'closed',
    (t) => home(t, open: false, data: _data(empty: true, alerts: true)),
  );
  golden('loading', (t) => home(t, stats: const AsyncLoading()));
  golden(
    'error',
    (t) => home(
      t,
      pending: 2,
      sync: const SyncStatusError(message: 'serveur'),
      stats: AsyncError(StateError('drift'), StackTrace.empty),
    ),
  );
  golden('offline', (t) => home(t, online: false, pending: 3));
  golden(
    'new_store',
    (t) => home(
      t,
      newStore: true,
      open: false,
      hasSale: false,
      data: _data(empty: true),
    ),
  );
  golden(
    'first_opening',
    (t) => home(
      t,
      open: false,
      hasSale: false,
      data: _data(empty: true, alerts: false),
    ),
  );
  golden('email', (t) => home(t, email: true));
  golden('menu', (t) async {
    await home(t);
    await t.tap(find.text('Awa'));
    await t.pumpAndSettle();
  });
  golden('landscape', (t) => home(t, size: const Size(752, 390)));
  golden('tablet', (t) => home(t, size: const Size(1088, 820)));
  golden('tablet_portrait', (t) => home(t, size: const Size(728, 1180)));
}
