import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_typography.dart';
import 'package:mobile/core/widgets/amount_display.dart';

import 'golden_harness.dart';

double _axis(TextStyle style, String axis) =>
    style.fontVariations!.singleWhere((v) => v.axis == axis).value;

double _width(TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: 'Encaisser 46 500', style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  addTearDown(painter.dispose);
  return painter.width;
}

void main() {
  setUpAll(loadAppFonts);

  // (style, taille, graisse, largeur) relevés sur les maquettes.
  final expected = <String, (TextStyle, double, double, double)>{
    'figureDisplay': (AppTypography.figureDisplay, 52, 800, 108),
    'figureHero': (AppTypography.figureHero, 40, 800, 108),
    'figureInput': (AppTypography.figureInput, 26, 750, 108),
    'figureLarge': (AppTypography.figureLarge, 22, 800, 108),
    'figureSmall': (AppTypography.figureSmall, 19, 800, 108),
    'entryTitle': (AppTypography.entryTitle, 30, 850, 112),
    'tabTitle': (AppTypography.tabTitle, 28, 850, 112),
    'stepTitle': (AppTypography.stepTitle, 25, 850, 110),
    'screenTitle': (AppTypography.screenTitle, 21, 800, 108),
    'sectionTitle': (AppTypography.sectionTitle, 19, 800, 108),
    'heading': (AppTypography.heading, 18, 600, 100),
    'groupTitle': (AppTypography.groupTitle, 19, 800, 108),
    'actionLabel': (AppTypography.actionLabel, 19, 800, 106),
    'label': (AppTypography.label, 16, 700, 100),
    'bodyStrong': (AppTypography.bodyStrong, 16, 700, 100),
    'body': (AppTypography.body, 16, 500, 100),
    'meta': (AppTypography.meta, 15, 600, 100),
    'metaRegular': (AppTypography.metaRegular, 15, 500, 100),
    'caption': (AppTypography.caption, 15, 500, 100),
    'navTitle': (AppTypography.navTitle, 17, 800, 108),
    'navLabel': (AppTypography.navLabel, 12, 600, 100),
  };

  for (final MapEntry(key: name, value: (style, size, wght, wdth))
      in expected.entries) {
    test('$name suit la maquette', () {
      expect(style.fontFamily, 'Archivo');
      expect(style.fontSize, size);
      expect(_axis(style, 'wght'), wght);
      expect(_axis(style, 'wdth'), wdth);
    });
  }

  test('les montants ont des chiffres à chasse fixe', () {
    for (final style in [
      AppTypography.figureDisplay,
      AppTypography.figureHero,
      AppTypography.figureInput,
      AppTypography.figureLarge,
      AppTypography.figureSmall,
    ]) {
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    }
  });

  test('weight change vraiment la graisse et garde la largeur', () {
    final bold = AppTypography.weight(AppTypography.body, 800);
    expect(_axis(bold, 'wdth'), _axis(AppTypography.body, 'wdth'));
    expect(_width(bold), greaterThan(_width(AppTypography.body)));
  });

  test('les milliers sont séparés par une espace présente dans Archivo', () {
    // Archivo n'a pas l'espace fine U+202F de fr_FR : elle s'afficherait avec
    // une autre police, ou pas du tout.
    final amount = formatFcfa(Decimal.fromInt(1250000));
    expect(amount, isNot(contains('\u202F')));
    expect(amount, contains('\u00A0'));
  });

  test('aucun fichier ne force fontWeight hors du thème', () {
    // Avec une police variable, fontWeight reste sans effet sur un style qui
    // fixe déjà l'axe « wght » : passer par AppTypography.weight.
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.contains('app/theme/') &&
            file.readAsStringSync().contains('fontWeight:'))
          file.path,
    ];
    expect(offenders, isEmpty);
  });
}
