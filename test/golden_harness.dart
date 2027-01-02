import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';

/// Tailles d'écran de référence de la refonte.
const goldenSizes = <Size>[
  Size(320, 568),
  Size(360, 640),
  Size(390, 844),
  Size(430, 932),
  Size(600, 960),
  Size(768, 1024),
  Size(1024, 768),
  Size(1280, 800),
];

/// Les images de référence sont produites sous macOS. La CI (Ubuntu) dessine
/// les lettres autrement : elle ignore ces tests.
final bool skipGoldens = !Platform.isMacOS;

/// Charge les polices déclarées dans `pubspec.yaml` : sans elles, les tests
/// dessinent des rectangles à la place du texte et des icônes.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<Object?>;
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(entry['family']! as String);
    for (final font
        in (entry['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
}

/// Affiche [child] dans le thème de l'app, à la taille et au réglage de texte
/// demandés.
Future<void> pumpGolden(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.light
          ? AppTheme.light()
          : AppTheme.dark(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(body: SafeArea(child: child)),
        ),
      ),
    ),
  );
  await tester.pump();
}
