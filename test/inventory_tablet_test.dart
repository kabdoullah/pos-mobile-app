import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/presentation/widgets/product_form.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/inventory/domain/entities/stock_movement_page.dart';
import 'package:mobile/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:mobile/features/inventory/presentation/pages/stock_overview_page.dart';
import 'package:mobile/features/inventory/presentation/widgets/product_detail_view.dart';
import 'package:mobile/features/inventory/providers/inventory_di_providers.dart';

import 'permission_fixtures.dart';

class _MockCatalog extends Mock implements CatalogRepository {}

class _MockInventory extends Mock implements InventoryRepository {}

/// Stock sur tablette : la fiche et « Nouveau produit » à droite de la liste.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Product product(String id, String name, int stock) => Product(
    id: id,
    name: name,
    sellingPrice: Decimal.fromInt(500),
    currentStock: stock,
    minStock: 5,
    updatedAt: DateTime(2026),
  );

  const tablet = Size(1088, 820);

  Future<void> pump(WidgetTester tester, {Size size = tablet}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final catalog = _MockCatalog();
    when(catalog.watchCategories).thenAnswer((_) => Stream.value(const []));
    when(catalog.watchProducts).thenAnswer(
      (_) => Stream.value([
        product('a', 'Allumettes', 50),
        product('p', 'Papier', 0),
        product('s', 'Sucre', 4),
      ]),
    );
    final inventory = _MockInventory();
    when(
      () => inventory.getMovements(productId: any(named: 'productId')),
    ).thenAnswer(
      (_) async =>
          const StockMovementPage(items: [], nextCursor: null, hasMore: false),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allPermissionsOverride,
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          catalogRepositoryProvider.overrideWithValue(catalog),
          inventoryRepositoryProvider.overrideWithValue(inventory),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const StockOverviewPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String shown(WidgetTester tester) => tester
      .widget<ProductDetailView>(find.byType(ProductDetailView))
      .product
      .name;

  Future<void> startProduct(WidgetTester tester, String name) async {
    await tester.tap(find.text('Nouveau produit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Nom du produit'),
      name,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('la première alerte est montrée, puis le produit touché', (
    tester,
  ) async {
    await pump(tester);
    expect(shown(tester), 'Papier');
    await tester.tap(find.text('Allumettes'));
    await tester.pumpAndSettle();
    expect(shown(tester), 'Allumettes');
  });

  testWidgets('saisie commencée : fermer demande confirmation', (tester) async {
    await pump(tester);
    await startProduct(tester, 'Savon');

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Abandonner ce produit ?'), findsOneWidget);
    await tester.tap(find.text('Continuer la saisie'));
    await tester.pumpAndSettle();
    expect(find.text('Savon'), findsOneWidget);

    // Toucher un autre produit pose la même question.
    await tester.tap(find.text('Sucre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abandonner'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductForm), findsNothing);
    expect(shown(tester), 'Sucre');
  });

  testWidgets('rien de saisi : le formulaire se ferme sans question', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Nouveau produit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductForm), findsNothing);
    expect(shown(tester), 'Papier');
  });

  testWidgets('retour Android : ferme le formulaire, pas l’onglet', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Nouveau produit'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ProductForm), findsNothing);
    expect(find.byType(StockOverviewPage), findsOneWidget);
  });

  testWidgets('tablette tournée pendant la saisie : rien n’est perdu', (
    tester,
  ) async {
    await pump(tester);
    await startProduct(tester, 'Savon');

    // Fenêtre étroite (écran partagé), puis retour à la grande largeur.
    tester.view.physicalSize = const Size(400, 820);
    await tester.pumpAndSettle();
    expect(find.text('Savon'), findsOneWidget);
    tester.view.physicalSize = tablet;
    await tester.pumpAndSettle();
    expect(find.text('Savon'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clavier ouvert dans le panneau : la saisie reste, « Nouveau '
      'produit » s’efface', (tester) async {
    await pump(tester);
    await startProduct(tester, 'Savon');
    tester.view.viewInsets = const FakeViewPadding(bottom: 380);
    await tester.pumpAndSettle();

    expect(find.text('Savon'), findsOneWidget);
    // Reste le titre du panneau.
    expect(find.text('Nouveau produit'), findsOneWidget);
    expect(find.text('Enregistrer le produit').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
