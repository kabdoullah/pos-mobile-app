import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/utils/fcfa_amount_input.dart';
import 'package:mobile/features/sales/presentation/widgets/amount_input.dart';

void main() {
  group('parseFcfaAmount', () {
    test('entier', () {
      expect(parseFcfaAmount('1500'), Decimal.parse('1500'));
    });

    test('vide', () {
      expect(parseFcfaAmount(''), isNull);
    });

    test('virgule ou point : invalide, jamais de chiffres recollés', () {
      expect(parseFcfaAmount('5000,5'), isNull);
      expect(parseFcfaAmount('5000.5'), isNull);
      expect(hasDecimalSeparator('5000,5'), isTrue);
      expect(hasDecimalSeparator('5000'), isFalse);
    });
  });

  group('AmountInput', () {
    Future<List<Decimal?>> pump(WidgetTester tester) async {
      final values = <Decimal?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AmountInput(
              label: 'Montant',
              value: null,
              onChanged: values.add,
            ),
          ),
        ),
      );
      return values;
    }

    testWidgets('« 5000,5 » est refusé au lieu de devenir 50005', (
      tester,
    ) async {
      final values = await pump(tester);
      await tester.enterText(find.byType(TextField), '5000,5');
      await tester.pump();

      expect(values.last, isNull);
      expect(values, isNot(contains(Decimal.parse('50005'))));
      expect(find.text(fcfaWholeAmountError), findsOneWidget);
    });

    testWidgets('« 10 000 » collé donne 10000', (tester) async {
      final values = await pump(tester);
      await tester.enterText(find.byType(TextField), '10 000');
      await tester.pump();

      expect(values.last, Decimal.parse('10000'));
      expect(find.text(fcfaWholeAmountError), findsNothing);
    });

    testWidgets('corriger la saisie efface l’erreur', (tester) async {
      final values = await pump(tester);
      await tester.enterText(find.byType(TextField), '5000,');
      await tester.pump();
      expect(find.text(fcfaWholeAmountError), findsOneWidget);

      await tester.enterText(find.byType(TextField), '5000');
      await tester.pump();
      expect(values.last, Decimal.parse('5000'));
      expect(find.text(fcfaWholeAmountError), findsNothing);
    });

    /// Le champ rend ce qu'il reçoit, comme sur l'écran Encaisser.
    Future<List<Decimal?>> pumpLive(WidgetTester tester, {int? value}) async {
      final values = <Decimal?>[];
      var current = value == null ? null : Decimal.fromInt(value);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AmountInput(
                label: 'Montant',
                value: current,
                onChanged: (amount) {
                  values.add(amount);
                  setState(() => current = amount);
                },
              ),
            ),
          ),
        ),
      );
      return values;
    }

    TextEditingValue shown(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.value;

    /// Ce que le clavier envoie : [text], « | » marque le curseur.
    Future<void> send(WidgetTester tester, String text) async {
      final spaced = text.replaceAll(' ', '\u00A0');
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: spaced.replaceAll('|', ''),
          selection: TextSelection.collapsed(offset: spaced.indexOf('|')),
        ),
      );
      await tester.pump();
    }

    /// Texte affiché, curseur compris.
    String display(WidgetTester tester) {
      final value = shown(tester);
      return value.text
          .replaceRange(
            value.selection.baseOffset,
            value.selection.baseOffset,
            '|',
          )
          .replaceAll('\u00A0', ' ');
    }

    testWidgets('milliers séparés à chaque chiffre, curseur à la fin', (
      tester,
    ) async {
      final values = await pumpLive(tester);
      await tester.showKeyboard(find.byType(TextField));
      for (final (sent, expected) in [
        ('1|', '1|'),
        ('10|', '10|'),
        ('100|', '100|'),
        ('1000|', '1 000|'),
        ('1 0000|', '10 000|'),
        ('10 0000|', '100 000|'),
        ('100 0000|', '1 000 000|'),
      ]) {
        await send(tester, sent);
        expect(display(tester), expected);
      }
      expect(values.last, Decimal.fromInt(1000000));
    });

    testWidgets('chiffre ajouté ou effacé au milieu : curseur en place', (
      tester,
    ) async {
      final values = await pumpLive(tester, value: 10000);
      await tester.showKeyboard(find.byType(TextField));
      // « 1|0 000 » : ajout d'un 5.
      await send(tester, '1|0 000');
      await send(tester, '15|0 000');
      expect(display(tester), '15|0 000');
      expect(values.last, Decimal.fromInt(150000));
      // Retour arrière sur ce 5.
      await send(tester, '1|0 000');
      expect(display(tester), '1|0 000');
      expect(values.last, Decimal.fromInt(10000));
      // Retour arrière à la fin.
      await send(tester, '10 000|');
      await send(tester, '10 00|');
      expect(display(tester), '1 000|');
      expect(values.last, Decimal.fromInt(1000));
    });

    testWidgets('effacer le séparateur efface le chiffre voisin', (
      tester,
    ) async {
      final values = await pumpLive(tester, value: 12345);
      await tester.showKeyboard(find.byType(TextField));
      // Retour arrière derrière l'espace.
      await send(tester, '12 |345');
      await send(tester, '12|345');
      expect(display(tester), '1| 345');
      expect(values.last, Decimal.fromInt(1345));
      // Suppression devant l'espace.
      await send(tester, '1| 345');
      await send(tester, '1|345');
      expect(display(tester), '1|45');
      expect(values.last, Decimal.fromInt(145));
    });

    testWidgets('tout effacer rend un champ vide', (tester) async {
      final values = await pumpLive(tester, value: 10000);
      await tester.showKeyboard(find.byType(TextField));
      await send(tester, '|');
      expect(shown(tester).text, isEmpty);
      expect(values.last, isNull);
    });

    testWidgets('collage : espaces retirés, puis milliers séparés', (
      tester,
    ) async {
      final values = await pumpLive(tester);
      for (final pasted in [
        '12500',
        '12 500',
        '12\u00A0500',
        '12\u202F500 FCFA',
      ]) {
        await tester.enterText(find.byType(TextField), '');
        await tester.enterText(find.byType(TextField), pasted);
        await tester.pump();
        expect(shown(tester).text, '12\u00A0500', reason: pasted);
        expect(values.last, Decimal.fromInt(12500), reason: pasted);
      }
    });

    testWidgets('virgule : refusée et visible, puis corrigée', (tester) async {
      final values = await pumpLive(tester, value: 5000);
      await tester.showKeyboard(find.byType(TextField));
      await send(tester, '5 000,|');
      expect(shown(tester).text, '5000,');
      expect(values.last, isNull);
      expect(find.text(fcfaWholeAmountError), findsOneWidget);
      await send(tester, '5000,5|');
      expect(shown(tester).text, '5000,5');
      expect(values, isNot(contains(Decimal.fromInt(50005))));
      await send(tester, '5000,|');
      await send(tester, '5000|');
      expect(display(tester), '5 000|');
      expect(values.last, Decimal.fromInt(5000));
      expect(find.text(fcfaWholeAmountError), findsNothing);
    });

    testWidgets('dix chiffres au plus, séparateurs non comptés', (
      tester,
    ) async {
      final values = await pumpLive(tester, value: 1234567890);
      await tester.showKeyboard(find.byType(TextField));
      expect(shown(tester).text, '1\u00A0234\u00A0567\u00A0890');
      await send(tester, '1 234 567 890|');
      await send(tester, '1 234 567 8901|');
      expect(shown(tester).text, '1\u00A0234\u00A0567\u00A0890');
      expect(values, everyElement(Decimal.fromInt(1234567890)));
    });
  });
}
