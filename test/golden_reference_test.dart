import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_spacing.dart';
import 'package:mobile/core/widgets/index.dart';

import 'golden_harness.dart';

/// Composants de base réunis sur une page.
class _Components extends StatelessWidget {
  const _Components();

  @override
  Widget build(BuildContext context) {
    void noop() {}
    const gap = SizedBox(height: AppSpacing.md);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmountDisplay(amount: Decimal.fromInt(46500), size: AmountSize.large),
          gap,
          PrimaryButton(label: 'Encaisser', onPressed: noop),
          gap,
          const PrimaryButton(label: 'Encaisser', onPressed: null),
          gap,
          SecondaryButton(label: 'Imprimer le reçu', onPressed: noop),
          gap,
          SegmentedControl<int>(
            segments: const [
              (value: 0, label: 'Espèces'),
              (value: 1, label: 'Les deux'),
            ],
            selected: 0,
            onChanged: (_) {},
          ),
          gap,
          Align(
            alignment: Alignment.centerLeft,
            child: QuantityStepper(
              quantity: 2,
              onDecrease: noop,
              onIncrease: noop,
            ),
          ),
          gap,
          const AppTextField(label: 'Nom du produit', hint: 'ex. : Riz blanc'),
          gap,
          const AppTextField(
            label: 'Prix de vente',
            errorText: 'Le prix de vente est obligatoire',
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final brightness in Brightness.values) {
    testWidgets('composants de base, thème ${brightness.name}', (tester) async {
      await pumpGolden(tester, const _Components(), brightness: brightness);
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/components_${brightness.name}.png'),
      );
    }, skip: skipGoldens);
  }

  for (final size in goldenSizes) {
    testWidgets('texte à 200 % sans débordement, ${size.width.round()} de '
        'large', (tester) async {
      await pumpGolden(tester, const _Components(), size: size, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }
}
