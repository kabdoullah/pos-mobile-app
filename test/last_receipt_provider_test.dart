import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/features/auth/presentation/providers/permissions_provider.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/providers/last_receipt_provider.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

class _MockSales extends Mock implements SalesRepository {}

void main() {
  Future<SaleReceipt?> read({String? scope, List<Sale>? sales}) {
    final repository = _MockSales();
    when(() => repository.getSales(limit: 1)).thenAnswer(
      (_) async =>
          sales ??
          [
            Sale(
              id: 's1',
              receiptNumber: 13,
              totalAmount: Decimal.fromInt(9000),
              vatAmount: Decimal.zero,
              discountAmount: Decimal.zero,
              paymentMethod: PaymentMethod.cash,
              createdAt: DateTime(2026, 12, 27, 11, 42),
              performedByMemberId: 'awa',
            ),
          ],
    );
    when(
      () => repository.watchSaleItems('s1'),
    ).thenAnswer((_) => Stream.value(const []));
    final container = ProviderContainer(
      overrides: [
        salesRepositoryProvider.overrideWithValue(repository),
        salesScopeProvider.overrideWithValue(scope),
      ],
    );
    addTearDown(container.dispose);
    container.listen(lastReceiptProvider, (_, _) {});
    return container.read(lastReceiptProvider.future);
  }

  test('dernière vente du téléphone', () async {
    expect((await read())?.sale.receiptNumber, 13);
    expect((await read(scope: 'awa'))?.sale.receiptNumber, 13);
  });

  test('vente d’un autre membre : pas montrée à qui ne voit que les '
      'siennes', () async {
    expect(await read(scope: 'moussa'), isNull);
  });

  test('aucune vente : rien', () async {
    expect(await read(sales: const []), isNull);
  });
}
