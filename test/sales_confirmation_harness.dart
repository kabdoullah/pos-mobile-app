import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/printing/domain/repositories/printer_repository.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

import 'permission_fixtures.dart';

class _MockSales extends Mock implements SalesRepository {}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique Chez Awa', isSubjectToVat: false);
}

class _Sync extends SyncOrchestrator {
  _Sync(this.initial);

  final SyncStatus initial;

  @override
  SyncStatus build() => initial;
}

/// Imprimante simulée : échoue avec [failures] dans l'ordre, puis réussit.
class FakePrinter extends Printer {
  FakePrinter(this.failures, {required this.hasPrinter});

  final List<Object> failures;
  final bool hasPrinter;
  final List<Sale> printed = [];

  /// Impression en attente : la laisser en cours jusqu'à sa fin.
  Completer<void>? pending;

  @override
  PrinterState build() => hasPrinter
      ? const PrinterDisconnected(savedMac: '00:11:22:33:44:55')
      : const PrinterDisconnected();

  @override
  Future<void> print({required Sale sale, List<CartItem>? items}) async {
    printed.add(sale);
    await pending?.future;
    if (failures.isNotEmpty) throw failures.removeAt(0);
  }
}

PrintException printFailure(PrintFailureReason reason) =>
    PrintException(reason: reason, details: 'détail technique');

Decimal d(String value) => Decimal.parse(value);

CartItem item(String name, String price, {int quantity = 1}) => CartItem(
  productId: name,
  productName: name,
  unitPrice: d(price),
  quantity: quantity,
);

/// Articles des maquettes « Vente enregistrée ».
final mockupItems = [
  item('Riz parfumé 5 kg', '4500'),
  item('Huile végétale 1 L', '1500'),
  item('Lait en poudre 400 g', '2500'),
  item('Eau minérale 1,5 L', '500'),
];

final saleDate = DateTime(2026, 12, 27, 11, 42);

Sale sale({
  int receiptNumber = 13,
  String total = '9000',
  String discount = '0',
  PaymentMethod method = PaymentMethod.cash,
}) => Sale(
  id: 'v1',
  receiptNumber: receiptNumber,
  totalAmount: d(total),
  vatAmount: Decimal.zero,
  paymentMethod: method,
  createdAt: saleDate,
  discountAmount: d(discount),
);

/// Ce que les tests peuvent observer ou piloter.
class Confirmation {
  Confirmation(this.printer, this.updates);

  final FakePrinter printer;

  /// Version de la vente en base : le numéro y arrive après la synchro.
  final StreamController<Sale?> updates;
  int newSales = 0;
}

/// Ce que l'étape « Vente enregistrée » lit autour de la vente : boutique,
/// base, imprimante et synchronisation.
List<Override> confirmationOverrides({
  required SalesRepository sales,
  required FakePrinter printer,
  SyncStatus sync = const SyncStatusSyncing(),
  String? rejectedSale,
}) => [
  storeConfigProvider.overrideWith(_Store.new),
  salesRepositoryProvider.overrideWithValue(sales),
  printerProvider.overrideWith(() => printer),
  syncOrchestratorProvider.overrideWith(() => _Sync(sync)),
  rejectedOperationsProvider.overrideWith(
    (ref) => Stream.value([
      if (rejectedSale != null)
        RejectedOperation(
          entityType: 'sale',
          entityId: rejectedSale,
          code: 'member_disabled',
          createdAt: saleDate,
        ),
    ]),
  ),
];

/// Affiche l'étape « Vente enregistrée », seule dans son écran.
Future<Confirmation> pumpConfirmation(
  WidgetTester tester, {
  Sale? completed,
  List<CartItem>? items,
  String change = '1000',
  String? mobileMoney,
  SaleStepLayout layout = SaleStepLayout.page,
  Size size = const Size(390, 844),
  EdgeInsets padding = EdgeInsets.zero,
  bool dark = false,
  double textScale = 1,
  bool online = true,
  SyncStatus sync = const SyncStatusSyncing(),
  bool rejected = false,
  bool isOwner = true,
  bool hasPrinter = true,
  List<Object> printFailures = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(
    left: padding.left,
    top: padding.top,
    right: padding.right,
    bottom: padding.bottom,
  );
  addTearDown(tester.view.reset);

  final updates = StreamController<Sale?>.broadcast();
  addTearDown(updates.close);
  final repo = _MockSales();
  when(() => repo.watchSale(any())).thenAnswer((_) => updates.stream);
  final printer = FakePrinter([...printFailures], hasPrinter: hasPrinter);
  final result = Confirmation(printer, updates);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SaleConfirmationView(
            completed: (
              sale: completed ?? sale(),
              items: items ?? mockupItems,
              change: d(change),
              mobileMoney: mobileMoney == null ? null : d(mobileMoney),
            ),
            layout: layout,
            onNewSale: () => result.newSales++,
          ),
        ),
      ),
      GoRoute(
        path: Routes.bluetoothSetup,
        builder: (_, _) => const Scaffold(body: Text('réglage imprimante')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        if (isOwner)
          allPermissionsOverride
        else
          onlyPermissionsOverride({AppPermission.salesCreate}),
        ...confirmationOverrides(
          sales: repo,
          printer: printer,
          sync: sync,
          rejectedSale: rejected ? 'v1' : null,
        ),
        isOnlineProvider.overrideWith((ref) => Stream.value(online)),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return result;
}
