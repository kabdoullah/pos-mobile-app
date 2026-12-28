import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Place prise par la barre d'onglets de l'iPhone, sous laquelle passent les
/// pages.
const double iosTabBarHeight = 99;

/// Met la page déjà affichée sous une barre d'iPhone, défile jusqu'au bout et
/// vérifie que le contenu défilant s'arrête au-dessus de la barre.
Future<void> expectEndsAboveTabBar(WidgetTester tester, Finder list) async {
  await showTabBarInset(tester);
  final position = tester
      .state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)).first,
      )
      .position;
  // Les listes paresseuses découvrent leur longueur en avançant.
  for (
    var i = 0;
    i < 20 && (position.extentAfter > 0 || position.outOfRange);
    i++
  ) {
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
  }
  final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final texts = find.descendant(of: list, matching: find.byType(Text));
  final lowest = tester
      .widgetList(texts)
      .indexed
      .map((entry) => tester.getBottomLeft(texts.at(entry.$1)).dy)
      .reduce((a, b) => a > b ? a : b);
  expect(lowest, lessThanOrEqualTo(screen - iosTabBarHeight));
  expect(tester.takeException(), isNull);
}

/// Annonce la barre à la page affichée.
Future<void> showTabBarInset(WidgetTester tester) async {
  const inset = FakeViewPadding(bottom: iosTabBarHeight);
  tester.view.padding = inset;
  tester.view.viewPadding = inset;
  // Pas de `pumpAndSettle` : certaines pages ont des minuteurs permanents.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}
