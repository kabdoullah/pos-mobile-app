import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_register_providers.dart';
import 'package:mobile/features/catalog/domain/entities/category.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/entities/product_page.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/pages/new_sale_page.dart';
import 'package:mobile/features/sales/presentation/pages/sale_scanner_page.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/providers/checkout_provider.dart';
import 'package:mobile/features/sales/presentation/providers/sale_catalog_layout_provider.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_checkout_view.dart';

import 'golden_harness.dart';
import 'home_harness.dart' show NoAuth, openSession;
import 'onboarding_tour_harness.dart';
import 'permission_fixtures.dart';
import 'sales_checkout_harness.dart' show checkoutSale;
import 'sales_confirmation_harness.dart'
    show FakePrinter, confirmationOverrides;

class _Sales extends Mock implements SalesRepository {}

class _Catalog extends Mock implements CatalogRepository {}

class _Layout extends SaleCatalogLayoutPreference {
  _Layout(this.layout);

  final SaleCatalogLayout layout;

  @override
  Future<SaleCatalogLayout> build() async => layout;
}

Product _p(String name, int price, {int stock = 24, int min = 5, int? cat}) =>
    Product(
      id: name,
      name: name,
      sellingPrice: Decimal.fromInt(price),
      currentStock: stock,
      minStock: min,
      categoryId: cat == null ? null : '$cat',
      updatedAt: DateTime(2026),
    );

/// Produits des maquettes « Vendre ».
final _products = [
  _p('Riz parfumé 5 kg', 4500),
  _p('Huile végétale 1 L', 1500),
  _p('Lait en poudre 400 g', 2500),
  _p('Eau minérale 1,5 L', 500),
  _p('Savon de ménage', 300),
  _p('Sucre en morceaux', 1000, stock: 4),
  _p('Tomate concentrée', 600),
  _p('Papier hygiénique', 1200, stock: 0),
  _p('Bougies x6', 750, stock: 3),
  _p('Eau de Javel 1 L', 800),
  _p('Thé vert 25 sachets', 900),
  _p('Allumettes', 50),
];

final _longNames = [
  _p('Riz parfumé long grain qualité supérieure sac de 25 kg', 18500),
  _p('Huile végétale raffinée bidon 5 L', 7250),
  _p('Lait en poudre demi-écrémé instantané boîte 2,5 kg', 14900, stock: 2),
  _p('Eau', 500),
  ..._products.skip(4),
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  Future<ProviderContainer> sale(
    WidgetTester tester, {
    bool dark = false,
    // Hauteur utile d'un téléphone, barre d'onglets retirée.
    Size size = const Size(390, 764),
    bool open = true,
    int cart = 4,
    List<Product>? products,
    bool loading = false,
    SaleCatalogLayout layout = SaleCatalogLayout.grid,
    double textScale = 1,
    bool cashier = false,
    int pending = 0,
    TargetPlatform platform = TargetPlatform.android,
    Widget page = const NewSalePage(),
    List<Override> extra = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const permissions = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    messenger.setMockMethodCallHandler(
      permissions,
      (call) async => switch (call.method) {
        'requestPermissions' => {for (final p in call.arguments as List) p: 0},
        _ => 0,
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(permissions, null));

    final list = products ?? _products;
    final sales = _Sales();
    when(() => sales.watchSale(any())).thenAnswer((_) => const Stream.empty());
    final repo = _Catalog();
    when(repo.watchCategories).thenAnswer(
      (_) => Stream.value(const [
        Category(id: '1', name: 'Alimentaire'),
        Category(id: '2', name: 'Boissons'),
        Category(id: '3', name: 'Hygiène'),
        Category(id: '4', name: 'Maison'),
      ]),
    );
    when(
      () => repo.getProducts(
        query: any(named: 'query'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async =>
          const ProductPage(items: [], nextCursor: null, hasMore: false),
    );
    final theme = dark ? AppTheme.dark() : AppTheme.light();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...extra,
          cashier ? onlyPermissionsOverride(const {}) : allPermissionsOverride,
          authProvider.overrideWith(NoAuth.new),
          catalogRepositoryProvider.overrideWithValue(repo),
          ...confirmationOverrides(
            sales: sales,
            printer: FakePrinter([], hasPrinter: true),
            sync: const SyncStatusIdle(),
          ),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          pendingSyncCountProvider.overrideWith((ref) => Stream.value(pending)),
          activeCashSessionProvider.overrideWith(
            (ref) => Stream.value(open ? openSession : null),
          ),
          stockProductsProvider.overrideWith(
            (ref) => loading ? const Stream.empty() : Stream.value(list),
          ),
          saleCatalogLayoutPreferenceProvider.overrideWith(
            () => _Layout(layout),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.copyWith(platform: platform),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(page.runtimeType)),
    );
    for (final product in list.take(cart)) {
      container.read(cartProvider.notifier).addItem(product);
    }
    if (loading) {
      await tester.pump(const Duration(milliseconds: 100));
    } else {
      await tester.pumpAndSettle();
    }
    return container;
  }

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await pump(tester);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/sale_$name.png'),
        );
        // Laisse finir les messages temporisés.
        await tester.pump(const Duration(seconds: 5));
      }, skip: skipGoldens);

  const list = SaleCatalogLayout.list;

  // Visite de l'écran : l'étape voulue, panier vide.
  Future<void> tour(
    WidgetTester t,
    int step, {
    bool dark = false,
    Size size = const Size(390, 764),
    double textScale = 1,
    SaleCatalogLayout layout = SaleCatalogLayout.grid,
  }) async {
    await sale(
      t,
      cart: 0,
      dark: dark,
      size: size,
      textScale: textScale,
      layout: layout,
      extra: firstVisit(),
    );
    for (var i = 1; i < step; i++) {
      await waitForBubble(t);
      await t.tap(find.text('Suivant'));
    }
    await waitForBubble(t);
  }

  golden('tour_1', (t) => tour(t, 1));
  golden('tour_1_list', (t) => tour(t, 1, layout: list));
  golden('tour_2', (t) => tour(t, 2));
  golden('tour_3', (t) => tour(t, 3));
  golden('tour_3_dark', (t) => tour(t, 3, dark: true));
  golden(
    'tour_3_text_200',
    (t) => tour(t, 3, size: const Size(360, 760), textScale: 2),
  );
  golden('tour_1_landscape', (t) => tour(t, 1, size: const Size(764, 390)));
  golden('tour_3_landscape', (t) => tour(t, 3, size: const Size(764, 390)));
  golden('tour_3_tablet', (t) => tour(t, 3, size: const Size(1088, 820)));

  testWidgets('visite : trois étapes, la barre du panier en dernier', (
    tester,
  ) async {
    await sale(tester, cart: 0, extra: firstVisit());
    expect(await followTour(tester), [
      TourStop.product,
      TourStop.catalogLayout,
      TourStop.cartBar,
    ]);
  });

  testWidgets('visite sur tablette : le panneau du panier en dernier', (
    tester,
  ) async {
    await sale(
      tester,
      cart: 0,
      size: const Size(1088, 820),
      extra: firstVisit(),
    );
    expect(await followTour(tester), [
      TourStop.product,
      TourStop.catalogLayout,
      TourStop.cartPanel,
    ]);
  });

  for (final (name, open, products) in [
    ('caisse fermée', false, _products),
    ('aucun produit', true, const <Product>[]),
  ]) {
    testWidgets('pas de visite : $name', (tester) async {
      await sale(
        tester,
        cart: 0,
        open: open,
        products: products,
        extra: firstVisit(),
      );
      expect(await followTour(tester), isEmpty);
    });
  }

  golden('grid', sale);
  golden('grid_dark', (t) => sale(t, dark: true));
  golden(
    'grid_ios',
    (t) => sale(t, platform: TargetPlatform.iOS, size: const Size(390, 700)),
  );
  golden('list', (t) => sale(t, layout: list));
  golden('list_dark', (t) => sale(t, layout: list, dark: true));
  golden('empty_cart', (t) => sale(t, cart: 0, pending: 3));
  golden('closed', (t) => sale(t, open: false));
  golden('loading', (t) => sale(t, loading: true, cart: 0));
  golden('empty', (t) => sale(t, products: const [], cart: 0));
  golden('long_names', (t) => sale(t, products: _longNames, cart: 1));
  golden('small', (t) => sale(t, size: const Size(320, 568)));
  golden(
    'small_ios',
    (t) => sale(
      t,
      size: const Size(320, 480),
      platform: TargetPlatform.iOS,
      textScale: 1.3,
      pending: 3,
    ),
  );
  golden(
    'text_200',
    (t) => sale(t, size: const Size(360, 760), textScale: 2, cart: 1),
  );
  golden(
    'list_text_200',
    (t) => sale(
      t,
      size: const Size(360, 760),
      textScale: 2,
      layout: list,
      cart: 1,
    ),
  );
  golden('stock_limit', (t) async {
    final container = await sale(t);
    for (var i = 0; i < 4; i++) {
      container.read(cartProvider.notifier).addItem(_products[5]);
    }
    await t.pumpAndSettle();
    await t.tap(find.text('Sucre en morceaux'));
    await t.pumpAndSettle();
  });
  Future<void> search(WidgetTester t, {bool cashier = false}) async {
    await sale(t, cashier: cashier, cart: 0);
    await t.enterText(find.byType(TextField), 'savon noir');
    await t.pump(const Duration(milliseconds: 400));
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
  }

  golden('search_empty', search);
  golden('search_empty_cashier', (t) => search(t, cashier: true));
  golden('quantity', (t) async {
    await sale(t);
    await t.longPress(find.textContaining('Riz parfumé'));
    await t.pumpAndSettle();
  });
  golden('landscape', (t) => sale(t, size: const Size(764, 390)));
  golden('tablet', (t) => sale(t, size: const Size(1088, 820)));
  golden(
    'tablet_list',
    (t) => sale(t, size: const Size(1088, 820), layout: list),
  );
  golden('tablet_portrait', (t) => sale(t, size: const Size(728, 1180)));
  golden('tablet_wide', (t) => sale(t, size: const Size(1126, 1024)));
  // Étapes dans le panneau de la tablette.
  Future<ProviderContainer> checkout(WidgetTester t, Size size) async {
    final container = await sale(t, size: size);
    await t.tap(find.text('Encaisser'));
    await t.pumpAndSettle();
    container
        .read(checkoutProvider.notifier)
        .setCashReceived(Decimal.fromInt(10000));
    await t.pumpAndSettle();
    return container;
  }

  golden('tablet_checkout', (t) => checkout(t, const Size(1088, 820)));
  golden('tablet_portrait_checkout', (t) => checkout(t, const Size(728, 1180)));
  golden('tablet_confirmation', (t) async {
    final container = await checkout(t, const Size(1088, 820));
    final items = container.read(cartProvider).items;
    container.read(cartProvider.notifier).clear();
    t.widget<SaleCheckoutView>(find.byType(SaleCheckoutView)).onCompleted((
      sale: checkoutSale(9000),
      items: items,
      change: Decimal.fromInt(1000),
      mobileMoney: null,
    ));
    await t.pumpAndSettle();
  });
  golden(
    'camera_blocked',
    (t) => sale(t, page: const SaleScannerPage(), cart: 0),
  );
}
