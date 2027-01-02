import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_animations.dart';
import 'package:mobile/app/theme/app_colors.dart';
import 'package:mobile/app/theme/app_spacing.dart';
import 'package:mobile/app/theme/app_typography.dart';
import 'package:mobile/app/theme/key_decoration.dart';

import 'golden_harness.dart';

/// Construit la décoration dans un vrai contexte de thème.
Future<KeyDecoration> _build(
  WidgetTester tester,
  KeyState state, {
  bool primary = false,
  double edge = 4,
}) async {
  late KeyDecoration decoration;
  await pumpGolden(
    tester,
    Builder(
      builder: (context) {
        decoration = KeyDecoration.of(
          context,
          state: state,
          primary: primary,
          edge: edge,
        );
        return const SizedBox();
      },
    ),
  );
  return decoration;
}

void main() {
  setUpAll(loadAppFonts);
  const light = AppColors.light;

  testWidgets('au repos : bord de 4 et contour de touche', (tester) async {
    final key = await _build(tester, KeyState.rest);
    expect(key.face, light.surface);
    expect(key.edge, 4);
    expect(key.edgeColor, light.keyEdge);
    expect(key.borderColor, light.keyBorder);
    expect(key.borderWidth, 1.5);
    expect(key.radius, AppSpacing.radiusKey);
  });

  testWidgets('appuyée : le bord se réduit de moitié', (tester) async {
    expect((await _build(tester, KeyState.pressed)).edge, 2);
    expect((await _build(tester, KeyState.pressed, edge: 3)).edge, 1.5);
  });

  testWidgets('choisie : or pâle, contour et bord cacao', (tester) async {
    final key = await _build(tester, KeyState.selected);
    expect(key.face, light.actionSubtle);
    expect(key.borderColor, light.selectedBorder);
    expect(key.borderWidth, 2);
    expect(key.edgeColor, light.selectedBorder);
  });

  testWidgets('inactive : zone de repos, sans relief ni contour', (
    tester,
  ) async {
    for (final primary in [true, false]) {
      final key = await _build(tester, KeyState.disabled, primary: primary);
      expect(key.face, light.surfaceSunken);
      expect(key.edge, 0);
      expect(key.borderWidth, 0);
    }
  });

  testWidgets('action principale : cacao, sans contour', (tester) async {
    final key = await _build(tester, KeyState.rest, primary: true);
    expect(key.face, light.action);
    expect(key.edgeColor, light.actionEdge);
    expect(key.borderWidth, 0);
    final pressed = await _build(tester, KeyState.pressed, primary: true);
    expect(pressed.face, light.actionPressed);
    expect(pressed.edge, 2);
  });

  test('l’interpolation passe d’un état à l’autre', () {
    const a = KeyDecoration(
      face: Color(0xFF000000),
      edgeColor: Color(0xFF000000),
      borderColor: Color(0xFF000000),
    );
    const b = KeyDecoration(
      face: Color(0xFFFFFFFF),
      edgeColor: Color(0xFFFFFFFF),
      borderColor: Color(0xFFFFFFFF),
      edge: 2,
      borderWidth: 2,
    );
    expect(Decoration.lerp(a, b, 0), a);
    expect(Decoration.lerp(a, b, 1), b);
    expect((Decoration.lerp(a, b, 0.5)! as KeyDecoration).edge, 3);
  });

  testWidgets('AppMotion : durée nulle si les animations sont réduites', (
    tester,
  ) async {
    Future<Duration> read({required bool reduced}) async {
      late Duration duration;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Builder(
            builder: (context) {
              duration = AppMotion.of(context, AppAnimations.sheet);
              return const SizedBox();
            },
          ),
        ),
      );
      return duration;
    }

    expect(await read(reduced: false), const Duration(milliseconds: 240));
    expect(await read(reduced: true), Duration.zero);
  });

  for (final brightness in Brightness.values) {
    testWidgets('états d’une touche, thème ${brightness.name}', (tester) async {
      await pumpGolden(
        tester,
        Builder(
          builder: (context) {
            final colors = AppColors.of(context);
            Widget key(String label, KeyState state, {bool primary = false}) {
              final foreground = switch (state) {
                KeyState.disabled => colors.textSecondary,
                KeyState.selected => colors.onActionSubtle,
                _ => primary ? colors.onAction : colors.textPrimary,
              };
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: DecoratedBox(
                  decoration: KeyDecoration.of(
                    context,
                    state: state,
                    primary: primary,
                  ),
                  child: SizedBox(
                    height: 62,
                    child: Center(
                      child: Text(
                        label,
                        style: AppTypography.actionLabel.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                key('Repos', KeyState.rest),
                key('Appuyée', KeyState.pressed),
                key('Choisie', KeyState.selected),
                key('Inactive', KeyState.disabled),
                key('Encaisser', KeyState.rest, primary: true),
                key('Encaisser, appuyée', KeyState.pressed, primary: true),
              ],
            );
          },
        ),
        size: const Size(390, 500),
        brightness: brightness,
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/keys_${brightness.name}.png'),
      );
    }, skip: skipGoldens);
  }
}
