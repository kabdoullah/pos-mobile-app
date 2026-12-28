import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/domain/usecases/create_sale_usecase.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/providers/checkout_provider.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

import 'home_harness.dart' show NoAuth, openSession;
import 'permission_fixtures.dart';
import 'sales_confirmation_harness.dart'
    show FakePrinter, confirmationOverrides;

class MockCreateSale extends Mock implements CreateSaleUseCase {}

class MockCashRegister extends Mock implements CashRegisterRepository {}

class _Sales extends Mock implements SalesRepository {}

class _Catalog extends Mock implements CatalogRepository {}

Decimal d(int value) => Decimal.fromInt(value);

/// Panier des maquettes « Encaisser » : 9 000 FCFA, 4 articles.
const mockupCart = [
  ('Riz', 4500, 1),
  ('huile', 1500, 1),
  ('lait', 2500, 1),
  ('eau', 500, 1),
];

/// Ce que les tests observent et règlent.
typedef CheckoutBench = ({
  ProviderContainer container,
  MockCreateSale createSale,
  MockCashRegister cash,
});

void registerCheckoutFallbacks() {
  registerFallbackValue(PaymentMethod.cash);
  registerFallbackValue(Decimal.zero);
  registerFallbackValue(<CartItem>[]);
}

Sale checkoutSale(int total) => Sale(
  id: 'sale-1',
  receiptNumber: 0,
  totalAmount: d(total),
  vatAmount: Decimal.zero,
  discountAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 12, 28, 10),
);

/// Prépare l'enregistrement d'une vente ([answer]).
void whenCreateSale(MockCreateSale mock, Future<Sale> Function() answer) =>
    when(() => _call(mock)).thenAnswer((_) => answer());

/// Nombre de ventes enregistrées.
int createdSales(MockCreateSale mock) {
  final result = verify(() => _call(mock));
  return result.callCount;
}

Future<Sale> _call(MockCreateSale mock) => mock(
  items: any(named: 'items'),
  discount: any(named: 'discount'),
  totalAmount: any(named: 'totalAmount'),
  vatAmount: any(named: 'vatAmount'),
  paymentMethod: any(named: 'paymentMethod'),
  cashAmount: any(named: 'cashAmount'),
  mobileMoneyAmount: any(named: 'mobileMoneyAmount'),
  cashSessionId: any(named: 'cashSessionId'),
);

/// Met [cart] dans le panier.
void addMockupCart(
  ProviderContainer container, {
  List<(String, int, int)> cart = mockupCart,
  int? stock,
}) {
  for (final (name, price, quantity) in cart) {
    container
        .read(cartProvider.notifier)
        .addItem(
          Product(
            id: name,
            name: name,
            sellingPrice: d(price),
            currentStock: stock,
            updatedAt: DateTime(2026),
          ),
          quantity: quantity,
        );
  }
}

/// Monte [home] (une page ou l'étape seule), ou [router], avec [cart] dans le
/// panier.
Future<CheckoutBench> pumpCheckout(
  WidgetTester tester,
  Widget? home, {
  GoRouter? router,
  Size size = const Size(390, 844),
  EdgeInsets safeArea = EdgeInsets.zero,
  bool dark = false,
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1,
  bool registerOpen = true,
  int? stock,
  List<(String, int, int)> cart = mockupCart,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(
    left: safeArea.left,
    top: safeArea.top,
    right: safeArea.right,
    bottom: safeArea.bottom,
  );
  addTearDown(tester.view.reset);

  final sales = _Sales();
  when(() => sales.watchSale(any())).thenAnswer((_) => const Stream.empty());
  final createSale = MockCreateSale();
  final cash = MockCashRegister();
  when(
    cash.watchActiveSession,
  ).thenAnswer((_) => Stream.value(registerOpen ? openSession : null));
  when(
    cash.getActiveSession,
  ).thenAnswer((_) async => registerOpen ? openSession : null);

  final container = ProviderContainer(
    overrides: [
      allPermissionsOverride,
      authProvider.overrideWith(NoAuth.new),
      createSaleUseCaseProvider.overrideWithValue(createSale),
      cashRegisterRepositoryProvider.overrideWithValue(cash),
      catalogRepositoryProvider.overrideWithValue(_Catalog()),
      isOnlineProvider.overrideWith((ref) => Stream.value(false)),
      ...confirmationOverrides(
        sales: sales,
        printer: FakePrinter([], hasPrinter: false),
      ),
    ],
  );
  addTearDown(container.dispose);
  // Comme l'écran Vendre, qui reste monté derrière.
  container.listen(checkoutProvider, (_, _) {});
  addMockupCart(container, cart: cart, stock: stock);

  final theme = (dark ? AppTheme.dark() : AppTheme.light()).copyWith(
    platform: platform,
  );
  Widget scaled(BuildContext context, Widget? child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: router == null
          ? MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: scaled,
              home: home,
            )
          : MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: scaled,
              routerConfig: router,
            ),
    ),
  );
  await tester.pumpAndSettle();
  return (container: container, createSale: createSale, cash: cash);
}
