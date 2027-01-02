import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_layout.dart';

import 'home_harness.dart';

/// Android : la zone des gestes, sous la barre du bas, laisse voir l'app.
/// Sans couleur explicite, elle reste noire sous un écran blanc.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  for (final (name, theme, icons) in [
    ('clair', AppTheme.light(), Brightness.dark),
    ('sombre', AppTheme.dark(), Brightness.light),
  ]) {
    void expectClearBars() {
      final style = SystemChrome.latestStyle!;
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.systemNavigationBarIconBrightness, icons);
      expect(style.statusBarColor, Colors.transparent);
      expect(style.statusBarIconBrightness, icons);
    }

    testWidgets(
      "l'accueil passe derrière les barres système ($name)",
      (tester) async {
        await pumpHome(tester, theme: theme, withData: true);
        expectClearBars();
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'la connexion passe derrière les barres système ($name)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const AuthScaffold(child: SizedBox.shrink()),
          ),
        );
        await tester.pumpAndSettle();
        expectClearBars();
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  }
}
