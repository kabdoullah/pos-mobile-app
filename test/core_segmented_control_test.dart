import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/index.dart';

import 'golden_harness.dart';

void main() {
  // Les largeurs dépendent de la vraie police.
  setUpAll(loadAppFonts);

  Future<List<Rect>> pump(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SegmentedControl<int>(
            segments: const [
              (value: 0, label: 'Espèces'),
              (value: 1, label: 'Mobile money'),
              (value: 2, label: 'Les deux'),
            ],
            selected: 0,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final keys = find.byType(KeySurface);
    return [for (var i = 0; i < 3; i++) tester.getRect(keys.at(i))];
  }

  // Panneau de la tablette en portrait, puis en paysage.
  for (final width in [312.0, 332.0]) {
    testWidgets('$width de large : « Mobile money » garde une seule ligne', (
      tester,
    ) async {
      final keys = await pump(tester, width);
      expect(
        tester.getSize(find.text('Mobile money')).height,
        tester.getSize(find.text('Espèces')).height,
      );
      expect(keys[1].width, greaterThan(keys[0].width));
      expect(keys[0].width, moreOrLessEquals(keys[2].width));
      expect(keys[0].left, 0);
      expect(keys[2].right, moreOrLessEquals(width));
    });
  }

  testWidgets('assez de place : largeurs égales', (tester) async {
    final keys = await pump(tester, 358);
    expect(keys[1].width, moreOrLessEquals(keys[0].width));
  });

  testWidgets('trop étroit pour une ligne : largeurs égales, sans coupure', (
    tester,
  ) async {
    final keys = await pump(tester, 240);
    expect(keys[1].width, moreOrLessEquals(keys[0].width));
  });
}
