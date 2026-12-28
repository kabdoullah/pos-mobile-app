import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/icons/app_icons.dart';
import 'package:mobile/core/widgets/app_navigation.dart';

import 'golden_harness.dart';

const _destinations = [
  NavigationDestinationData(
    label: 'Accueil',
    icon: AppIcons.storefront,
    selectedIcon: AppIcons.storefrontFill,
  ),
  NavigationDestinationData(
    label: 'Vendre',
    icon: AppIcons.cashRegister,
    selectedIcon: AppIcons.cashRegisterFill,
  ),
  NavigationDestinationData(
    label: 'Stock',
    icon: AppIcons.package,
    selectedIcon: AppIcons.packageFill,
  ),
  NavigationDestinationData(
    label: 'Historique',
    icon: AppIcons.receipt,
    selectedIcon: AppIcons.receiptFill,
  ),
  NavigationDestinationData(
    label: 'Paramètres',
    icon: AppIcons.gearSix,
    selectedIcon: AppIcons.gearSixFill,
  ),
];

void _ignore(int _) {}

void main() {
  setUpAll(loadAppFonts);

  const forms = <(String, Size, Widget)>[
    (
      'bar',
      Size(390, 81),
      AppTabBar(
        destinations: _destinations,
        selectedIndex: 0,
        onSelected: _ignore,
      ),
    ),
    (
      'bar_320',
      Size(320, 81),
      AppTabBar(
        destinations: _destinations,
        selectedIndex: 3,
        onSelected: _ignore,
      ),
    ),
    (
      'rail',
      Size(92, 820),
      AppRail(
        destinations: _destinations,
        selectedIndex: 0,
        onSelected: _ignore,
      ),
    ),
    (
      'rail_landscape',
      Size(84, 390),
      AppRail(
        destinations: _destinations,
        selectedIndex: 1,
        onSelected: _ignore,
      ),
    ),
    (
      'sidebar',
      Size(232, 800),
      AppSidebar(
        storeName: 'Boutique Chez Awa',
        destinations: _destinations,
        selectedIndex: 1,
        onSelected: _ignore,
      ),
    ),
  ];

  for (final brightness in Brightness.values) {
    for (final (name, size, child) in forms) {
      testWidgets('$name, ${brightness.name}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brightness == Brightness.light
                ? AppTheme.light()
                : AppTheme.dark(),
            home: Scaffold(body: SizedBox.expand(child: child)),
          ),
        );
        // Le logo est une image : son décodage sort du temps simulé.
        await tester.runAsync(() async {
          for (final image in find.byType(Image).evaluate()) {
            await precacheImage((image.widget as Image).image, image);
          }
        });
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/nav_${name}_${brightness.name}.png'),
        );
      }, skip: skipGoldens);
    }
  }
}
