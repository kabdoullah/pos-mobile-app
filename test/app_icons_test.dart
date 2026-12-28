import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_typography.dart';
import 'package:mobile/core/icons/app_icons.dart';

import 'golden_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  test('chaque icône pointe vers une des deux polices embarquées', () {
    for (final MapEntry(key: name, value: icon) in AppIcons.all.entries) {
      expect(
        icon.fontFamily,
        name.endsWith('Fill') ? 'PhosphorFill' : 'Phosphor',
        reason: name,
      );
    }
  });

  test('AppIcons.all cite toutes les constantes déclarées', () {
    final source = File('lib/core/icons/app_icons.dart').readAsStringSync();
    final declared = RegExp(
      r'static const IconData (\w+)',
    ).allMatches(source).map((m) => m[1]).toSet();
    expect(AppIcons.all.keys.toSet(), declared);
  });

  testWidgets('planche des icônes : aucune case vide', (tester) async {
    await pumpGolden(
      tester,
      Wrap(
        children: [
          for (final MapEntry(key: name, value: icon) in AppIcons.all.entries)
            SizedBox(
              width: 97,
              height: 72,
              child: Column(
                children: [
                  Icon(icon, size: 32),
                  Text(
                    name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: AppTypography.navLabel,
                  ),
                ],
              ),
            ),
        ],
      ),
      size: const Size(780, 640),
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/icons.png'),
    );
  }, skip: skipGoldens);
}
