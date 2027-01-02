import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_layout.dart';
import 'package:mobile/features/auth/presentation/widgets/code_entry_panel.dart';
import 'package:mobile/features/auth/presentation/widgets/pin_numpad.dart';

/// Le clavier du code reste en bas de l'écran, sous le pouce : sur un
/// téléphone haut, le vide ne s'accumule pas dessous (R-31).
void main() {
  const safe = FakeViewPadding(top: 44, bottom: 24);

  Future<void> pump(
    WidgetTester tester,
    Size size, {
    Widget header = const ProfileGreeting(name: 'Awa'),
    bool headerOnTop = false,
    String? message,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = safe;
    tester.view.viewPadding = safe;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: CodeEntryView(
          header: header,
          headerOnTop: headerOnTop,
          code: const PinDots(filledCount: 0, length: 6),
          message: message,
          onDigit: (_) {},
          onBackspace: () {},
          footer: TextButton(
            onPressed: () {},
            child: const Text('Code PIN oublié ?'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(393, 873), Size(428, 926), Size(360, 800)]) {
    testWidgets('téléphone $size : clavier en bas, vide réparti', (
      tester,
    ) async {
      await pump(tester, size);

      final footer = tester.getRect(find.byType(TextButton));
      expect(size.height - safe.bottom - footer.bottom, lessThanOrEqualTo(16));

      // Autant d'espace au-dessus de l'accueil qu'entre les points et le
      // clavier, aux marges fixes près.
      final above = tester.getRect(find.byType(ProfileGreeting)).top - safe.top;
      final below =
          tester.getRect(find.byType(PinNumpad)).top -
          tester.getRect(find.byType(PinDots)).bottom;
      expect((above - below).abs(), lessThan(40));
    });
  }

  testWidgets('un message ne déplace pas le clavier', (tester) async {
    await pump(tester, const Size(393, 873));
    final before = tester.getRect(find.byType(PinNumpad));

    await pump(
      tester,
      const Size(393, 873),
      message: 'Code incorrect. Il vous reste 2 tentatives.',
    );

    expect(tester.getRect(find.byType(PinNumpad)), before);
  });

  testWidgets('écran avec un titre : le titre reste en haut', (tester) async {
    await pump(
      tester,
      const Size(393, 873),
      header: const AuthHeader(title: 'Nouveau code PIN', subtitle: 'Six.'),
      headerOnTop: true,
    );

    expect(
      tester.getRect(find.byType(AuthHeader)).top,
      lessThanOrEqualTo(safe.top + 16),
    );
    final footer = tester.getRect(find.byType(TextButton));
    expect(873 - safe.bottom - footer.bottom, lessThanOrEqualTo(16));
  });

  testWidgets('petit écran, grand texte : tout reste accessible', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, const Size(320, 568));

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Code PIN oublié ?'));
    await tester.pumpAndSettle();
    expect(find.text('Code PIN oublié ?').hitTestable(), findsOneWidget);
  });
}
