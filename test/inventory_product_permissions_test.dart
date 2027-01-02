import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/inventory/domain/entities/stock_movement.dart';
import 'package:mobile/features/inventory/domain/entities/stock_movement_page.dart';
import 'package:mobile/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:mobile/features/inventory/presentation/pages/product_detail_page.dart';
import 'package:mobile/features/inventory/presentation/pages/stock_history_page.dart';
import 'package:mobile/features/inventory/presentation/pages/stock_overview_page.dart';
import 'package:mobile/features/inventory/providers/inventory_di_providers.dart';

import 'permission_fixtures.dart';

class _MockCatalog extends Mock implements CatalogRepository {}

class _MockInventory extends Mock implements InventoryRepository {}

/// Ce que chacun voit d'un produit : le prix d'achat et la marge restent au
/// commerçant (B-01, ADR-0009).
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  final cashier = onlyPermissionsOverride(const {
    AppPermission.catalogView,
    AppPermission.salesCreate,
  });
  // Employé qui range la marchandise : ajuste, sans gérer le catalogue.
  final stockKeeper = onlyPermissionsOverride(const {
    AppPermission.catalogView,
    AppPermission.stockAdjust,
  });

  late _MockInventory inventory;

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    Override? permissions,
    bool isOnline = true,
  }) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final catalog = _MockCatalog();
    when(catalog.watchCategories).thenAnswer((_) => Stream.value(const []));
    when(catalog.watchProducts).thenAnswer(
      (_) => Stream.value([
        Product(
          id: 'p1',
          name: 'Sucre en morceaux',
          sellingPrice: Decimal.fromInt(1000),
          purchasePrice: Decimal.fromInt(780),
          currentStock: 4,
          minStock: 5,
          updatedAt: DateTime(2026),
        ),
      ]),
    );
    inventory = _MockInventory();
    when(
      () => inventory.getMovements(productId: any(named: 'productId')),
    ).thenAnswer(
      (_) async => StockMovementPage(
        items: [
          StockMovement(
            id: 'm1',
            productId: 'p1',
            quantityDelta: 6,
            resultingStock: 6,
            reason: StockMovementReason.manualAdjustment,
            note: 'Réception fournisseur',
            createdAt: DateTime(2025, 12, 24, 9, 10),
          ),
        ],
        nextCursor: null,
        hasMore: false,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          permissions ?? allPermissionsOverride,
          isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
          catalogRepositoryProvider.overrideWithValue(catalog),
          inventoryRepositoryProvider.overrideWithValue(inventory),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  const detail = ProductDetailPage(productId: 'p1');
  const history = StockHistoryPage(productId: 'p1');

  testWidgets('propriétaire : prix d’achat, marge, photo et actions', (
    tester,
  ) async {
    await pump(tester, detail);
    expect(find.text('Prix d’achat'), findsOneWidget);
    expect(find.text(formatFcfa(Decimal.fromInt(780))), findsOneWidget);
    expect(find.text('+ ${formatFcfa(Decimal.fromInt(220))}'), findsOneWidget);
    expect(find.text('Ajouter une photo'), findsOneWidget);
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Ajuster le stock'), findsOneWidget);
  });

  testWidgets('caissier : ni prix d’achat, ni marge, ni photo à changer', (
    tester,
  ) async {
    await pump(tester, detail, permissions: cashier);
    expect(find.text('Prix de vente'), findsOneWidget);
    expect(find.textContaining('achat'), findsNothing);
    expect(find.textContaining('780'), findsNothing);
    expect(find.textContaining('Marge'), findsNothing);
    expect(find.textContaining('220'), findsNothing);
    expect(find.textContaining('photo'), findsNothing);
    expect(find.text('Modifier'), findsNothing);
    expect(find.text('Ajuster le stock'), findsNothing);
  });

  testWidgets(
    'caissier : pas de mouvements, que le serveur lui refuse (R-30)',
    (tester) async {
      await pump(tester, detail, permissions: cashier);
      expect(find.text('Derniers mouvements'), findsNothing);
      expect(find.text('Voir tout'), findsNothing);
      verifyNever(
        () => inventory.getMovements(productId: any(named: 'productId')),
      );

      await tester.pumpWidget(const SizedBox());
      await pump(tester, detail, permissions: cashier, isOnline: false);
      expect(find.textContaining('demande Internet'), findsNothing);
    },
  );

  testWidgets('employé du stock : mouvements visibles', (tester) async {
    await pump(tester, detail, permissions: stockKeeper);
    expect(find.text('Derniers mouvements'), findsOneWidget);
    expect(find.text('Voir tout'), findsOneWidget);
  });

  testWidgets('employé du stock : « Ajuster », sans prix d’achat ni marge', (
    tester,
  ) async {
    await pump(tester, detail, permissions: stockKeeper);
    expect(find.text('Ajuster le stock'), findsOneWidget);
    expect(find.text('Modifier'), findsNothing);
    expect(find.textContaining('achat'), findsNothing);
    expect(find.textContaining('Marge'), findsNothing);
  });

  testWidgets('historique : « Ajuster » seulement avec le droit', (
    tester,
  ) async {
    await pump(tester, history, permissions: cashier);
    expect(find.text('Réception fournisseur'), findsOneWidget);
    expect(find.text('24 décembre 2025'), findsOneWidget);
    expect(find.text('Ajuster'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, history, permissions: stockKeeper);
    expect(find.text('Ajuster'), findsOneWidget);
  });

  testWidgets('hors ligne : dit pourquoi, et la touche est inactive', (
    tester,
  ) async {
    await pump(tester, detail, isOnline: false);
    expect(find.text('L’ajustement demande Internet'), findsOneWidget);
    expect(find.text('Derniers mouvements'), findsNothing);
    final button = tester.widget<PrimaryButton>(
      find.widgetWithText(PrimaryButton, 'Ajuster le stock'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('Stock : « Catégories » se voit sans ouvrir de menu', (
    tester,
  ) async {
    await pump(tester, const StockOverviewPage());
    expect(find.text('Catégories'), findsOneWidget);
    expect(find.text('Ajuster'), findsOneWidget);
    // Le prix est dans la fiche, pas dans la liste.
    expect(find.text(formatFcfa(Decimal.fromInt(1000))), findsNothing);
  });

  testWidgets('Stock, employé du stock : « Ajuster » sans « Catégories »', (
    tester,
  ) async {
    await pump(tester, const StockOverviewPage(), permissions: stockKeeper);
    expect(find.text('Ajuster'), findsOneWidget);
    expect(find.text('Catégories'), findsNothing);
    expect(find.text('Nouveau produit'), findsNothing);
  });
}
