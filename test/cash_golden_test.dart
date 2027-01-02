import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/presentation/pages/open_cash_session_page.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/sales/presentation/widgets/late_tap_guard.dart';

import 'cash_harness.dart';
import 'golden_harness.dart';
import 'onboarding_tour_harness.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await withClock(Clock.fixed(cashNow), () => pump(tester));
        // Le logo du menu se décode hors du temps simulé des tests.
        for (final element in find.byType(Image).evaluate()) {
          final image = (element.widget as Image).image;
          await tester.runAsync(() => precacheImage(image, element));
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/cash_$name.png'),
        );
      }, skip: skipGoldens);

  const small = Size(320, 568);
  const large = Size(360, 760);
  const tablet = Size(1180, 820);
  const portrait = Size(820, 1180);
  const landscape = Size(844, 390);
  const ios = TargetPlatform.iOS;
  final dark = AppTheme.dark();
  const cash = Routes.cashRegister;
  const close = Routes.cashClose;
  String detail(String id) => Routes.cashSessionDetail.replaceFirst(':id', id);

  // Visites : ouvrir la caisse, puis compter à la clôture.
  Future<void> tour(
    WidgetTester t,
    String location, {
    ThemeData? theme,
    Size size = const Size(390, 844),
  }) async {
    await pumpCash(
      t,
      location,
      theme: theme,
      size: size,
      cash: FakeCash(isOpen: location == close),
      extra: firstVisit(),
    );
    await waitForBubble(t);
  }

  golden('tour_open', (t) => tour(t, cash));
  golden('tour_open_dark', (t) => tour(t, cash, theme: dark));
  golden('tour_open_tablet', (t) => tour(t, cash, size: tablet));
  golden('tour_count', (t) => tour(t, close));
  golden('tour_count_small', (t) => tour(t, close, size: small));
  golden('tour_count_tablet', (t) => tour(t, close, size: tablet));
  golden('tour_count_landscape', (t) => tour(t, close, size: landscape));

  for (final (name, location, isOpen, byDenomination, stops) in [
    ('caisse fermée', cash, false, true, [TourStop.openRegister]),
    ('caisse ouverte', cash, true, true, <TourStop>[]),
    ('comptage par coupure', close, true, true, [TourStop.countBills]),
    ('total seulement', close, true, false, <TourStop>[]),
  ]) {
    testWidgets('visite, $name : $stops', (tester) async {
      await withClock(Clock.fixed(cashNow), () async {
        await pumpCash(
          tester,
          location,
          byDenomination: byDenomination,
          cash: FakeCash(isOpen: isOpen),
          extra: firstVisit(),
        );
        expect(await followTour(tester), stops);
      });
    });
  }

  // Ma caisse.
  golden('open', (t) => pumpCash(t, cash));
  golden('open_dark', (t) => pumpCash(t, cash, theme: dark));
  golden('open_ios', (t) => pumpCash(t, cash, platform: ios));
  golden('open_cashier', (t) => pumpCash(t, cash, isCashier: true));
  golden('open_small', (t) => pumpCash(t, cash, size: small));
  golden('open_text_200', (t) => pumpCash(t, cash, size: large, textScale: 2));
  golden('open_tablet', (t) => pumpCash(t, cash, size: tablet));
  golden('open_tablet_portrait', (t) => pumpCash(t, cash, size: portrait));
  golden('open_landscape', (t) => pumpCash(t, cash, size: landscape));
  golden('closed', (t) => pumpCash(t, cash, cash: FakeCash(isOpen: false)));
  golden(
    'closed_tablet',
    (t) => pumpCash(t, cash, size: tablet, cash: FakeCash(isOpen: false)),
  );

  // Entrée et sortie.
  Future<void> movement(
    WidgetTester t, {
    String amount = '2000',
    ThemeData? theme,
    Size size = const Size(390, 844),
  }) async {
    await pumpCash(t, cash, theme: theme, size: size);
    await t.tap(find.text('Sortie'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, amount);
    await t.pumpAndSettle();
    await t.tap(find.text('Dépense'));
    await t.pumpAndSettle();
  }

  golden('movement', movement);
  golden('movement_dark', (t) => movement(t, theme: dark));
  golden('movement_error', (t) => movement(t, amount: '70000'));
  golden('movement_tablet', (t) => movement(t, size: tablet));

  // Ouverture.
  Future<void> open(
    WidgetTester t, {
    bool byDenomination = false,
    Size size = const Size(390, 844),
    TargetPlatform platform = TargetPlatform.android,
    double textScale = 1,
  }) => pumpCash(
    t,
    'open',
    cash: FakeCash(isOpen: false),
    byDenomination: byDenomination,
    size: size,
    platform: platform,
    textScale: textScale,
  );
  golden('opening', (t) async {
    await open(t);
    await t.enterText(find.byType(TextField), '30000');
    await t.pumpAndSettle();
  });
  golden('opening_ios', (t) => open(t, platform: ios));
  golden('opening_bills', (t) => open(t, byDenomination: true));
  golden('opening_tablet', (t) => open(t, byDenomination: true, size: tablet));
  golden('opening_text_200', (t) => open(t, size: large, textScale: 2));

  // Ouverture demandée par un remboursement : titre entier.
  for (final (name, platform) in [
    ('opening_refund', TargetPlatform.android),
    ('opening_refund_ios', ios),
  ]) {
    golden(name, (t) async {
      await pumpCash(
        t,
        Routes.home,
        cash: FakeCash(isOpen: false),
        byDenomination: false,
        platform: platform,
        size: large,
      );
      unawaited(
        showOpenCashSession(
          t.element(find.text('page ${Routes.home}')),
          title: 'Ouvrez la caisse pour rembourser',
          message:
              'Un remboursement en espèces sort du tiroir : la caisse doit '
              'être ouverte. Le retour n’est pas encore enregistré.',
        ),
      );
      await t.pumpAndSettle();
    });
  }

  // Clôture : comptage.
  Future<void> count(
    WidgetTester t, {
    int bills10000 = 2,
    ThemeData? theme,
    Size size = const Size(390, 844),
    TargetPlatform platform = TargetPlatform.android,
    double textScale = 1,
    bool isCashier = false,
    bool goOn = false,
  }) async {
    await pumpCash(
      t,
      close,
      theme: theme,
      size: size,
      platform: platform,
      textScale: textScale,
      isCashier: isCashier,
    );
    await enterCount(t, bills10000: bills10000);
    if (goOn) {
      await t.tap(find.text('Continuer'));
      await t.pumpAndSettle();
    }
  }

  golden('count', (t) async {
    await count(t);
    await t.drag(find.byType(ListView).first, const Offset(0, 2000));
    await t.pumpAndSettle();
  });
  golden('count_dark', (t) => count(t, theme: dark));
  golden('count_ios', (t) => pumpCash(t, close, platform: ios));
  golden('count_small', (t) => pumpCash(t, close, size: small));
  golden(
    'count_text_200',
    (t) => pumpCash(t, close, size: large, textScale: 2),
  );
  golden('count_tablet', (t) => count(t, size: tablet));
  golden('count_tablet_portrait', (t) => pumpCash(t, close, size: portrait));
  golden('count_landscape', (t) => pumpCash(t, close, size: landscape));
  golden('count_total', (t) => pumpCash(t, close, byDenomination: false));
  golden('count_free_plan', (t) => pumpCash(t, close, isFreePlan: true));

  // Clôture : écart.
  golden('gap', (t) => count(t, goOn: true));
  golden('gap_dark', (t) => count(t, goOn: true, theme: dark));
  golden('gap_ios', (t) => count(t, goOn: true, platform: ios));
  golden('gap_small', (t) => count(t, goOn: true, size: small));
  golden(
    'gap_text_200',
    (t) => count(t, goOn: true, size: large, textScale: 2),
  );
  golden('gap_tablet', (t) => count(t, goOn: true, size: tablet));
  golden('surplus', (t) => count(t, goOn: true, bills10000: 3));

  // Sans écart : 64 000 FCFA comptés au total.
  Future<void> balanced(
    WidgetTester t, {
    bool confirm = false,
    Size size = const Size(390, 844),
    ThemeData? theme,
    TargetPlatform platform = TargetPlatform.android,
    double textScale = 1,
    bool isCashier = false,
  }) async {
    await pumpCash(
      t,
      close,
      byDenomination: false,
      size: size,
      theme: theme,
      platform: platform,
      textScale: textScale,
      isCashier: isCashier,
    );
    await t.enterText(find.byType(TextField), '64000');
    await t.pumpAndSettle();
    await t.tap(find.text('Continuer'));
    await t.pumpAndSettle();
    if (!confirm) return;
    await t.pump(LateTapGuard.delay);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(PrimaryButton, 'Clôturer la caisse').last);
    await t.pumpAndSettle();
  }

  Future<void> closed(
    WidgetTester t, {
    Size size = const Size(390, 844),
    ThemeData? theme,
    double textScale = 1,
    bool isCashier = false,
  }) async {
    await balanced(
      t,
      confirm: true,
      size: size,
      theme: theme,
      textScale: textScale,
      isCashier: isCashier,
    );
    await t.pump(LateTapGuard.delay);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(PrimaryButton, 'Clôturer la caisse').last);
    await t.pumpAndSettle();
  }

  golden('balanced', balanced);
  golden('confirm', (t) => balanced(t, confirm: true));
  golden('confirm_ios', (t) => balanced(t, confirm: true, platform: ios));
  golden('done', closed);
  golden('done_dark', (t) => closed(t, theme: dark));
  golden('done_cashier', (t) => closed(t, isCashier: true));
  golden('done_tablet', (t) => closed(t, size: tablet));
  golden('done_landscape', (t) => closed(t, size: landscape));
  golden('done_text_200', (t) => closed(t, size: large, textScale: 2));

  // Historique et session.
  golden('history', (t) => pumpCash(t, Routes.cashHistory));
  golden('history_dark', (t) => pumpCash(t, Routes.cashHistory, theme: dark));
  golden(
    'history_offline',
    (t) => pumpCash(t, Routes.cashHistory, isOnline: false),
  );
  golden(
    'history_text_200',
    (t) => pumpCash(t, Routes.cashHistory, size: large, textScale: 2),
  );
  golden(
    'history_tablet',
    (t) => pumpCash(t, Routes.cashHistory, size: tablet),
  );
  golden('session', (t) => pumpCash(t, detail('closed2')));
  golden('session_dark', (t) => pumpCash(t, detail('closed2'), theme: dark));
  golden('session_details', (t) async {
    await pumpCash(t, detail('closed2'), size: const Size(390, 1300));
    for (final label in ['Billets', 'Entrées et sorties']) {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }
  });
  golden('session_tablet', (t) => pumpCash(t, detail('closed2'), size: tablet));
  final refused = FakeCash(
    isOpen: false,
    history: [
      closedCash(
        0,
        counted: 63500,
        rejectionCode: CashRegisterException.closingNoteRequired,
        syncStatus: CashSyncStatus.rejected,
      ),
    ],
  );
  golden('to_complete', (t) => pumpCash(t, detail('closed0'), cash: refused));
  golden('refused', (t) => pumpCash(t, cash, cash: refused));
}
