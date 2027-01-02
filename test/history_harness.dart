import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/providers/permissions_provider.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/members/providers/receipt_seller_provider.dart';
import 'package:mobile/features/returns/domain/entities/returnable_line.dart';
import 'package:mobile/features/returns/domain/entities/sale_return.dart';
import 'package:mobile/features/returns/domain/repositories/returns_repository.dart';
import 'package:mobile/features/returns/providers/returns_di_providers.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/entities/sale_item_brief.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

import 'home_harness.dart' show NoAuth;
import 'permission_fixtures.dart';
import 'subscription_fixtures.dart';

class _Sales extends Mock implements SalesRepository {}

class _Cash extends Mock implements CashRegisterRepository {}

class _Catalog extends Mock implements CatalogRepository {}

/// Aucune synchronisation : les retours sont en mémoire.
class _NoSync extends SyncOrchestrator {
  @override
  SyncStatus build() => const SyncStatusIdle();

  @override
  Future<void> syncNow({bool forceFullPull = false}) async {}
}

/// Heure des maquettes « Historique ».
final historyNow = DateTime(2026, 12, 27, 11, 58);

/// Vente n° [receipt] du jour des maquettes ; numéro 0 = pas synchronisée.
Sale historySale(
  int receipt,
  int hour,
  int minute,
  int total, {
  PaymentMethod method = PaymentMethod.cash,
  int daysAgo = 0,
  int? mobileMoney,
  int discount = 0,
  String? id,
}) => Sale(
  id: id ?? 's$receipt',
  receiptNumber: receipt,
  totalAmount: Decimal.fromInt(total),
  vatAmount: Decimal.zero,
  paymentMethod: method,
  createdAt: DateTime(2026, 12, 27 - daysAgo, hour, minute),
  discountAmount: Decimal.fromInt(discount),
  mobileMoneyAmount: mobileMoney == null ? null : Decimal.fromInt(mobileMoney),
);

CartItem _line(String name, int price, int quantity, int cost) => CartItem(
  productId: name,
  productName: name,
  unitPrice: Decimal.fromInt(price),
  quantity: quantity,
  purchaseUnitPrice: Decimal.fromInt(cost),
);

/// Articles de la vente n° 13 des maquettes.
final sale13Items = [
  _line('Riz parfumé 5 kg', 4500, 1, 3600),
  _line('Huile végétale 1 L', 1500, 1, 1150),
  _line('Lait en poudre 400 g', 2500, 1, 1920),
  _line('Eau minérale 1,5 L', 500, 1, 350),
];

List<SaleItemBrief> _brief(String text) => [
  for (final part in text.split(', '))
    SaleItemBrief(
      productName: part.split(' ×').first,
      quantity: part.contains(' ×') ? int.parse(part.split(' ×').last) : 1,
    ),
];

/// Ventes des maquettes, la plus récente d'abord.
final historySales = [
  historySale(13, 11, 42, 9000),
  historySale(12, 11, 41, 1700),
  historySale(11, 11, 33, 2300),
  historySale(10, 11, 20, 3700, method: PaymentMethod.wave),
  historySale(9, 10, 48, 4200, method: PaymentMethod.orangeMoney),
  historySale(8, 10, 31, 1800),
  historySale(7, 10, 12, 6000),
  historySale(6, 9, 58, 2900),
];

final _briefs = {
  's13': _brief('Riz, huile, lait, eau'),
  's0': _brief('Riz, huile, lait, eau'),
  's12': _brief('Jus de bissap ×3, sel'),
  's11': _brief('Farine ×2, thé vert'),
  's10': _brief('Tomate ×2, huile, eau ×2'),
  's9': _brief('Huile ×2, tomate ×2'),
  's8': _brief('Savon ×4, bougies'),
  's7': _brief('Lait ×2, eau ×2'),
  's6': _brief('Sucre ×2, thé vert'),
};

/// Retours en mémoire : l'écriture dans drift est couverte par
/// `returns_repository_test.dart`.
class FakeReturns implements ReturnsRepository {
  /// Crée le dépôt.
  FakeReturns({this.returnedOil = 0, this.gate});

  /// Bouteilles d'huile déjà rendues sur chaque vente.
  final int returnedOil;

  /// Retarde l'écriture tant qu'il n'est pas complété.
  final Completer<void>? gate;

  /// Retours enregistrés.
  final created = <SaleReturn>[];
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<ReturnableLine>> watchReturnableLines(Sale sale) => Stream.value([
    for (final item in sale13Items)
      ReturnableLine(
        saleItemId: '${sale.id}-${item.productId}',
        productId: item.productId,
        productName: item.productName,
        unitPrice: item.unitPrice,
        discountAmount: Decimal.zero,
        soldQuantity: item.quantity,
        returnedQuantity: item.productName.startsWith('Huile')
            ? returnedOil
            : 0,
        paidAmount: item.unitPrice * Decimal.fromInt(item.quantity),
      ),
  ]);

  @override
  Stream<List<SaleReturn>> watchReturnsForSale(String saleId) async* {
    List<SaleReturn> read() =>
        created.where((r) => r.saleId == saleId).toList();
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  @override
  Future<SaleReturn> createReturn({
    required String id,
    required String saleId,
    required ReturnReason reason,
    String? note,
    required RefundMethod refundMethod,
    required List<NewReturnLine> lines,
    String? cashSessionId,
  }) async {
    await gate?.future;
    final saved = SaleReturn(
      id: id,
      saleId: saleId,
      returnNumber: 2,
      reason: reason,
      note: note,
      refundMethod: refundMethod,
      refundAmount: lines.fold(Decimal.zero, (sum, l) => sum + l.refundAmount),
      createdAt: historyNow,
      syncStatus: ReturnSyncStatus.synced,
      lines: [
        for (final l in lines)
          SaleReturnLine(
            id: 'line-${l.saleItemId}',
            saleItemId: l.saleItemId,
            productId: l.productId,
            quantity: l.quantity,
            condition: l.condition,
            restocked: l.condition.restocks,
            refundAmount: l.refundAmount,
          ),
      ],
    );
    created.add(saved);
    _changes.add(null);
    return saved;
  }
}

/// Affiche [page] avec les ventes des maquettes. À appeler dans
/// `withClock(Clock.fixed(historyNow), …)`.
Future<FakeReturns> pumpHistory(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(390, 844),
  ThemeData? theme,
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1,
  List<Sale>? sales,
  Object? error,
  bool isOnline = true,
  bool isCashier = false,
  bool isFreePlan = false,
  bool isCashOpen = true,
  FakeReturns? returns,
  List<Override> extra = const [],
}) async {
  registerFallbackValue(DateTime(2026));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shown = sales ?? historySales;
  final repository = _Sales();
  Stream<List<Sale>> watched(Invocation _) =>
      error == null ? Stream.value(shown) : Stream.error(error);
  when(
    () => repository.watchSalesByDateRange(
      any(),
      any(),
      performedBy: any(named: 'performedBy'),
    ),
  ).thenAnswer(watched);
  when(
    () => repository.watchSaleItemsByDateRange(
      any(),
      any(),
      performedBy: any(named: 'performedBy'),
    ),
  ).thenAnswer((_) => Stream.value(_briefs));
  when(() => repository.watchSale(any())).thenAnswer(
    (call) => Stream.value(
      shown.where((s) => s.id == call.positionalArguments.single).firstOrNull,
    ),
  );
  when(
    () => repository.watchSaleItems(any()),
  ).thenAnswer((_) => Stream.value(sale13Items));
  final cash = _Cash();
  final session = CashSession(
    id: 'session-1',
    deviceId: 'device-1',
    status: CashSessionStatus.open,
    openingAmount: Decimal.zero,
    openedAt: DateTime.utc(2026),
    syncStatus: CashSyncStatus.synced,
    serverRecalculated: false,
  );
  var isOpen = isCashOpen;
  when(cash.getActiveSession).thenAnswer((_) async => isOpen ? session : null);
  registerFallbackValue(Decimal.zero);
  when(
    () => cash.openSession(
      openingAmount: any(named: 'openingAmount'),
      openingCount: any(named: 'openingCount'),
      note: any(named: 'note'),
    ),
  ).thenAnswer((_) async {
    isOpen = true;
    return session;
  });
  final catalog = _Catalog();
  when(() => catalog.getProduct(any())).thenAnswer(
    (call) async => Product(
      id: call.positionalArguments.single as String,
      name: call.positionalArguments.single as String,
      sellingPrice: Decimal.one,
      minStock: 0,
      updatedAt: DateTime(2026),
    ),
  );
  final fakeReturns = returns ?? FakeReturns();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...extra,
        if (!isFreePlan) allFeaturesOverride,
        if (isCashier) ...[
          onlyPermissionsOverride(const {
            AppPermission.salesCreate,
            AppPermission.salesViewOwn,
          }),
          salesScopeProvider.overrideWithValue('koffi'),
          receiptSellerNameProvider.overrideWith((ref, id) async => 'Koffi'),
        ] else
          allPermissionsOverride,
        authProvider.overrideWith(NoAuth.new),
        isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
        syncOrchestratorProvider.overrideWith(_NoSync.new),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
        salesRepositoryProvider.overrideWithValue(repository),
        returnsRepositoryProvider.overrideWithValue(fakeReturns),
        cashRegisterRepositoryProvider.overrideWithValue(cash),
        catalogRepositoryProvider.overrideWithValue(catalog),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: (theme ?? AppTheme.light()).copyWith(platform: platform),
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
  return fakeReturns;
}
