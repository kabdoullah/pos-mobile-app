import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_spacing.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/icons/app_icons.dart';
import 'package:mobile/core/widgets/index.dart';

import 'golden_harness.dart';

const _gap = SizedBox(height: AppSpacing.s12);

Widget _page(List<Widget> children) => SingleChildScrollView(
  padding: const EdgeInsets.all(AppSpacing.md),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, child) in children.indexed) ...[if (i > 0) _gap, child],
    ],
  ),
);

/// Touches dans tous leurs états ; la première est tenue appuyée par le test.
Widget _keys() {
  void noop() {}
  return _page([
    PrimaryButton(label: 'Appuyée', onPressed: noop),
    PrimaryButton(
      label: 'Encaisser',
      height: AppSpacing.buttonHeight,
      onPressed: noop,
    ),
    SecondaryButton(label: 'Imprimer', icon: AppIcons.printer, onPressed: noop),
    PrimaryButton(label: 'Supprimer', isDangerous: true, onPressed: noop),
    const PrimaryButton(label: 'Valider', onPressed: null),
    const PrimaryButton(
      label: 'Envoyer',
      loadingLabel: 'Envoi…',
      isLoading: true,
      onPressed: null,
    ),
    SegmentedControl<int>(
      segments: const [
        (value: 0, label: 'Clair'),
        (value: 1, label: 'Système'),
        (value: 2, label: 'Sombre'),
      ],
      selected: 0,
      onChanged: (_) {},
    ),
    FilterKeys<int>(
      filters: const [
        (value: 0, label: 'Tous'),
        (value: 1, label: 'Stock bas 2'),
        (value: 2, label: 'Ruptures 1'),
      ],
      selected: 0,
      onSelected: (_) {},
    ),
    Row(
      children: [
        QuantityStepper(quantity: 2, onDecrease: noop, onIncrease: noop),
        const Spacer(),
        QuantityStepper(
          quantity: 1,
          removeTooltip: 'Retirer',
          onDecrease: noop,
          onIncrease: null,
        ),
      ],
    ),
    QuantityStepper(
      quantity: 3,
      large: true,
      onDecrease: noop,
      onIncrease: noop,
    ),
  ]);
}

Widget _content() => _page([
  const AppTextField(label: 'Nom du produit', hint: 'ex. : Riz blanc'),
  const AppTextField(
    label: 'Prix de vente',
    hint: '0',
    suffixText: 'FCFA',
    large: true,
  ),
  const AppTextField(
    label: 'Montant',
    suffixText: 'FCFA',
    errorText: 'Le tiroir contient 64 000 FCFA.',
  ),
  Align(
    alignment: Alignment.centerLeft,
    child: AmountDisplay(amount: Decimal.fromInt(46500), size: AmountSize.hero),
  ),
  const DefinitionRow(label: 'Fond de caisse', value: '30 000'),
  const DefinitionRow(
    label: 'Dans le tiroir',
    value: '64 000 FCFA',
    emphasized: true,
  ),
  const NoticeBanner(
    tone: StatusTone.success,
    title: '42 produits importés',
    message: 'Ils sont déjà dans Vendre et dans Stock.',
  ),
  const NoticeBanner(
    tone: StatusTone.warning,
    title: 'Caisse fermée',
    message: 'Ouvrez-la pour pouvoir encaisser.',
  ),
  const NoticeBanner(
    tone: StatusTone.error,
    title: 'Reçu non imprimé',
    message: 'La vente est bien enregistrée.',
  ),
  const NoticeBanner(
    icon: AppIcons.cloudSlash,
    title: 'Pas de réseau',
    message: 'Vos ventes sont gardées sur ce téléphone.',
  ),
  const Row(
    children: [
      SkeletonBox(width: 44, height: 44),
      SizedBox(width: AppSpacing.s12),
      SkeletonBox(width: 200, height: 16),
    ],
  ),
  EmptyState(
    icon: AppIcons.tag,
    title: 'Aucune catégorie',
    message: 'Regroupez vos produits pour les retrouver plus vite.',
    actionLabel: 'Ajouter une catégorie',
    onAction: () {},
  ),
]);

Future<void> _openOver(
  WidgetTester tester, {
  required TargetPlatform platform,
  required Brightness brightness,
  required void Function(BuildContext) open,
}) async {
  tester.view.physicalSize = const Size(390, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theme = brightness == Brightness.light
      ? AppTheme.light()
      : AppTheme.dark();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme.copyWith(platform: platform),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => open(context),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  for (final brightness in Brightness.values) {
    for (final width in const [360, 390, 768, 1024]) {
      final size = Size(width.toDouble(), 700);
      testWidgets('touches, ${brightness.name}, $width', (tester) async {
        await pumpGolden(tester, _keys(), size: size, brightness: brightness);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Appuyée')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 200));
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/keys_${brightness.name}_$width.png'),
        );
        await gesture.cancel();
      }, skip: skipGoldens);

      testWidgets('contenus, ${brightness.name}, $width', (tester) async {
        await pumpGolden(
          tester,
          _content(),
          size: Size(size.width, 1300),
          brightness: brightness,
        );
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/content_${brightness.name}_$width.png'),
        );
      }, skip: skipGoldens);
    }

    for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('dialogue, ${brightness.name}, ${platform.name}', (
        tester,
      ) async {
        await _openOver(
          tester,
          platform: platform,
          brightness: brightness,
          open: (context) => showConfirmDialog(
            context,
            title: 'Vider le panier ?',
            message: '4 articles seront retirés. Le stock n’est pas modifié.',
            confirmLabel: 'Vider le panier',
            isDangerous: true,
          ),
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/dialog_${brightness.name}_${platform.name}.png',
          ),
        );
      }, skip: skipGoldens);

      testWidgets('feuille, ${brightness.name}, ${platform.name}', (
        tester,
      ) async {
        await _openOver(
          tester,
          platform: platform,
          brightness: brightness,
          open: (context) => showAppSheet<void>(
            context: context,
            builder: (_) => SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: PrimaryButton(label: 'Ajouter', onPressed: () {}),
              ),
            ),
          ),
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/sheet_${brightness.name}_${platform.name}.png',
          ),
        );
      }, skip: skipGoldens);
    }
  }

  for (final (name, page) in [('touches', _keys), ('contenus', _content)]) {
    testWidgets('$name : 320 de large, texte à 200 %, rien ne déborde', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        page(),
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  }

  Future<void> pumpNarrow(WidgetTester tester, double width, Widget child) =>
      pumpGolden(
        tester,
        Center(
          child: SizedBox(width: width, child: child),
        ),
      );

  testWidgets('choix rapide étroit : deux lignes, pas une taille minuscule', (
    tester,
  ) async {
    await pumpNarrow(
      tester,
      104,
      QuickChoiceButton(label: 'Orange Money', isSelected: false, onTap: () {}),
    );
    expect(find.byType(FittedBox), findsNothing);
    expect(tester.getSize(find.text('Orange Money')).height, greaterThan(30));
  });

  testWidgets('bouton : le montant n’est jamais séparé de FCFA', (
    tester,
  ) async {
    await pumpNarrow(
      tester,
      216,
      PrimaryButton(
        label: 'Encaisser · 2\u00A0000 FCFA',
        height: AppSpacing.buttonHeight,
        onPressed: () {},
      ),
    );
    final text = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(PrimaryButton),
        matching: find.byType(RichText),
      ),
    );
    final plain = text.text.toPlainText();
    double top(String word) {
      final start = plain.indexOf(word);
      return text
          .getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + 1),
          )
          .first
          .top;
    }

    expect(top('FCFA'), top('2'));
    expect(top('FCFA'), greaterThan(top('E')));
  });
}
