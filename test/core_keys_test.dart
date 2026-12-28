import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/key_decoration.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/index.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool reduceMotion = false,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: Padding(padding: const EdgeInsets.all(16), child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

KeyDecoration _decoration(WidgetTester tester, Finder key) =>
    tester
            .widget<AnimatedContainer>(
              find.descendant(
                of: key,
                matching: find.byType(AnimatedContainer),
              ),
            )
            .decoration!
        as KeyDecoration;

void main() {
  group('boutons', () {
    testWidgets('hauteurs : 52 par défaut, relief de 4', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            PrimaryButton(label: 'Encaisser', onPressed: () {}),
            SecondaryButton(label: 'Annuler', onPressed: () {}),
          ],
        ),
      );
      expect(tester.getSize(find.byType(PrimaryButton)).height, 52);
      expect(tester.getSize(find.byType(SecondaryButton)).height, 52);
      expect(_decoration(tester, find.byType(PrimaryButton)).edge, 4);
    });

    testWidgets('à l’appui, le contenu descend de 2 et le bord se réduit', (
      tester,
    ) async {
      await _pump(tester, PrimaryButton(label: 'Encaisser', onPressed: () {}));
      final before = tester.getCenter(find.text('Encaisser')).dy;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PrimaryButton)),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      expect(tester.getCenter(find.text('Encaisser')).dy, before + 2);
      expect(_decoration(tester, find.byType(PrimaryButton)).edge, 2);
      expect(tester.getSize(find.byType(PrimaryButton)).height, 52);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Encaisser')).dy, before);
    });

    testWidgets('animations réduites : l’appui est immédiat', (tester) async {
      await _pump(
        tester,
        PrimaryButton(label: 'Encaisser', onPressed: () {}),
        reduceMotion: true,
      );
      expect(
        tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer))
            .duration,
        Duration.zero,
      );
    });

    testWidgets('inactif ou en cours : sans relief, aucun appui', (
      tester,
    ) async {
      var taps = 0;
      await _pump(
        tester,
        Column(
          children: [
            const PrimaryButton(label: 'Valider', onPressed: null),
            SecondaryButton(
              label: 'Envoyer',
              isLoading: true,
              onPressed: () => taps++,
            ),
          ],
        ),
      );
      expect(_decoration(tester, find.byType(PrimaryButton)).edge, 0);
      expect(_decoration(tester, find.byType(SecondaryButton)).edge, 0);
      // Un rond seul ne dit pas ce qui se passe : le mot reste.
      expect(find.text('Envoyer'), findsOneWidget);
      await tester.tap(find.byType(SecondaryButton));
      expect(taps, 0);
    });

    testWidgets('double appui pendant l’envoi : une seule action', (
      tester,
    ) async {
      var calls = 0;
      var busy = false;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PrimaryButton(
            label: 'Valider la vente',
            isLoading: busy,
            onPressed: () => setState(() {
              calls++;
              busy = true;
            }),
          ),
        ),
      );
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      expect(calls, 1);
    });

    testWidgets('lecteur d’écran : bouton nommé, actif ou non', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        Column(
          children: [
            PrimaryButton(label: 'Encaisser', onPressed: () {}),
            const SecondaryButton(label: 'Imprimer', onPressed: null),
          ],
        ),
      );
      expect(
        tester.getSemantics(find.text('Encaisser')),
        isSemantics(
          label: 'Encaisser',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Imprimer')),
        isSemantics(
          label: 'Imprimer',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    });
  });

  group('choix', () {
    testWidgets('touches séparées de 8 ; choisie en or pâle avec relief', (
      tester,
    ) async {
      await _pump(
        tester,
        SegmentedControl<int>(
          segments: const [
            (value: 0, label: 'Clair'),
            (value: 1, label: 'Sombre'),
          ],
          selected: 0,
          onChanged: (_) {},
        ),
      );
      final keys = find.byType(KeySurface);
      expect(keys, findsNWidgets(2));
      expect(
        tester.getRect(keys.at(1)).left - tester.getRect(keys.at(0)).right,
        8,
      );
      expect(tester.getSize(keys.first).height, 52);
      final colors = AppTheme.light().colorScheme;
      expect(_decoration(tester, keys.first).face, colors.primaryContainer);
      expect(_decoration(tester, keys.first).edge, 4);
    });

    testWidgets('320 de large, texte à 200 % : libellés entiers', (
      tester,
    ) async {
      await _pump(
        tester,
        SegmentedControl<int>(
          segments: const [
            (value: 0, label: 'Espèces'),
            (value: 1, label: 'Mobile money'),
            (value: 2, label: 'Les deux'),
          ],
          selected: 0,
          onChanged: (_) {},
        ),
        width: 320,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      for (final label in ['Espèces', 'Mobile money', 'Les deux']) {
        final text = tester.renderObject<RenderBox>(find.text(label));
        final paragraph = tester.renderObject(
          find.descendant(
            of: find.text(label),
            matching: find.byType(RichText),
          ),
        );
        expect(text.size.width, greaterThan(0));
        expect(
          (paragraph as dynamic).didExceedMaxLines,
          isFalse,
          reason: '$label est coupé',
        );
      }
    });

    testWidgets('filtres : 44 de haut, rayon 10, sans relief', (tester) async {
      Object? picked;
      await _pump(
        tester,
        FilterKeys<int>(
          filters: const [
            (value: 0, label: 'Tous'),
            (value: 1, label: 'Stock bas 2'),
          ],
          selected: 0,
          onSelected: (v) => picked = v,
        ),
      );
      final keys = find.byType(KeySurface);
      expect(tester.getSize(keys.first).height, 44);
      final chosen = _decoration(tester, keys.first);
      expect(chosen.radius, 10);
      expect(chosen.edge, 0);
      expect(chosen.borderWidth, 2);
      await tester.tap(find.text('Stock bas 2'));
      expect(picked, 1);
    });
  });

  testWidgets('choix rapide : un montant trop large rétrécit, sans coupure', (
    tester,
  ) async {
    await _pump(
      tester,
      SizedBox(
        width: 90,
        child: QuickChoiceButton(
          label: '100\u00A0000',
          isSelected: false,
          onTap: () {},
        ),
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(FittedBox), findsOneWidget);
  });

  group('quantité', () {
    testWidgets('touches − et + de 44, séparées, avec leur nom', (
      tester,
    ) async {
      var value = 2;
      await _pump(
        tester,
        QuantityStepper(
          quantity: value,
          onDecrease: () => value--,
          onIncrease: () => value++,
        ),
      );
      final keys = find.byType(KeySurface);
      expect(tester.getSize(keys.first), const Size(44, 44));
      expect(_decoration(tester, keys.first).edge, 3);
      await tester.tap(find.byTooltip('Augmenter'));
      expect(value, 3);
      await tester.tap(find.byTooltip('Diminuer'));
      expect(value, 2);
    });

    testWidgets('grande : occupe la largeur, touches de 64 de haut', (
      tester,
    ) async {
      await _pump(
        tester,
        QuantityStepper(
          quantity: 3,
          large: true,
          onDecrease: () {},
          onIncrease: () {},
        ),
      );
      expect(tester.getSize(find.byType(KeySurface).first).height, 64);
      expect(tester.getSize(find.byType(QuantityStepper)).width, 358);
    });
  });
}
