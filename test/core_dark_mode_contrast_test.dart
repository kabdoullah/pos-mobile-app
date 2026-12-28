import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_colors.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/index.dart';

/// Ratio de contraste WCAG entre deux couleurs opaques.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('les nouveaux jetons suivent copyWith et l’interpolation', () {
    const light = AppColors.light;
    const dark = AppColors.dark;
    const probe = Color(0xFF123456);
    for (final read in <Color Function(AppColors)>[
      (c) => c.keyBorder,
      (c) => c.keyEdge,
      (c) => c.actionEdge,
      (c) => c.selectedBorder,
      (c) => c.chartActive,
      (c) => c.chartMuted,
    ]) {
      expect(read(light.lerp(dark, 1)), read(dark));
      expect(read(light.copyWith()), read(light));
      expect(
        read(
          light.copyWith(
            keyBorder: probe,
            keyEdge: probe,
            actionEdge: probe,
            selectedBorder: probe,
            chartActive: probe,
            chartMuted: probe,
          ),
        ),
        probe,
      );
    }
  });

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    final background = theme.scaffoldBackgroundColor;
    final c = theme.extension<AppColors>()!;
    final cs = theme.colorScheme;

    // (nom, premier plan, fond, ratio minimal)
    final pairs = <(String, Color, Color, double)>[
      ('texte sur fond', c.textPrimary, c.canvas, 4.5),
      ('texte sur surface', c.textPrimary, c.surface, 4.5),
      ('texte secondaire sur fond', c.textSecondary, c.canvas, 4.5),
      ('texte secondaire sur surface', c.textSecondary, c.surface, 4.5),
      ('texte secondaire sur repos', c.textSecondary, c.surfaceSunken, 4.5),
      ('texte sur action', c.onAction, c.action, 4.5),
      ('texte sur action appuyée', c.onAction, c.actionPressed, 4.5),
      ('lien sur fond', c.actionText, c.canvas, 4.5),
      ('lien sur surface', c.actionText, c.surface, 4.5),
      ('lien sur repos', c.actionText, c.surfaceSunken, 4.5),
      ('montant de marque sur fond', c.brand, c.canvas, 4.5),
      ('texte sur choisi', c.onActionSubtle, c.actionSubtle, 4.5),
      ('lien sur choisi', c.actionText, c.actionSubtle, 4.5),
      ('réussite sur son fond', c.success, c.successSubtle, 4.5),
      ('réussite sur fond', c.success, c.canvas, 4.5),
      ('à surveiller sur son fond', c.warning, c.warningSubtle, 4.5),
      ('à surveiller sur fond', c.warning, c.canvas, 4.5),
      ('erreur sur son fond', c.error, c.errorSubtle, 4.5),
      ('texte d’erreur sur son fond', c.onErrorSubtle, c.errorSubtle, 4.5),
      ('erreur sur fond', c.error, c.canvas, 4.5),
      ('texte sur erreur', cs.onError, cs.error, 4.5),
      ('texte sur secondaire', cs.onSecondary, cs.secondary, 4.5),
      ('action d’un message', cs.inversePrimary, cs.inverseSurface, 4.5),
      ('performance', c.performanceText, c.performanceSubtle, 4.5),
      ('comparaison', c.compareText, c.canvas, 4.5),
      ('comparaison sur pastille', c.compareText, c.compareMuted, 4.5),
      ('contour de champ', c.borderStrong, c.surface, 3),
      ('contour choisi sur fond', c.selectedBorder, c.canvas, 3),
      ('contour choisi sur surface', c.selectedBorder, c.surface, 3),
      ('barre active du graphique', c.chartActive, c.canvas, 3),
    ];
    for (final (label, foreground, back, minimum) in pairs) {
      test('$label ≥ $minimum:1, thème $name', () {
        expect(contrast(foreground, back), greaterThanOrEqualTo(minimum));
      });
    }

    testWidgets('jour courant du calendrier lisible (≥ 4.5:1), thème $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: DatePickerDialog(
            initialDate: DateTime(2026, 12, 10),
            firstDate: DateTime(2026, 12),
            lastDate: DateTime(2026, 12, 31),
            currentDate: DateTime(2026, 12, 20),
          ),
        ),
      );
      final today = tester
          .renderObject<RenderParagraph>(find.text('20'))
          .text
          .style!
          .color!;
      expect(contrast(today, c.surface), greaterThanOrEqualTo(4.5));
    });

    testWidgets('icône d’état vide lisible (≥ 3:1), thème $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Aucun produit',
              message: 'Ajoutez votre premier produit.',
            ),
          ),
        ),
      );
      final icon = tester.widget<Icon>(find.byIcon(Icons.inventory_2_outlined));
      expect(contrast(icon.color!, background), greaterThanOrEqualTo(3));
    });

    testWidgets('indicateur de chargement visible (≥ 3:1), thème $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: Center(child: AppLoadingIndicator())),
        ),
      );
      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(contrast(indicator.color!, background), greaterThanOrEqualTo(3));
    });

    testWidgets('dialogue de confirmation lisible (≥ 4.5:1), thème $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showConfirmDialog(
                context,
                title: 'Vider le panier ?',
                message: 'Tous les articles seront supprimés.',
                confirmLabel: 'Vider',
                isDangerous: true,
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      final dialogSurface =
          theme.dialogTheme.backgroundColor ??
          theme.colorScheme.surfaceContainerHigh;
      // Couleur effectivement peinte (style du thème fusionné).
      Color painted(String text) => tester
          .renderObject<RenderParagraph>(find.text(text))
          .text
          .style!
          .color!;

      expect(
        contrast(painted('Annuler'), dialogSurface),
        greaterThanOrEqualTo(4.5),
      );

      // Action destructive : texte `error` sur la face de la touche.
      final face = AppColors.of(tester.element(find.text('Vider'))).surface;
      expect(contrast(painted('Vider'), face), greaterThanOrEqualTo(4.5));
    });
  }
}
