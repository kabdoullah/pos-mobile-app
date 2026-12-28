import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/sales/presentation/pages/sale_scanner_page.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';

import 'golden_harness.dart';
import 'permission_fixtures.dart';

class _Catalog extends Mock implements CatalogRepository {}

/// Caméra simulée : une image grise, aucun code lu.
class _Camera extends MobileScannerPlatform {
  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();

  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Widget buildCameraView() => const ColoredBox(color: Color(0xFF55504B));

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async =>
      const MobileScannerViewAttributes(
        cameraDirection: CameraFacing.back,
        currentTorchMode: TorchState.off,
        size: Size(390, 300),
      );

  @override
  Future<void> stop() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Future<void> dispose() async {}
}

Product _p(String name, int price, {int stock = 24}) => Product(
  id: name,
  name: name,
  sellingPrice: Decimal.fromInt(price),
  currentStock: stock,
  updatedAt: DateTime(2026),
);

final _products = [
  _p('Savon de ménage', 300),
  _p('Huile végétale 1 L', 1500),
  _p('Sucre en morceaux', 1000, stock: 1),
];

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final before = MobileScannerPlatform.instance;
  MobileScannerPlatform.instance = _Camera();
  addTearDown(() => MobileScannerPlatform.instance = before);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  messenger.setMockMethodCallHandler(
    permissions,
    (call) async => switch (call.method) {
      'requestPermissions' => {for (final p in call.arguments as List) p: 1},
      _ => 1,
    },
  );
  addTearDown(() => messenger.setMockMethodCallHandler(permissions, null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        allPermissionsOverride,
        catalogRepositoryProvider.overrideWithValue(_Catalog()),
        for (final product in _products)
          productProvider(product.id).overrideWith((ref) async => product),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const SaleScannerPage(),
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SaleScannerPage)),
  );
  for (final product in _products) {
    container.read(cartProvider.notifier).addItem(product);
  }
  // Pas de pumpAndSettle : la caméra peut afficher un indicateur.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    // mobile_scanner prévient le bouton « Lampe » pendant la construction de
    // l'écran : une alerte de débogage, sans effet dans l'app publiée.
    final error = tester.takeException();
    if (error != null) expect('$error', contains('called during build'));
  }
  return container;
}

/// Touche de la ligne du [index]-ième article affiché.
Finder _key(String tooltip, int index) => find.byTooltip(tooltip).at(index);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  testWidgets('dernier scanné en tête, + et − modifient le panier', (
    tester,
  ) async {
    final container = await _pump(tester);
    final cart = container.read(cartProvider.notifier);
    expect(
      tester.getTopLeft(find.text('Sucre en morceaux')).dy,
      lessThan(tester.getTopLeft(find.text('Savon de ménage')).dy),
    );

    // L'huile est la deuxième ligne.
    await tester.tap(_key('Augmenter', 1));
    await tester.pump();
    expect(cart.quantityOf('Huile végétale 1 L'), 2);
    await tester.tap(find.byTooltip('Diminuer'));
    await tester.pump();
    expect(cart.quantityOf('Huile végétale 1 L'), 1);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('+ ne dépasse pas le stock', (tester) async {
    final container = await _pump(tester);
    await tester.tap(_key('Augmenter', 0));
    await tester.pump();
    expect(
      container.read(cartProvider.notifier).quantityOf('Sucre en morceaux'),
      1,
    );
    expect(find.text('Stock insuffisant, il en reste 1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('− à 1 retire la ligne ; Annuler la remet à sa place', (
    tester,
  ) async {
    final container = await _pump(tester);
    List<String> names() => [
      for (final item in container.read(cartProvider).items) item.productName,
    ];
    final before = names();
    await tester.tap(find.byTooltip('Retirer Huile végétale 1 L'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(names(), hasLength(2));
    await tester.tap(find.text('Annuler'));
    await tester.pump();
    expect(names(), before);
    await tester.pump(const Duration(seconds: 5));
  });

  for (final (name, size) in [
    ('scanner', const Size(390, 844)),
    ('scanner_small', const Size(320, 568)),
    ('scanner_landscape', const Size(844, 390)),
  ]) {
    testWidgets('image de référence : $name', (tester) async {
      await _pump(tester, size: size);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/sale_$name.png'),
      );
      await tester.pump(const Duration(seconds: 1));
    }, skip: skipGoldens);
  }
}
