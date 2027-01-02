import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/sales/presentation/providers/sale_catalog_layout_provider.dart';
import 'package:mobile/features/sales/presentation/widgets/product_browser.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_product_tile.dart';

Product product(
  String name, {
  int? stock,
  int? minStock,
  String price = '2000',
  String? categoryId,
}) => Product(
  id: name,
  name: name,
  sellingPrice: Decimal.parse(price),
  purchasePrice: Decimal.parse('1234'),
  currentStock: stock,
  minStock: minStock,
  categoryId: categoryId,
  updatedAt: DateTime(2026),
);

final catalog = [
  product('Coca-Cola 33cl', stock: 24, categoryId: 'boissons'),
  product('Fanta', stock: 0, price: '1500', categoryId: 'boissons'),
  product('Pain', price: '250'),
  product('Savon', stock: 3, minStock: 5, price: '300'),
];

/// Prix affiché, « FCFA » lié au montant.
String price(String amount) =>
    keepCurrencyWithAmount(formatFcfa(Decimal.parse(amount)));

/// Appels reçus par le catalogue.
class Calls {
  final adds = <String>[];
  final edits = <String>[];
  int retries = 0;
  final decreases = <String>[];
  int addProduct = 0;
  int scans = 0;
}

Future<Calls> pump(
  WidgetTester tester,
  AsyncValue<List<Product>> products, {
  ThemeData? theme,
  Size size = const Size(360, 640),
  String? categoryId,
  Map<String, int> cartQuantities = const {},
  SaleCatalogLayout layout = SaleCatalogLayout.list,
  bool canAddProduct = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final calls = Calls();
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: Scaffold(
          body: ProductBrowser(
            products: products,
            categoryId: categoryId,
            cartQuantities: cartQuantities,
            layout: layout,
            onAdd: (p) => calls.adds.add(p.id),
            onDecrease: (p) => calls.decreases.add(p.id),
            onEditQuantity: (p) => calls.edits.add(p.id),
            onRetry: () => calls.retries++,
            onScan: () => calls.scans++,
            onAddProduct: canAddProduct ? () => calls.addProduct++ : null,
          ),
        ),
      ),
    ),
  );
  // Pas de pumpAndSettle : les squelettes pulsent en continu.
  await tester.pump();
  return calls;
}

/// Tuiles sur la première rangée.
int columnCount(WidgetTester tester) {
  final tiles = find.byType(SaleProductTile);
  final top = tester.getTopLeft(tiles.first).dy;
  return [
    for (final (i, _) in tiles.evaluate().indexed)
      if (tester.getTopLeft(tiles.at(i)).dy == top) i,
  ].length;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('nom, prix ; stock seulement bas ou épuisé, thème $name', (
      tester,
    ) async {
      await pump(tester, AsyncData(catalog), theme: theme);
      expect(tester.takeException(), isNull);
      expect(find.text('Coca-Cola 33cl'), findsOneWidget);
      expect(find.textContaining(price('2000')), findsOneWidget);
      expect(find.textContaining('24'), findsNothing);
      expect(find.textContaining('Reste\u00A03'), findsOneWidget);
      expect(find.textContaining('Rupture'), findsOneWidget);
      // Le prix d'achat n'apparaît jamais en caisse.
      expect(find.textContaining('1 234'), findsNothing);
    });
  }

  testWidgets('toucher la ligne ajoute, l’appui long ouvre la quantité', (
    tester,
  ) async {
    final calls = await pump(tester, AsyncData(catalog));
    await tester.tap(find.text('Coca-Cola 33cl'));
    await tester.tap(find.byTooltip('Ajouter Pain'));
    await tester.longPress(find.text('Savon'));
    expect(calls.adds, ['Coca-Cola 33cl', 'Pain']);
    expect(calls.edits, ['Savon']);
  });

  testWidgets('produit en rupture : visible mais non ajoutable', (
    tester,
  ) async {
    final calls = await pump(tester, AsyncData(catalog));
    expect(find.byTooltip('Ajouter Fanta'), findsNothing);
    await tester.tap(find.text('Fanta'));
    await tester.longPress(find.text('Fanta'));
    expect(calls.adds, isEmpty);
    expect(calls.edits, isEmpty);
  });

  testWidgets('catalogue vide : invite à créer un produit', (tester) async {
    final calls = await pump(tester, const AsyncData(<Product>[]));
    expect(find.text('Aucun produit pour l’instant'), findsOneWidget);
    await tester.tap(find.text('Créer un produit'));
    expect(calls.addProduct, 1);
    await tester.tap(find.text('Scanner un code-barres'));
    expect(calls.scans, 1);
  });

  testWidgets('catalogue vide, sans le droit de créer : aucun bouton', (
    tester,
  ) async {
    await pump(tester, const AsyncData(<Product>[]), canAddProduct: false);
    expect(find.text('Le catalogue de la boutique est vide.'), findsOneWidget);
    expect(find.text('Créer un produit'), findsNothing);
    expect(find.text('Scanner un code-barres'), findsNothing);
  });

  testWidgets('chargement : squelettes, pas de gros indicateur', (
    tester,
  ) async {
    await pump(tester, const AsyncLoading<List<Product>>());
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('erreur sans données : message et Réessayer', (tester) async {
    final calls = await pump(
      tester,
      AsyncError<List<Product>>(Exception('drift'), StackTrace.empty),
    );
    expect(find.text('Impossible de charger les produits'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    expect(calls.retries, 1);
  });

  testWidgets('erreur avec données déjà chargées : les produits restent', (
    tester,
  ) async {
    final controller = StreamController<List<Product>>();
    addTearDown(controller.close);
    final products = StreamProvider<List<Product>>((ref) => controller.stream);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => ProductBrowser(
                products: ref.watch(products),
                onAdd: (_) {},
                onDecrease: (_) {},
                onEditQuantity: (_) {},
                onRetry: () {},
                onAddProduct: () {},
              ),
            ),
          ),
        ),
      ),
    );
    controller.add(catalog);
    await tester.pump();
    controller.addError(Exception('drift'));
    await tester.pump();

    expect(find.text('Coca-Cola 33cl'), findsOneWidget);
    expect(find.text('Impossible de charger les produits'), findsNothing);
  });

  testWidgets('catégorie : seuls ses produits', (tester) async {
    await pump(tester, AsyncData(catalog), categoryId: 'boissons');
    expect(find.text('Coca-Cola 33cl'), findsOneWidget);
    expect(find.text('Fanta'), findsOneWidget);
    expect(find.text('Pain'), findsNothing);
  });

  testWidgets('au panier : stepper avec la quantité à la place du +', (
    tester,
  ) async {
    await pump(
      tester,
      AsyncData(catalog),
      cartQuantities: const {'Coca-Cola 33cl': 2},
    );
    expect(find.byType(QuantityStepper), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.byTooltip('Ajouter Coca-Cola 33cl'), findsNothing);
  });

  testWidgets('grande police : pas de débordement', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, AsyncData(catalog));
    expect(tester.takeException(), isNull);
    await pump(tester, AsyncData(catalog), size: const Size(1024, 768));
    expect(tester.takeException(), isNull);
  });

  group('grille', () {
    const grid = SaleCatalogLayout.grid;

    testWidgets('2 colonnes sur téléphone, plus sur tablette', (tester) async {
      await pump(tester, AsyncData(catalog), layout: grid);
      expect(columnCount(tester), 2);
      expect(find.byType(SaleProductTile), findsNWidgets(4));

      await pump(
        tester,
        AsyncData(catalog),
        layout: grid,
        size: const Size(800, 768),
      );
      expect(columnCount(tester), 4);
      expect(tester.takeException(), isNull);
    });

    testWidgets('prix en FCFA ; « Reste 3 », « Rupture », jamais le reste', (
      tester,
    ) async {
      await pump(tester, AsyncData(catalog), layout: grid);
      expect(find.text(price('2000')), findsOneWidget);
      expect(find.text('Reste 3'), findsOneWidget);
      expect(find.text('Rupture'), findsOneWidget);
      expect(find.text('Ajouter'), findsNWidgets(3));
      expect(find.textContaining('24'), findsNothing);
      // Le prix d'achat n'apparaît jamais en caisse.
      expect(find.textContaining('1 234'), findsNothing);
    });

    testWidgets('toucher ajoute ; appui long et chiffre ouvrent la quantité', (
      tester,
    ) async {
      final calls = await pump(
        tester,
        AsyncData(catalog),
        layout: grid,
        cartQuantities: const {'Pain': 3},
      );
      await tester.tap(find.text('Coca-Cola 33cl'));
      await tester.longPress(find.text('Savon'));
      await tester.tap(find.text('3'));
      await tester.tap(find.byTooltip('Diminuer'));
      await tester.tap(find.byTooltip('Augmenter'));
      expect(calls.adds, ['Coca-Cola 33cl', 'Pain']);
      expect(calls.edits, ['Savon', 'Pain']);
      expect(calls.decreases, ['Pain']);
    });

    testWidgets('lecteur d’écran : nom, prix et état du stock', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, AsyncData(catalog), layout: grid);
      expect(
        find.bySemanticsLabel(
          'Savon, ${formatFcfa(Decimal.parse('300'))}, reste 3',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Fanta, ${formatFcfa(Decimal.parse('1500'))}, en rupture',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('rupture : tuile inactive', (tester) async {
      final calls = await pump(tester, AsyncData(catalog), layout: grid);
      await tester.tap(find.text('Fanta'));
      await tester.longPress(find.text('Fanta'));
      expect(calls.adds, isEmpty);
      expect(calls.edits, isEmpty);
    });

    testWidgets('−, quantité et + : au moins 44 de haut', (tester) async {
      await pump(
        tester,
        AsyncData(catalog),
        layout: grid,
        cartQuantities: const {'Pain': 3},
      );
      for (final tooltip in ['Diminuer', 'Augmenter']) {
        final size = tester.getSize(find.byTooltip(tooltip));
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }
    });

    testWidgets('grande police : pas de débordement, thème sombre', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(
        tester,
        AsyncData(catalog),
        layout: grid,
        theme: AppTheme.dark(),
        cartQuantities: const {'Coca-Cola 33cl': 12},
      );
      expect(tester.takeException(), isNull);
    });
  });
}
