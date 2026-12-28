import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_colors.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/auth/presentation/widgets/pin_numpad.dart';

void main() {
  testWidgets('touches activables par les lecteurs d’écran', (tester) async {
    final handle = tester.ensureSemantics();
    final digits = <String>[];
    var erased = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: PinNumpad(onDigit: digits.add, onBackspace: () => erased++),
        ),
      ),
    );

    // Chaque touche est un bouton avec une action « toucher ».
    expect(
      tester.getSemantics(find.bySemanticsLabel('5')),
      matchesSemantics(
        label: '5',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );

    // Double-tap TalkBack = action sémantique « tap ».
    tester.semantics.tap(find.semantics.byLabel('5'));
    tester.semantics.tap(find.semantics.byLabel('Effacer'));
    await tester.pump();
    expect(digits, ['5']);
    expect(erased, 1);
    handle.dispose();
  });

  testWidgets('code refusé : points tous rouges, saisie annoncée vide', (
    tester,
  ) async {
    final theme = AppTheme.light();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: PinDots(filledCount: 0, length: 6, tone: PinTone.error),
        ),
      ),
    );
    final colors = theme.extension<AppColors>()!;
    expect(_firstDotColor(tester), colors.error);
    expect(find.bySemanticsLabel('0 chiffre saisi sur 6'), findsOneWidget);
  });

  testWidgets('points : cacao en saisie, couleur d’état sinon', (tester) async {
    final theme = AppTheme.light();
    final colors = theme.extension<AppColors>()!;
    for (final (tone, expected) in [
      (PinTone.normal, colors.action),
      (PinTone.error, colors.error),
      (PinTone.warning, colors.warning),
      (PinTone.success, colors.success),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: PinDots(filledCount: 1, length: 6, tone: tone)),
        ),
      );
      await tester.pumpAndSettle();
      expect(_firstDotColor(tester), expected, reason: tone.name);
    }
  });
}

/// Couleur de remplissage du premier point.
Color? _firstDotColor(WidgetTester tester) {
  final dot = tester.widget<AnimatedContainer>(
    find.byType(AnimatedContainer).first,
  );
  return (dot.decoration! as BoxDecoration).color;
}
