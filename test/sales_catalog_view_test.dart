import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/sales/presentation/providers/sale_catalog_layout_provider.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_catalog_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_product_row.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_product_tile.dart';

import 'golden_harness.dart';

Product _product(int i, {String? name}) => Product(
  id: '$i',
  name:
      name ??
      switch (i % 3) {
        0 => 'Produit $i',
        1 => 'Riz parfumé de Thaïlande $i, sac de 25 kilogrammes',
        _ => 'Huile raffinée $i',
      },
  sellingPrice: Decimal.fromInt(500 + i),
  currentStock: 50,
  updatedAt: DateTime(2026),
);

final _products = [for (var i = 0; i < 1000; i++) _product(i)];

Future<void> _pump(
  WidgetTester tester, {
  SaleCatalogLayout layout = SaleCatalogLayout.grid,
  Size size = const Size(360, 640),
  List<Product>? products,
  Map<String, int> cart = const {},
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: SaleCatalogView(
              products: products ?? _products,
              cartQuantities: cart,
              layout: layout,
              onAdd: (_) {},
              onDecrease: (_) {},
              onEditQuantity: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Produit de la première rangée au moins à moitié visible.
String _firstVisible(WidgetTester tester) {
  final finder = find.byWidgetPredicate(
    (w) => w is SaleProductTile || w is SaleProductRow,
  );
  for (final element in finder.evaluate()) {
    final box = element.renderObject! as RenderBox;
    if (box.localToGlobal(Offset(0, box.size.height / 2)).dy >= 0) {
      return switch (element.widget) {
        SaleProductTile(:final product) => product.id,
        SaleProductRow(:final product) => product.id,
        _ => '',
      };
    }
  }
  return '';
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('1 000 produits : seuls les visibles sont construits', (
    tester,
  ) async {
    await _pump(tester);
    expect(
      find.byType(SaleProductTile, skipOffstage: false).evaluate().length,
      lessThan(30),
    );
  });

  testWidgets('grille, liste et rotation gardent le produit en haut', (
    tester,
  ) async {
    await _pump(tester);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    position.jumpTo(30000);
    await tester.pumpAndSettle();
    // Repart d'une rangée alignée : le produit du haut ne fait pas de doute.
    final first = int.parse(_firstVisible(tester));
    expect(first, greaterThan(100));

    await _pump(tester, layout: SaleCatalogLayout.list);
    expect(int.parse(_firstVisible(tester)), closeTo(first, 2));

    await _pump(
      tester,
      layout: SaleCatalogLayout.list,
      size: const Size(800, 600),
    );
    expect(int.parse(_firstVisible(tester)), closeTo(first, 3));

    await _pump(tester, size: const Size(800, 600));
    expect(int.parse(_firstVisible(tester)), closeTo(first, 5));
  });

  testWidgets('le dernier produit reste atteignable', (tester) async {
    for (final layout in SaleCatalogLayout.values) {
      await _pump(tester, layout: layout);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      for (var i = 0; i < 50 && position.extentAfter > 0; i++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
      }
      expect(find.text('Produit 999'), findsOneWidget, reason: '$layout');
    }
  });

  // Les hauteurs sont calculées avant l'affichage : aucun contenu ne doit
  // dépasser la sienne, quelle que soit la taille.
  final hard = [
    _product(0, name: 'Riz parfumé Uncle Ben’s sac de 25 kilogrammes, cassé'),
    _product(1, name: 'Anticonstitutionnellementdélicieux'),
    _product(2, name: 'Eau').copyWith(currentStock: 0),
    _product(3, name: 'Sucre en morceaux').copyWith(
      currentStock: 3,
      minStock: 5,
      sellingPrice: Decimal.fromInt(12500000),
    ),
    _product(4, name: 'Pain'),
  ];
  for (final layout in SaleCatalogLayout.values) {
    for (final width in [320.0, 360.0, 430.0, 600.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('rien ne dépasse : ${layout.name}, $width, ×$scale', (
          tester,
        ) async {
          await _pump(
            tester,
            layout: layout,
            size: Size(width, 2400),
            products: hard,
            cart: const {'0': 12, '3': 3},
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          for (final product in hard) {
            final name = find.text(product.name);
            expect(name, findsOneWidget);
            final item = find.ancestor(
              of: name,
              matching: find.byWidgetPredicate(
                (w) => w is SaleProductTile || w is SaleProductRow,
              ),
            );
            expect(
              tester
                  .getRect(item)
                  .inflate(0.5)
                  .contains(tester.getRect(name).bottomCenter),
              isTrue,
              reason: product.name,
            );
          }
        });
      }
    }
  }
}
