import 'package:decimal/decimal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/catalog/domain/entities/category.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/entities/product_import_result.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/presentation/pages/categories_page.dart';
import 'package:mobile/features/catalog/presentation/pages/product_form_page.dart';
import 'package:mobile/features/catalog/presentation/pages/product_import_page.dart';
import 'package:mobile/features/catalog/presentation/providers/product_import_providers.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/inventory/domain/entities/stock_movement.dart';
import 'package:mobile/features/inventory/domain/entities/stock_movement_page.dart';
import 'package:mobile/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:mobile/features/inventory/presentation/pages/product_detail_page.dart';
import 'package:mobile/features/inventory/presentation/pages/stock_history_page.dart';
import 'package:mobile/features/inventory/presentation/pages/stock_overview_page.dart';
import 'package:mobile/features/inventory/providers/inventory_di_providers.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';

import 'golden_harness.dart';
import 'home_harness.dart' show NoAuth;
import 'onboarding_tour_harness.dart';
import 'permission_fixtures.dart';

class _Catalog extends Mock implements CatalogRepository {}

class _Inventory extends Mock implements InventoryRepository {}

Product _p(
  String id,
  String name,
  int price,
  int stock,
  String category, {
  int? purchase,
  String? barcode,
}) => Product(
  id: id,
  name: name,
  sellingPrice: Decimal.fromInt(price),
  purchasePrice: purchase == null ? null : Decimal.fromInt(purchase),
  currentStock: stock,
  minStock: 5,
  categoryId: category,
  barcode: barcode,
  updatedAt: DateTime(2026),
);

/// Produits des maquettes « Stock ».
final _products = [
  _p('ph', 'Papier hygiénique', 1200, 0, '3'),
  _p('bo', 'Bougies x6', 750, 3, '4'),
  _p(
    'su',
    'Sucre en morceaux',
    1000,
    4,
    '1',
    purchase: 780,
    barcode: '6181234567890',
  ),
  _p('ri', 'Riz parfumé 5 kg', 4500, 12, '1', purchase: 3600),
  _p('hu', 'Huile végétale 1 L', 1500, 24, '1'),
  _p('la', 'Lait en poudre 400 g', 2500, 15, '1'),
  _p('ea', 'Eau minérale 1,5 L', 500, 40, '2'),
  _p('sa', 'Savon de ménage', 300, 30, '3'),
  _p('to', 'Tomate concentrée', 600, 22, '1'),
];

final _longNames = [
  _p(
    'l1',
    'Riz parfumé long grain qualité supérieure sac de 25 kg',
    18500,
    1240,
    '1',
  ),
  _p('l2', 'Lait en poudre demi-écrémé instantané boîte 2,5 kg', 14900, 2, '1'),
  ..._products,
];

StockMovement _m(
  String id,
  int delta,
  int rest,
  StockMovementReason reason,
  DateTime at, {
  String? note,
}) => StockMovement(
  id: id,
  productId: 'su',
  quantityDelta: delta,
  resultingStock: rest,
  reason: reason,
  note: note,
  createdAt: at,
);

final class _File extends PlatformFile {
  @override
  String get name => 'produits-awa.xlsx';

  @override
  Uri get uri => Uri.file('/tmp/$name');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Toujours le même fichier choisi.
class _PickedFile extends FilePickerPlatform {
  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _File();
}

const _importResult = ProductImportResult(
  processed: 44,
  createdCount: 42,
  failedCount: 2,
  items: [
    ProductImportItemResult(
      index: 17,
      status: ProductImportItemStatus.failed,
      error: 'Prix manquant',
    ),
    ProductImportItemResult(
      index: 30,
      status: ProductImportItemStatus.failed,
      error: 'Un produit avec ce code-barres existe déjà',
    ),
  ],
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    bool dark = false,
    // Hauteur utile d'un onglet, barre retirée ; une page prend tout l'écran.
    Size? size,
    List<Product>? products,
    double textScale = 1,
    TargetPlatform platform = TargetPlatform.android,
    bool cashier = false,
    bool isOnline = true,
    bool hasMovements = true,
    List<Override> extra = const [],
  }) async {
    final isTab = page is StockOverviewPage;
    tester.view.physicalSize = size ?? Size(390, isTab ? 764 : 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/image_picker'),
      (call) async => null,
    );

    final catalog = _Catalog();
    when(
      catalog.watchProducts,
    ).thenAnswer((_) => Stream.value(products ?? _products));
    when(catalog.watchCategories).thenAnswer(
      (_) => Stream.value(const [
        Category(id: '1', name: 'Alimentaire'),
        Category(id: '2', name: 'Boissons'),
        Category(id: '3', name: 'Hygiène'),
        Category(id: '4', name: 'Maison'),
      ]),
    );
    when(() => catalog.getProduct(any())).thenAnswer(
      (call) async =>
          _products.firstWhere((p) => p.id == call.positionalArguments.single),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final inventory = _Inventory();
    when(
      () => inventory.getMovements(
        productId: any(named: 'productId'),
        cursor: any(named: 'cursor'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => StockMovementPage(
        items: [
          if (hasMovements) ...[
            _m(
              '1',
              -2,
              4,
              StockMovementReason.sale,
              today.add(const Duration(hours: 11, minutes: 33)),
            ),
            _m(
              '2',
              1,
              6,
              StockMovementReason.customerReturn,
              today.add(const Duration(hours: 9, minutes: 12)),
            ),
            _m(
              '3',
              6,
              5,
              StockMovementReason.manualAdjustment,
              DateTime(2025, 12, 24, 9, 10),
              note: 'Réception fournisseur',
            ),
            _m(
              '4',
              -1,
              -1,
              StockMovementReason.manualAdjustment,
              DateTime(2025, 12, 24, 8, 2),
              note: 'Casse',
            ),
          ],
        ],
        nextCursor: null,
        hasMore: false,
      ),
    );
    final theme = dark ? AppTheme.dark() : AppTheme.light();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...extra,
          cashier
              ? onlyPermissionsOverride(const {AppPermission.catalogView})
              : allPermissionsOverride,
          authProvider.overrideWith(NoAuth.new),
          isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
          catalogRepositoryProvider.overrideWithValue(catalog),
          inventoryRepositoryProvider.overrideWithValue(inventory),
          importProductsFromFileProvider.overrideWith(
            (ref, file) async => _importResult,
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
    await tester.pumpAndSettle();
  }

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await pump(tester);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/stock_$name.png'),
        );
      }, skip: skipGoldens);

  Future<void> unfocus(WidgetTester t) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
  }

  const ios = TargetPlatform.iOS;
  const stock = StockOverviewPage();
  const detail = ProductDetailPage(productId: 'su', backLabel: 'Stock');
  const history = StockHistoryPage(productId: 'su');
  const create = ProductFormPage();
  const edit = ProductFormPage(productId: 'su');
  const small = Size(320, 568);
  const large = Size(360, 760);

  // Onglet.
  // Visite de l'écran.
  Future<void> tour(WidgetTester t, {bool dark = false, Size? size}) async {
    await pump(t, stock, dark: dark, size: size, extra: firstVisit());
    await waitForBubble(t);
  }

  golden('tour', tour);
  golden('tour_dark', (t) => tour(t, dark: true));
  golden('tour_small', (t) => tour(t, size: small));
  golden('tour_tablet', (t) => tour(t, size: const Size(1088, 820)));
  golden('tour_landscape', (t) => tour(t, size: const Size(764, 390)));

  for (final size in const [Size(390, 764), Size(1088, 820)]) {
    testWidgets('visite : « Ajuster », à ${size.width.toInt()} de large', (
      tester,
    ) async {
      await pump(tester, stock, size: size, extra: firstVisit());
      expect(await followTour(tester), [TourStop.adjustStock]);
    });
  }

  testWidgets('visite : premier produit dont le stock est suivi', (
    tester,
  ) async {
    await pump(
      tester,
      stock,
      products: [
        Product(
          id: 'ta',
          name: 'Appel téléphonique',
          sellingPrice: Decimal.fromInt(100),
          updatedAt: DateTime(2026),
        ),
        _products[4],
      ],
      extra: firstVisit(),
    );
    expect(await followTour(tester), [TourStop.adjustStock]);
  });

  testWidgets('sans droit d’ajuster : pas de visite', (tester) async {
    await pump(tester, stock, cashier: true, extra: firstVisit());
    expect(await followTour(tester), isEmpty);
  });

  golden('list', (t) => pump(t, stock));
  golden('list_dark', (t) => pump(t, stock, dark: true));
  golden(
    'list_ios',
    (t) => pump(t, stock, platform: ios, size: const Size(390, 700)),
  );
  golden('list_small', (t) => pump(t, stock, size: small));
  golden('list_long_names', (t) => pump(t, stock, products: _longNames));
  golden('list_text_200', (t) => pump(t, stock, size: large, textScale: 2));
  golden('list_cashier', (t) => pump(t, stock, cashier: true));
  golden('empty', (t) => pump(t, stock, products: const []));
  golden('no_alert', (t) async {
    await pump(t, stock, products: _products.skip(3).toList());
    await t.tap(find.textContaining('Ruptures'));
    await t.pumpAndSettle();
  });
  golden('category_filter', (t) async {
    await pump(t, stock);
    await t.ensureVisible(find.text('Catégorie'));
    await t.pumpAndSettle();
    await t.tap(find.text('Catégorie'));
    await t.pumpAndSettle();
  });
  Future<void> selectSugar(WidgetTester t, Size size) async {
    await pump(t, stock, size: size);
    await t.tap(find.text('Sucre en morceaux'));
    await t.pumpAndSettle();
  }

  golden('tablet', (t) => selectSugar(t, const Size(1088, 820)));
  golden('tablet_portrait', (t) => selectSugar(t, const Size(728, 1180)));
  golden('landscape', (t) => selectSugar(t, const Size(764, 390)));

  // Fiche et mouvements.
  golden('detail', (t) => pump(t, detail));
  golden('detail_dark', (t) => pump(t, detail, dark: true));
  golden('detail_ios', (t) => pump(t, detail, platform: ios));
  golden('detail_cashier', (t) => pump(t, detail, cashier: true));
  golden('detail_offline', (t) => pump(t, detail, isOnline: false));
  golden('detail_text_200', (t) => pump(t, detail, size: large, textScale: 2));
  golden('history', (t) => pump(t, history));
  golden('history_ios', (t) => pump(t, history, platform: ios));
  golden('history_empty', (t) => pump(t, history, hasMovements: false));

  // Ajuster.
  Future<void> adjust(
    WidgetTester t, {
    bool dark = false,
    Size? size,
    double textScale = 1,
  }) async {
    await pump(t, detail, dark: dark, size: size, textScale: textScale);
    await t.tap(find.text('Ajuster le stock'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '6');
    await unfocus(t);
  }

  golden('adjust', adjust);
  golden('adjust_dark', (t) => adjust(t, dark: true));
  golden('adjust_small', (t) => adjust(t, size: small));
  golden('adjust_text_200', (t) => adjust(t, size: large, textScale: 2));

  // Nouveau produit et modification.
  Future<void> fill(WidgetTester t) async {
    for (final (label, text) in [
      ('Nom du produit', 'Riz parfumé 5 kg'),
      ('Prix de vente', '4500'),
      ('Stock initial', '12'),
      ('Seuil d’alerte', '5'),
      ('Prix d’achat', '3600'),
    ]) {
      final field = find.widgetWithText(AppTextField, label);
      await t.ensureVisible(field);
      await t.enterText(field, text);
    }
    await unfocus(t);
    await t.ensureVisible(find.text('Nom du produit'));
    await t.pumpAndSettle();
  }

  golden('form', (t) async {
    await pump(t, create);
    await fill(t);
  });
  golden('form_photo', (t) async {
    await pump(t, create);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/image_picker'),
      (call) async => 'test/goldens/icons.png',
    );
    await t.tap(find.text('Ajouter une photo'));
    await t.pumpAndSettle();
    await t.tap(find.text('Choisir dans la galerie'));
    await t.pumpAndSettle();
    // Le vrai fichier se lit et se décode hors du temps simulé des tests.
    final placeholder = find.byType(PackageIcon);
    for (var i = 0; i < 100 && placeholder.evaluate().isNotEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump();
    }
    expect(placeholder, findsNothing);
  });
  golden('form_empty', (t) => pump(t, create));
  golden('form_errors', (t) async {
    await pump(t, create);
    await t.enterText(find.widgetWithText(AppTextField, 'Prix de vente'), 'x');
    await t.tap(find.text('Enregistrer le produit'));
    await unfocus(t);
  });
  golden('form_small', (t) async {
    await pump(t, create, size: small);
    await fill(t);
  });
  golden('form_text_200', (t) => pump(t, create, size: large, textScale: 2));
  golden('form_tablet', (t) async {
    await pump(t, stock, size: const Size(1088, 820));
    await t.tap(find.text('Nouveau produit'));
    await t.pumpAndSettle();
    await fill(t);
  });
  golden('edit', (t) => pump(t, edit));
  golden('edit_dark', (t) => pump(t, edit, dark: true));
  golden('edit_ios', (t) => pump(t, edit, platform: ios));

  // Catégories et import.
  golden('categories', (t) => pump(t, const CategoriesPage()));
  golden(
    'categories_tablet',
    (t) => pump(t, const CategoriesPage(), size: const Size(1088, 820)),
  );
  golden('category_edit', (t) async {
    await pump(t, const CategoriesPage());
    await t.tap(find.text('Maison'));
    await unfocus(t);
  });
  golden('import', (t) => pump(t, const ProductImportPage()));
  Future<void> pickFile(WidgetTester t) async {
    FilePickerPlatform.instance = _PickedFile();
    await pump(t, const ProductImportPage());
    await t.tap(find.text('Choisir un fichier'));
    await t.pumpAndSettle();
  }

  golden('import_file', pickFile);
  golden('import_report', (t) async {
    await pickFile(t);
    await t.tap(find.text('Importer les produits'));
    await t.pumpAndSettle();
  });
  golden(
    'import_text_200',
    (t) => pump(t, const ProductImportPage(), size: large, textScale: 2),
  );
}
