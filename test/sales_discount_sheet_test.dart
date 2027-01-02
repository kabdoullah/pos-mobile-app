import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/utils/fcfa_amount_input.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/presentation/widgets/discount_sheet.dart';

Decimal d(String value) => Decimal.parse(value);

/// Ouvre la feuille sur [gross] ; la valeur retournée est lue après fermeture.
Future<DiscountSheetResult? Function()> openSheet(
  WidgetTester tester, {
  required String gross,
  Discount? initial,
  ThemeData? theme,
  String title = 'Remise sur le total',
  Size size = const Size(360, 800),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.view.reset);

  DiscountSheetResult? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showDiscountSheet(
              context,
              title: title,
              gross: d(gross),
              initial: initial,
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
  return () => result;
}

PrimaryButton applyButton(WidgetTester tester) => tester.widget<PrimaryButton>(
  find.widgetWithText(PrimaryButton, 'Appliquer'),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('pourcentage choisi en un appui, thème $name', (tester) async {
      final result = await openSheet(tester, gross: '10000', theme: theme);
      expect(applyButton(tester).onPressed, isNull);

      await tester.tap(find.text('10 %'));
      await tester.pump();
      expect(find.text('−${formatFcfa(d('1000'))}'), findsOneWidget);
      expect(find.text(formatFcfa(d('9000'))), findsOneWidget);
      expect(find.text('Nouveau total'), findsOneWidget);

      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(
        result()?.discount,
        Discount(type: DiscountType.percentage, value: d('10')),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('montants au-delà du total masqués', (tester) async {
    final result = await openSheet(tester, gross: '1500');
    await tester.tap(find.text('Montant'));
    await tester.pump();

    expect(find.text(formatAmount(d('1000'))), findsOneWidget);
    expect(find.text(formatAmount(d('2000'))), findsNothing);
    expect(find.text(formatAmount(d('5000'))), findsNothing);

    await tester.tap(find.text(formatAmount(d('500'))));
    await tester.pump();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(
      result()?.discount,
      Discount(type: DiscountType.amount, value: d('500')),
    );
  });

  testWidgets('saisie libre validée', (tester) async {
    final result = await openSheet(tester, gross: '1500');
    await tester.tap(find.text('Montant'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), '2000');
    await tester.pump();
    expect(find.text('La réduction dépasse le montant'), findsOneWidget);
    expect(applyButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '350');
    await tester.pump();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(
      result()?.discount,
      Discount(type: DiscountType.amount, value: d('350')),
    );
  });

  testWidgets('montant : une virgule est refusée, pas recollée', (
    tester,
  ) async {
    await openSheet(tester, gross: '10000');
    await tester.tap(find.text('Montant'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), '50,5');
    await tester.pump();
    expect(find.text(fcfaWholeAmountError), findsOneWidget);
    expect(applyButton(tester).onPressed, isNull);
    // Jamais « 505 » : la remise n'est pas appliquée à l'aperçu.
    expect(find.text('−${formatFcfa(d('505'))}'), findsNothing);
  });

  testWidgets('réduction existante : valeur reprise, applicable', (
    tester,
  ) async {
    await openSheet(
      tester,
      gross: '10000',
      initial: Discount(type: DiscountType.percentage, value: d('12.5')),
    );
    expect(find.widgetWithText(TextField, '12.5'), findsOneWidget);
    expect(find.text('−${formatFcfa(d('1250'))}'), findsOneWidget);
    expect(applyButton(tester).onPressed, isNotNull);
  });

  testWidgets('retirer la remise', (tester) async {
    final result = await openSheet(
      tester,
      gross: '10000',
      initial: Discount(type: DiscountType.amount, value: d('500')),
    );
    await tester.ensureVisible(find.text('Retirer la remise'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer la remise'));
    await tester.pumpAndSettle();
    expect(result(), isNotNull);
    expect(result()!.discount, isNull);
  });

  testWidgets('« Fermer » ne change rien ; pas de retrait sans remise', (
    tester,
  ) async {
    final result = await openSheet(tester, gross: '10000');
    expect(find.text('Retirer la remise'), findsNothing);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Appliquer'), findsNothing);
    expect(result(), isNull);
  });

  testWidgets('raccourcis avant le champ, puis la remise et le nouveau total', (
    tester,
  ) async {
    await openSheet(tester, gross: '9000');
    await tester.tap(find.text('10 %'));
    await tester.pump();

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final order = [
      top(find.text('Pourcentage')),
      top(find.text('10 %')),
      top(find.byType(TextField)),
      top(find.text('−${formatFcfa(d('900'))}')),
      top(find.text('Nouveau total')),
      top(find.text('Appliquer')),
    ];
    expect(order, [...order]..sort());
    expect(find.text(formatFcfa(d('8100'))), findsOneWidget);
    for (final label in ['5 %', '10 %', '15 %', '20 %']) {
      final key = tester.getSize(find.widgetWithText(QuickChoiceButton, label));
      expect(key.height, greaterThanOrEqualTo(44));
    }
  });

  testWidgets('remise et nouveau total lus avec leur libellé', (tester) async {
    final handle = tester.ensureSemantics();
    await openSheet(tester, gross: '9000');
    await tester.tap(find.text('10 %'));
    await tester.pump();
    expect(
      tester.getSemantics(find.text('Nouveau total')).label,
      allOf(contains('Nouveau total'), contains(formatFcfa(d('8100')))),
    );
    handle.dispose();
  });

  testWidgets('remise de 100 % : nouveau total à 0', (tester) async {
    final result = await openSheet(tester, gross: '1999');
    await tester.enterText(find.byType(TextField), '100');
    await tester.pump();
    expect(find.text('−${formatFcfa(d('1999'))}'), findsOneWidget);
    expect(find.text(formatFcfa(d('0'))), findsOneWidget);
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(result()?.discount?.amountOn(d('1999')), d('1999'));
  });

  testWidgets('plus de 100 % refusé', (tester) async {
    await openSheet(tester, gross: '1999');
    await tester.enterText(find.byType(TextField), '101');
    await tester.pump();
    expect(find.text('Le pourcentage ne peut dépasser 100 %'), findsOneWidget);
    expect(applyButton(tester).onPressed, isNull);
  });

  for (final (name, size, textScale, keyboard) in [
    ('téléphone, clavier ouvert', const Size(390, 844), 1.0, 336.0),
    ('petit écran, texte à 200 %', const Size(320, 568), 2.0, 0.0),
    ('petit écran, 200 %, clavier', const Size(320, 568), 2.0, 260.0),
    ('paysage', const Size(844, 390), 1.0, 0.0),
    ('paysage, clavier ouvert', const Size(844, 390), 1.0, 210.0),
    ('paysage, 200 %, clavier', const Size(844, 390), 2.0, 210.0),
  ]) {
    testWidgets('utilisable : $name', (tester) async {
      final result = await openSheet(
        tester,
        gross: '1250000',
        title: 'Remise · Riz parfumé long grain qualité supérieure 25 kg',
        initial: Discount(type: DiscountType.amount, value: d('500')),
        size: size,
        textScale: textScale,
      );
      await tester.showKeyboard(find.byType(TextField));
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();

      final visible = size.height - keyboard;
      await tester.ensureVisible(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(visible),
      );
      await tester.enterText(find.byType(TextField), '1250000');
      await tester.pump();

      final apply = find.widgetWithText(PrimaryButton, 'Appliquer');
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      expect(tester.getRect(apply).bottom, lessThanOrEqualTo(visible));
      expect(tester.takeException(), isNull);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(result()?.discount?.value, d('1250000'));
    });
  }
}
