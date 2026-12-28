import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/inventory/domain/entities/stock_summary.dart';
import 'package:mobile/features/inventory/presentation/providers/inventory_providers.dart';

Product product(
  String name, {
  int? stock,
  int? min,
  String price = '500',
  String? barcode,
}) => Product(
  id: name,
  name: name,
  sellingPrice: Decimal.parse(price),
  currentStock: stock,
  minStock: min,
  barcode: barcode,
  updatedAt: DateTime(2026),
);

final catalog = [
  product(
    'Coca-Cola',
    stock: 24,
    min: 10,
    price: '2500',
    barcode: '5449000000996',
  ),
  product('Eau', stock: 2, min: 5),
  product('Riz', stock: 0, price: '8000'),
  product('Sucre', stock: 3, min: 5),
  product('Pain'), // stock non suivi
];

void main() {
  group('StockSummary.fromProducts', () {
    test('compte, valeur au prix de vente, alertes', () {
      final summary = StockSummary.fromProducts(catalog);
      expect(summary.productCount, 5);
      // 24×2500 + 2×500 + 3×500 (rupture et non suivi : 0)
      expect(summary.stockValue, Decimal.parse('62500'));
      // Les ruptures sont comptées à part.
      expect(summary.lowStockCount, 2);
      expect(summary.outOfStockCount, 1);
    });

    test('catalogue vide', () {
      final summary = StockSummary.fromProducts(const []);
      expect(summary.productCount, 0);
      expect(summary.stockValue, Decimal.zero);
    });
  });

  group('filterStockProducts', () {
    List<String> names(List<Product> products) =>
        products.map((p) => p.name).toList();

    test('tous : ordre d’origine', () {
      expect(names(filterStockProducts(catalog, filter: StockFilter.all)), [
        'Coca-Cola',
        'Eau',
        'Riz',
        'Sucre',
        'Pain',
      ]);
    });

    test(
      'tous, alertes d’abord : ruptures, stock bas, puis ordre d’origine',
      () {
        expect(
          names(
            filterStockProducts(
              catalog,
              filter: StockFilter.all,
              alertsFirst: true,
            ),
          ),
          ['Riz', 'Eau', 'Sucre', 'Coca-Cola', 'Pain'],
        );
      },
    );

    test('alertes d’abord : un stock négatif compte comme une rupture', () {
      final products = [
        product('Ananas', stock: 8),
        product('Beurre', stock: 1, min: 5),
        product('Café', stock: -2),
      ];
      expect(
        names(
          filterStockProducts(
            products,
            filter: StockFilter.all,
            alertsFirst: true,
          ),
        ),
        ['Café', 'Beurre', 'Ananas'],
      );
    });

    test('stock bas : sans les ruptures, stock croissant', () {
      expect(
        names(filterStockProducts(catalog, filter: StockFilter.lowStock)),
        ['Eau', 'Sucre'],
      );
    });

    test('ruptures uniquement', () {
      expect(
        names(filterStockProducts(catalog, filter: StockFilter.outOfStock)),
        ['Riz'],
      );
    });

    test('filtre par catégorie, combiné aux autres filtres', () {
      final categorized = [
        product('Coca', stock: 3, min: 10).copyWith(categoryId: 'boissons'),
        product('Eau', stock: 50, min: 5).copyWith(categoryId: 'boissons'),
        product('Riz', stock: 1, min: 5).copyWith(categoryId: 'epicerie'),
      ];
      expect(
        names(
          filterStockProducts(
            categorized,
            filter: StockFilter.all,
            categoryId: 'boissons',
          ),
        ),
        ['Coca', 'Eau'],
      );
      expect(
        names(
          filterStockProducts(
            categorized,
            filter: StockFilter.lowStock,
            categoryId: 'boissons',
          ),
        ),
        ['Coca'],
      );
    });

    test('recherche par nom (casse ignorée) ou code-barres', () {
      expect(
        names(
          filterStockProducts(catalog, filter: StockFilter.all, query: 'cOCA'),
        ),
        ['Coca-Cola'],
      );
      expect(
        names(
          filterStockProducts(catalog, filter: StockFilter.all, query: '54490'),
        ),
        ['Coca-Cola'],
      );
      expect(
        filterStockProducts(
          catalog,
          filter: StockFilter.lowStock,
          query: 'coca',
        ),
        isEmpty,
      );
    });
  });
}
