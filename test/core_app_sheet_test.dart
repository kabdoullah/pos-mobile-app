import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/index.dart';

Future<void> _open(
  WidgetTester tester,
  TargetPlatform platform, {
  bool enableDrag = true,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light().copyWith(platform: platform),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSheet<void>(
              context: context,
              enableDrag: enableDrag,
              builder: (_) => const SafeArea(
                child: SizedBox(
                  key: Key('contenu'),
                  height: 200,
                  width: double.infinity,
                ),
              ),
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  if (reduceMotion) {
    await tester.pump();
    await tester.pump();
  } else {
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Android : collée en bas, bords arrondis en haut', (
    tester,
  ) async {
    await _open(tester, TargetPlatform.android);
    final sheet = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Material),
          )
          .first,
    );
    final path = sheet.shape!.getOuterPath(const Rect.fromLTWH(0, 0, 390, 300));
    expect(path.contains(const Offset(1, 299)), isTrue);
    expect(path.contains(const Offset(1, 1)), isFalse);
    expect(tester.getRect(find.byKey(const Key('contenu'))).bottom, 810);
  });

  testWidgets('iPhone : flottante, à 8 des bords', (tester) async {
    await _open(tester, TargetPlatform.iOS);
    final sheet = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Material),
          )
          .first,
    );
    final path = sheet.shape!.getOuterPath(const Rect.fromLTWH(0, 0, 390, 300));
    expect(path.getBounds(), const Rect.fromLTRB(8, 0, 382, 292));
    final content = tester.getRect(find.byKey(const Key('contenu')));
    expect(content.left, 8);
    // La marge flottante compte dans la zone réservée à la barre du système.
    expect(content.bottom, 810);
  });

  testWidgets('poignée quand la feuille se tire', (tester) async {
    await _open(tester, TargetPlatform.android);
    expect(find.byKey(appSheetHandleKey), findsOneWidget);
  });

  testWidgets('feuille à choix obligatoire : pas de poignée', (tester) async {
    await _open(tester, TargetPlatform.android, enableDrag: false);
    expect(find.byKey(appSheetHandleKey), findsNothing);
  });

  testWidgets('animations réduites : ouverte aussitôt', (tester) async {
    await _open(tester, TargetPlatform.android, reduceMotion: true);
    expect(tester.getRect(find.byKey(const Key('contenu'))).bottom, 810);
  });

  testWidgets('verrouillage pendant qu’une feuille est ouverte : elle ne reste '
      'pas sur l’écran de code', (tester) async {
    final router = GoRouter(
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, _) => Scaffold(
                    body: TextButton(
                      onPressed: () => showAppSheet<void>(
                        context: context,
                        builder: (_) => const Text('montants de la caisse'),
                      ),
                      child: const Text('ouvrir'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/unlock',
          builder: (_, _) => const Scaffold(body: Text('code PIN')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('montants de la caisse'), findsOneWidget);

    router.go('/unlock');
    await tester.pumpAndSettle();

    expect(find.text('code PIN'), findsOneWidget);
    expect(find.text('montants de la caisse'), findsNothing);
  });

  testWidgets('toucher à côté ferme la feuille', (tester) async {
    await _open(tester, TargetPlatform.android);
    await tester.tapAt(const Offset(195, 100));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('contenu')), findsNothing);
  });

  test('un seul point d’entrée : aucun showModalBottomSheet ailleurs', () {
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('core/widgets/app_sheet.dart') &&
            file.readAsStringSync().contains('showModalBottomSheet'))
          file.path,
    ];
    expect(offenders, isEmpty);
  });
}
