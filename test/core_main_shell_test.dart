import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/router/main_shell.dart';
import 'package:mobile/core/widgets/app_navigation.dart';
import 'package:mobile/core/widgets/native_tab_bar.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';

const _names = ['Accueil', 'Vendre', 'Stock', 'Historique', 'Paramètres'];

class _FakeStore extends StoreConfig {
  _FakeStore(this.name);

  final String name;

  @override
  Future<Store?> build() async => Store(name: name, isSubjectToVat: false);
}

/// Page d'onglet avec ce qu'une rotation pourrait faire perdre : une saisie et
/// une position de défilement.
class _TabPage extends StatelessWidget {
  const _TabPage(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      key: PageStorageKey(name),
      children: [
        Text('page $name'),
        const TextField(),
        for (var i = 0; i < 60; i++)
          SizedBox(height: 50, child: Text('$name $i')),
        SizedBox(height: MediaQuery.paddingOf(context).bottom),
      ],
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
  EdgeInsets padding = EdgeInsets.zero,
  String storeName = 'Boutique Chez Awa',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(
    left: padding.left,
    top: padding.top,
    right: padding.right,
    bottom: padding.bottom,
  );
  tester.view.viewPadding = tester.view.padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: '/0',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(navigationShell: shell),
        branches: [
          for (final (i, name) in _names.indexed)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/$i',
                  builder: (_, _) => _TabPage(name),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, _) => const Text('page empilée'),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storeConfigProvider.overrideWith(() => _FakeStore(storeName)),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

/// Onglet [name] dans la navigation, quelle que soit sa forme.
Finder _tab(String name) =>
    find.descendant(of: find.byType(NavigationItem), matching: find.text(name));

void main() {
  group('forme selon la place disponible', () {
    NavigationLayout at(double w, double h, TargetPlatform platform) =>
        navigationLayoutFor(Size(w, h), platform);

    test('Android : 599 / 600 et 1199 / 1200', () {
      const android = TargetPlatform.android;
      expect(at(599, 900, android), NavigationLayout.bar);
      expect(at(600, 900, android), NavigationLayout.rail);
      expect(at(1199, 900, android), NavigationLayout.rail);
      expect(at(1200, 900, android), NavigationLayout.sidebar);
      expect(at(844, 390, android), NavigationLayout.rail);
    });

    test(
      'iPhone : barre d’iOS dans les deux sens ; iPad comme une tablette',
      () {
        const ios = TargetPlatform.iOS;
        expect(at(390, 844, ios), NavigationLayout.nativeBar);
        expect(at(932, 430, ios), NavigationLayout.nativeBar);
        expect(at(820, 1180, ios), NavigationLayout.rail);
        expect(at(1366, 1024, ios), NavigationLayout.sidebar);
        // iPad en écran partagé : la place compte, pas l'appareil.
        expect(at(507, 1180, ios), NavigationLayout.nativeBar);
      },
    );
  });

  for (final (label, size, type) in const [
    ('barre', Size(390, 844), AppTabBar),
    ('rail', Size(1024, 768), AppRail),
    ('rail en paysage', Size(800, 360), AppRail),
    ('menu latéral', Size(1366, 1024), AppSidebar),
  ]) {
    testWidgets('$label : cinq onglets dans l’ordre, un seul choisi', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, size);
      expect(find.byType(type), findsOneWidget);
      expect(
        tester
            .widgetList<NavigationItem>(find.byType(NavigationItem))
            .map((item) => item.destination.label),
        _names,
      );

      for (final name in ['Stock', 'Paramètres', 'Vendre', 'Accueil']) {
        await tester.tap(_tab(name));
        await tester.pumpAndSettle();
        expect(find.text('page $name'), findsOneWidget);
        for (final other in _names) {
          expect(
            tester.getSemantics(_tab(other)),
            isSemantics(
              label: other,
              isButton: true,
              isSelected: other == name,
              hasTapAction: true,
            ),
          );
        }
      }
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets('rotation et changement de largeur : onglet, saisie et '
      'défilement gardés', (tester) async {
    await _pump(tester, const Size(390, 844));
    await tester.tap(_tab('Stock'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'riz');
    await tester.tap(_tab('Vendre'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    double offset() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    final before = offset();
    expect(before, greaterThan(300));

    for (final size in const [
      Size(844, 390),
      Size(1366, 1024),
      Size(390, 844),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(offset(), before, reason: '$size');
    }
    await tester.tap(_tab('Stock'));
    await tester.pumpAndSettle();
    expect(find.text('riz'), findsOneWidget);
  });

  testWidgets('retaper l’onglet ouvert le ramène à sa première page', (
    tester,
  ) async {
    await _pump(tester, const Size(1024, 768));
    GoRouter.of(tester.element(find.text('page Accueil'))).go('/0/detail');
    await tester.pumpAndSettle();
    expect(find.text('page empilée'), findsOneWidget);
    await tester.tap(_tab('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('page Accueil'), findsOneWidget);
  });

  testWidgets('menu latéral : nom de la boutique en tête', (tester) async {
    await _pump(tester, const Size(1280, 800));
    expect(find.text('Boutique Chez Awa'), findsOneWidget);
  });

  for (final size in const [
    Size(320, 568),
    Size(740, 320),
    Size(600, 960),
    Size(1200, 700),
  ]) {
    testWidgets('texte à 200 % en $size : rien ne déborde', (tester) async {
      await _pump(
        tester,
        size,
        textScale: 2,
        storeName: 'Boutique Chez Awa — Cocody Angré 8e tranche',
      );
      expect(tester.takeException(), isNull);
      expect(_tab('Paramètres'), findsOneWidget);
    });
  }

  for (final size in const [Size(1024, 768), Size(844, 390)]) {
    testWidgets('clavier ouvert en $size : le rail ne bouge pas', (
      tester,
    ) async {
      await _pump(tester, size);
      List<Rect> places() => [
        for (final name in _names) tester.getRect(_tab(name)),
        tester.getRect(find.byType(ListView)).topLeft & Size.zero,
      ];
      final before = places();
      tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.52);
      await tester.pumpAndSettle();
      expect(places(), before);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('rail : la page garde la marge du bas du système', (
    tester,
  ) async {
    await _pump(
      tester,
      const Size(800, 1200),
      padding: const EdgeInsets.only(bottom: 24),
    );
    final context = tester.element(find.byType(_TabPage));
    expect(MediaQuery.paddingOf(context).bottom, 24);
  });

  testWidgets('paysage : ni la navigation ni la page sous l’encoche', (
    tester,
  ) async {
    await _pump(
      tester,
      const Size(844, 390),
      padding: const EdgeInsets.only(left: 40, right: 30),
    );
    expect(tester.getTopLeft(find.byType(AppRail)).dx, 40);
    expect(tester.getTopRight(find.byType(ListView)).dx, 814);
  });

  group('iPhone', () {
    late List<MethodCall> platformCalls;
    late List<MethodCall> barCalls;

    setUp(() {
      platformCalls = [];
      barCalls = [];
    });

    Future<void> pumpPhone(WidgetTester tester) async {
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
          platformCalls.add(call);
          if (call.method == 'create') {
            final id = (call.arguments as Map<Object?, Object?>)['id']! as int;
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              MethodChannel('$nativeTabBarViewType/$id'),
              (call) async {
                barCalls.add(call);
                return null;
              },
            );
          }
          return null;
        });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );
      await _pump(
        tester,
        const Size(390, 844),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
      );
    }

    Map<Object?, Object?> creation() =>
        platformCalls.singleWhere((c) => c.method == 'create').arguments
            as Map<Object?, Object?>;

    Future<void> nativeTap(WidgetTester tester, int index) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        '$nativeTabBarViewType/${creation()['id']}',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('select', index),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'vraie barre d’iOS : noms, icônes et onglet courant transmis',
      (tester) async {
        await pumpPhone(tester);
        expect(find.byType(NativeTabBar), findsOneWidget);
        expect(find.byType(AppTabBar), findsNothing);
        expect(creation()['viewType'], nativeTabBarViewType);
        final params =
            const StandardMessageCodec().decodeMessage(
                  ByteData.sublistView(creation()['params']! as Uint8List),
                )!
                as Map<Object?, Object?>;
        expect(params['selected'], 0);
        expect(params['isDark'], false);
        expect(
          (params['items']! as List<Object?>).cast<Map<Object?, Object?>>().map(
            (item) => item['label'],
          ),
          _names,
        );
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'appui dans la barre d’iOS : l’onglet change, sans boucle',
      (tester) async {
        await pumpPhone(tester);
        await nativeTap(tester, 2);
        expect(find.text('page Stock'), findsOneWidget);
        // La barre affiche déjà l'onglet touché : rien à lui renvoyer.
        expect(barCalls, isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'onglet changé ailleurs dans l’app : la barre d’iOS suit',
      (tester) async {
        await pumpPhone(tester);
        StatefulNavigationShell.of(
          tester.element(find.text('page Accueil')),
        ).goBranch(3);
        await tester.pumpAndSettle();
        expect(
          barCalls.map(
            (c) => (c.arguments as Map<Object?, Object?>)['selected'],
          ),
          [3],
        );
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'iPhone en paysage, puis iPad élargi : saisie gardée',
      (tester) async {
        await pumpPhone(tester);
        await tester.enterText(find.byType(TextField), 'riz');
        for (final (size, bar) in const [
          (Size(844, 390), true),
          (Size(1024, 768), false),
          (Size(390, 844), true),
        ]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(
            find.byType(NativeTabBar),
            bar ? findsOneWidget : findsNothing,
          );
          expect(find.text('riz'), findsOneWidget, reason: '$size');
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'la page passe sous la barre, et sa fin reste atteignable',
      (tester) async {
        await pumpPhone(tester);
        expect(tester.getBottomLeft(find.byType(ListView)).dy, 844);
        final barTop = tester.getTopLeft(find.byType(NativeTabBar)).dy;
        await tester.drag(find.byType(ListView), const Offset(0, -9000));
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(find.text('Accueil 59')).dy,
          lessThanOrEqualTo(barTop),
        );
        final context = tester.element(find.text('Accueil 59'));
        // Bouton flottant et messages se placent d'après cette marge.
        expect(MediaQuery.viewPaddingOf(context).bottom, 844 - barTop);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });
}
