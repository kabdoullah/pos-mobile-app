import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_colors.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/index.dart';

import 'golden_harness.dart';

const _label = 'À rendre au client';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  Future<void> pumpBanner(
    WidgetTester tester, {
    int amount = 1000,
    double width = 390,
    double textScale = 1,
    StatusTone tone = StatusTone.success,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = Size(width, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.topCenter,
                child: AmountBanner(
                  label: _label,
                  amount: Decimal.fromInt(amount),
                  tone: tone,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder amountText(int amount) => find.textContaining(
    formatAmount(Decimal.fromInt(amount)),
    findRichText: true,
  );

  testWidgets('libellé et montant avec FCFA, lus ensemble', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpBanner(tester);

    expect(find.text(_label), findsOneWidget);
    expect(amountText(1000), findsOneWidget);
    expect(
      tester.getSemantics(find.text(_label)).label,
      allOf(contains(_label), contains('1\u00A0000\u00A0FCFA')),
    );
    handle.dispose();
  });

  /// Rectangle du montant tel qu'il est dessiné (réduction comprise).
  Rect amountRect(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(FittedBox),
      matching: find.byType(RichText),
    ),
  );

  testWidgets('56 de haut, montant collé à la marge de droite', (tester) async {
    await pumpBanner(tester);

    final banner = tester.getRect(find.byType(AmountBanner));
    expect(banner.size, const Size(358, 56));
    expect(
      amountRect(tester).right,
      moreOrLessEquals(banner.right - 14, epsilon: 0.5),
    );
    expect(
      amountRect(tester).center.dy,
      moreOrLessEquals(banner.center.dy, epsilon: 0.5),
    );
  });

  testWidgets('un grand montant ne rétrécit pas tant qu’il a la place', (
    tester,
  ) async {
    await pumpBanner(tester, amount: 1250000);
    final amount = amountRect(tester);
    final natural = tester.renderObject<RenderBox>(
      find.descendant(
        of: find.byType(FittedBox),
        matching: find.byType(RichText),
      ),
    );
    expect(amount.width, moreOrLessEquals(natural.size.width, epsilon: 0.5));
  });

  for (final width in [320.0, 390.0]) {
    for (final amount in [0, 1000, 999999999]) {
      testWidgets('texte à 200 %, $width de large, montant $amount', (
        tester,
      ) async {
        await pumpBanner(tester, amount: amount, width: width, textScale: 2);
        expect(tester.takeException(), isNull);

        final inside = tester.getRect(find.byType(AmountBanner)).deflate(13.5);
        final label = tester.getRect(find.text(_label));
        final value = amountRect(tester);
        for (final rect in [label, value]) {
          expect(rect.left, greaterThanOrEqualTo(inside.left));
          expect(rect.right, lessThanOrEqualTo(inside.right));
        }
        expect(label.overlaps(value), isFalse);
        // Chaque mot du libellé tient sur sa ligne : aucun n'est coupé.
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(_label),
        );
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(
            paragraph.getMinIntrinsicWidth(double.infinity).floorToDouble(),
          ),
        );
      });
    }
  }

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    for (final tone in StatusTone.values) {
      testWidgets('ton ${tone.name}, thème $name', (tester) async {
        await pumpBanner(tester, tone: tone, theme: theme);
        final colors = AppColors.of(tester.element(find.byType(AmountBanner)));
        final (background, foreground) = switch (tone) {
          StatusTone.success => (colors.successSubtle, colors.success),
          StatusTone.warning => (colors.warningSubtle, colors.warning),
          StatusTone.error => (colors.errorSubtle, colors.onErrorSubtle),
          StatusTone.neutral => (colors.surfaceSunken, colors.textPrimary),
        };
        final box = tester.widget<Container>(
          find.descendant(
            of: find.byType(AmountBanner),
            matching: find.byType(Container),
          ),
        );
        expect((box.decoration! as BoxDecoration).color, background);
        expect(tester.widget<Text>(find.text(_label)).style?.color, foreground);
      });
    }
  }
}
