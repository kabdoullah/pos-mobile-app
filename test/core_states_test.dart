import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_colors.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/icons/app_icons.dart';
import 'package:mobile/core/widgets/index.dart';

import 'golden_harness.dart';

Widget _padded(Widget child) =>
    Padding(padding: const EdgeInsets.all(16), child: child);

void main() {
  group('champ', () {
    testWidgets('52 de haut, 60 pour un montant ; libellé toujours visible', (
      tester,
    ) async {
      final controller = TextEditingController(text: '4500');
      addTearDown(controller.dispose);
      await pumpGolden(
        tester,
        _padded(
          Column(
            children: [
              const AppTextField(label: 'Nom', hint: 'ex. : Riz blanc'),
              const AppTextField(label: 'Seuil', suffixText: 'unités'),
              AppTextField(
                label: 'Prix de vente',
                suffixText: 'FCFA',
                large: true,
                controller: controller,
              ),
            ],
          ),
        ),
      );
      double height(int i) =>
          tester.getSize(find.byType(InputDecorator).at(i)).height;
      expect(height(0), 52);
      expect(height(2), 60);
      expect(find.text('Prix de vente'), findsOneWidget);
      // L'unité reste visible, même champ vide et hors saisie.
      expect(find.text('FCFA'), findsOneWidget);
      expect(find.text('unités'), findsOneWidget);
    });

    testWidgets('texte à 200 % : le champ grandit au lieu de couper', (
      tester,
    ) async {
      final controller = TextEditingController(text: '4500');
      addTearDown(controller.dispose);
      await pumpGolden(
        tester,
        _padded(
          AppTextField(
            label: 'Prix de vente',
            large: true,
            controller: controller,
          ),
        ),
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(InputDecorator)).height,
        greaterThan(60),
      );
    });

    testWidgets('erreur : contour rouge de 2, icône et texte', (tester) async {
      await pumpGolden(
        tester,
        _padded(
          const AppTextField(
            label: 'Montant',
            errorText: 'Le tiroir contient 64 000 FCFA.',
          ),
        ),
      );
      final border =
          tester
                  .widget<InputDecorator>(find.byType(InputDecorator))
                  .decoration
                  .enabledBorder!
              as OutlineInputBorder;
      expect(border.borderSide.width, 2);
      expect(border.borderSide.color, AppColors.light.error);
      expect(find.byIcon(AppIcons.warning), findsOneWidget);
    });
  });

  group('montant', () {
    testWidgets('neuf chiffres dans 120 de large : réduit, jamais coupé', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        Center(
          child: SizedBox(
            width: 120,
            child: AmountDisplay(
              amount: Decimal.fromInt(999999999),
              size: AmountSize.hero,
            ),
          ),
        ),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final box = tester.getRect(find.byType(FittedBox));
      final text = tester.getRect(find.byType(RichText));
      expect(text.width, lessThanOrEqualTo(box.width + 0.1));
    });

    testWidgets('« FCFA » à demi-taille, jamais sous 12', (tester) async {
      await pumpGolden(
        tester,
        AmountDisplay(amount: Decimal.fromInt(1000), size: AmountSize.hero),
      );
      double unit() {
        final span =
            tester.widget<RichText>(find.byType(RichText)).text as TextSpan;
        double? size;
        span.visitChildren((s) {
          if ((s as TextSpan).text?.contains('FCFA') ?? false) {
            size = s.style!.fontSize;
          }
          return true;
        });
        return size!;
      }

      expect(unit(), 20);
      await pumpGolden(
        tester,
        AmountDisplay(amount: Decimal.fromInt(1000), size: AmountSize.small),
      );
      expect(unit(), 12);
    });
  });

  group('bandeau', () {
    for (final (tone, icon) in [
      (StatusTone.success, AppIcons.check),
      (StatusTone.warning, AppIcons.warning),
      (StatusTone.error, AppIcons.warning),
      (StatusTone.neutral, AppIcons.info),
    ]) {
      testWidgets('${tone.name} : icône, titre et suite', (tester) async {
        await pumpGolden(
          tester,
          _padded(
            NoticeBanner(
              tone: tone,
              title: 'Caisse fermée',
              message: 'Ouvrez-la pour pouvoir encaisser.',
            ),
          ),
        );
        expect(find.byIcon(icon), findsOneWidget);
        expect(find.text('Caisse fermée'), findsOneWidget);
        expect(find.text('Ouvrez-la pour pouvoir encaisser.'), findsOneWidget);
      });
    }
  });

  testWidgets('état vide : aligné à gauche, titre puis action', (tester) async {
    var taps = 0;
    await pumpGolden(
      tester,
      EmptyState(
        icon: AppIcons.tag,
        title: 'Aucune catégorie',
        message: 'Regroupez vos produits pour les retrouver plus vite.',
        actionLabel: 'Ajouter une catégorie',
        onAction: () => taps++,
      ),
    );
    final left = tester.getTopLeft(find.text('Aucune catégorie')).dx;
    expect(
      tester
          .getTopLeft(
            find.text('Regroupez vos produits pour les retrouver plus vite.'),
          )
          .dx,
      left,
    );
    await tester.tap(find.text('Ajouter une catégorie'));
    expect(taps, 1);
  });

  testWidgets('chargement : immobile si les animations sont réduites', (
    tester,
  ) async {
    Future<void> pump({required bool reduce}) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: const SkeletonBox(height: 16),
        ),
      ),
    );
    await pump(reduce: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    await pump(reduce: true);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
