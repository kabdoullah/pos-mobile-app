import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/returns/presentation/pages/sale_return_page.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/pages/sale_detail_page.dart';
import 'package:mobile/features/sales/presentation/pages/sales_history_page.dart';

import 'golden_harness.dart';
import 'history_harness.dart';
import 'onboarding_tour_harness.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await withClock(Clock.fixed(historyNow), () => pump(tester));
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/history_$name.png'),
        );
      }, skip: skipGoldens);

  const history = SalesHistoryPage();
  // Hauteur utile d'un onglet, barre retirée.
  const tab = Size(390, 764);
  const small = Size(320, 568);
  const large = Size(360, 760);
  const ios = TargetPlatform.iOS;
  final sale = historySales.first;
  final detail = SaleDetailPage(sale: sale);
  final saleReturn = SaleReturnPage(sale: sale);

  // Visite du détail d'une vente.
  Future<void> tour(WidgetTester t, Widget page, Size size) async {
    await pumpHistory(t, page, size: size, extra: firstVisit());
    await waitForBubble(t);
  }

  golden('tour', (t) => tour(t, detail, const Size(390, 844)));
  golden('tour_tablet', (t) => tour(t, history, const Size(1088, 820)));
  golden('tour_landscape', (t) => tour(t, history, const Size(764, 390)));

  for (final (name, isCashier, stops) in [
    ('retour possible', false, [TourStop.returnItems]),
    ('sans droit de retour', true, <TourStop>[]),
  ]) {
    testWidgets('visite d’une vente, $name : $stops', (tester) async {
      await withClock(Clock.fixed(historyNow), () async {
        await pumpHistory(
          tester,
          detail,
          isCashier: isCashier,
          extra: firstVisit(),
        );
        expect(await followTour(tester), stops);
      });
    });
  }

  // Liste.
  golden('list', (t) => pumpHistory(t, history, size: tab));
  golden(
    'list_dark',
    (t) => pumpHistory(t, history, size: tab, theme: AppTheme.dark()),
  );
  golden('list_ios', (t) => pumpHistory(t, history, size: tab, platform: ios));
  golden('list_small', (t) => pumpHistory(t, history, size: small));
  golden(
    'list_text_200',
    (t) => pumpHistory(t, history, size: large, textScale: 2),
  );
  golden(
    'list_offline',
    (t) => pumpHistory(
      t,
      history,
      size: tab,
      isOnline: false,
      sales: [historySale(0, 11, 42, 9000), ...historySales.skip(1)],
    ),
  );
  golden(
    'list_cashier',
    (t) => pumpHistory(t, history, size: tab, isCashier: true),
  );
  golden('list_free_plan', (t) async {
    await pumpHistory(
      t,
      history,
      size: tab,
      isFreePlan: true,
      sales: [
        ...historySales.take(4),
        historySale(5, 18, 2, 12500, daysAgo: 1),
        historySale(4, 9, 12, 800, daysAgo: 3),
      ],
    );
    await t.tap(find.text('Ce mois-ci'));
    await t.pumpAndSettle();
  });
  golden('empty', (t) => pumpHistory(t, history, size: tab, sales: const []));
  golden(
    'error',
    (t) => pumpHistory(t, history, size: tab, error: Exception('base')),
  );
  Future<void> openPeriod(WidgetTester t, {bool dark = false, Size? size}) =>
      pumpHistory(
        t,
        history,
        size: size ?? const Size(390, 844),
        theme: dark ? AppTheme.dark() : null,
      ).then((_) async {
        await t.tap(find.text('7 jours'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Dates'));
        await t.pumpAndSettle();
        await t.tap(find.text('Dates'));
        await t.pumpAndSettle();
      });
  golden('period', openPeriod);
  golden('period_dark', (t) => openPeriod(t, dark: true));
  golden('period_small', (t) => openPeriod(t, size: small));

  // Tablette et paysage.
  golden('tablet', (t) => pumpHistory(t, history, size: const Size(1088, 820)));
  golden(
    'tablet_portrait',
    (t) => pumpHistory(t, history, size: const Size(684, 1024)),
  );
  golden(
    'landscape',
    (t) => pumpHistory(t, history, size: const Size(760, 390)),
  );
  golden('tablet_return', (t) async {
    await pumpHistory(t, history, size: const Size(1088, 820));
    await t.tap(find.text('Retourner des articles'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Augmenter').at(1));
    await t.pumpAndSettle();
  });

  // Détail.
  golden('detail', (t) => pumpHistory(t, detail));
  golden('detail_dark', (t) => pumpHistory(t, detail, theme: AppTheme.dark()));
  golden('detail_ios', (t) => pumpHistory(t, detail, platform: ios));
  golden(
    'detail_360',
    (t) => pumpHistory(t, detail, size: const Size(360, 640)),
  );
  golden('detail_small', (t) => pumpHistory(t, detail, size: small));
  golden(
    'detail_text_200',
    (t) => pumpHistory(t, detail, size: large, textScale: 2),
  );
  golden('detail_cashier', (t) {
    final own = sale.copyWith(performedByMemberId: 'koffi');
    return pumpHistory(
      t,
      SaleDetailPage(sale: own),
      isCashier: true,
      sales: [own],
    );
  });
  golden('detail_mixed_offline', (t) {
    final mixed = historySale(
      0,
      11,
      42,
      8500,
      method: PaymentMethod.mixed,
      mobileMoney: 5000,
      discount: 500,
    );
    return pumpHistory(
      t,
      SaleDetailPage(sale: mixed),
      sales: [mixed],
      isOnline: false,
    );
  });

  // Retour.
  Future<void> quantities(
    WidgetTester t, {
    bool dark = false,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    await pumpHistory(
      t,
      saleReturn,
      size: size,
      textScale: textScale,
      theme: dark ? AppTheme.dark() : null,
    );
    final more = find.byTooltip('Augmenter').at(1);
    await t.ensureVisible(more);
    await t.pumpAndSettle();
    await t.tap(more);
    await t.pumpAndSettle();
  }

  Future<void> refund(
    WidgetTester t, {
    bool dark = false,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    await quantities(t, dark: dark, size: size, textScale: textScale);
    await t.tap(find.text('Continuer'));
    await t.pumpAndSettle();
    final reason = find.text('Mauvais produit');
    await t.scrollUntilVisible(
      reason,
      80,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(reason);
    await t.pumpAndSettle();
    await t.tap(reason);
    await t.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester t, {bool dark = false}) async {
    await refund(t, dark: dark);
    await t.tap(find.textContaining('Rembourser 1'));
    await t.pumpAndSettle();
    await t.tap(find.byType(Checkbox));
    await t.pumpAndSettle();
  }

  Future<void> done(WidgetTester t, {bool dark = false}) async {
    await confirm(t, dark: dark);
    await t.tap(find.text('Enregistrer le retour'));
    await t.pumpAndSettle();
  }

  golden('return_quantities', quantities);
  golden('return_quantities_small', (t) => quantities(t, size: small));
  golden(
    'return_quantities_text_200',
    (t) => quantities(t, size: large, textScale: 2),
  );
  golden('return_refund', refund);
  golden('return_refund_dark', (t) => refund(t, dark: true));
  golden('return_refund_text_200', (t) => refund(t, size: large, textScale: 2));
  golden('return_confirm', confirm);
  golden('return_confirm_dark', (t) => confirm(t, dark: true));
  golden('return_done', done);
  golden('return_done_dark', (t) => done(t, dark: true));
}
