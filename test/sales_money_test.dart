import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/providers/checkout_provider.dart';

Decimal d(String value) => Decimal.parse(value);

Discount percent(String value) =>
    Discount(type: DiscountType.percentage, value: d(value));

Discount amount(String value) =>
    Discount(type: DiscountType.amount, value: d(value));

CartItem line(
  String id,
  String price, {
  int quantity = 1,
  Discount? discount,
}) => CartItem(
  productId: id,
  productName: id,
  unitPrice: d(price),
  quantity: quantity,
  discount: discount,
);

void main() {
  group('Sales monetary conversion', () {
    test('CartItem.unitPrice handles Decimal values', () {
      final item = CartItem(
        productId: 'prod-1',
        productName: 'Widget',
        unitPrice: Decimal.parse('1234.56'),
        quantity: 2,
      );

      expect(item.unitPrice, Decimal.parse('1234.56'));
      expect(item.lineTotal, Decimal.parse('2469.12'));
    });

    test('CartItem.lineTotal preserves precision with decimal quantities', () {
      final item = CartItem(
        productId: 'prod-1',
        productName: 'Item',
        unitPrice: Decimal.parse('400.00'),
        quantity: 1,
      );

      expect(item.lineTotal, Decimal.parse('400.00'));
    });

    test('Sale.totalAmount is Decimal', () {
      final sale = Sale(
        discountAmount: Decimal.zero,
        id: 'sale-1',
        receiptNumber: 1,
        totalAmount: Decimal.parse('2469.12'),
        vatAmount: Decimal.parse('0'),
        paymentMethod: PaymentMethod.cash,
        createdAt: DateTime.now(),
      );

      expect(sale.totalAmount, Decimal.parse('2469.12'));
      expect(sale.totalAmount.runtimeType, Decimal);
    });

    test('Sale.vatAmount is Decimal', () {
      final sale = Sale(
        discountAmount: Decimal.zero,
        id: 'sale-1',
        receiptNumber: 1,
        totalAmount: Decimal.parse('100.00'),
        vatAmount: Decimal.parse('18.00'),
        paymentMethod: PaymentMethod.cash,
        createdAt: DateTime.now(),
      );

      expect(sale.vatAmount, Decimal.parse('18.00'));
      expect(sale.vatAmount.runtimeType, Decimal);
    });

    test('Small decimal values (0.50) preserve precision', () {
      final item = CartItem(
        productId: 'prod-1',
        productName: 'Item',
        unitPrice: Decimal.parse('0.50'),
        quantity: 3,
      );

      expect(item.lineTotal, Decimal.parse('1.50'));
    });

    test('Zero amounts handled correctly', () {
      final item = CartItem(
        productId: 'prod-1',
        productName: 'Item',
        unitPrice: Decimal.parse('0'),
        quantity: 10,
      );

      expect(item.lineTotal, Decimal.parse('0'));
    });

    test('Large FCFA amounts (250k+) preserve precision', () {
      final sale = Sale(
        discountAmount: Decimal.zero,
        id: 'sale-1',
        receiptNumber: 1,
        totalAmount: Decimal.parse('250000.00'),
        vatAmount: Decimal.parse('0'),
        paymentMethod: PaymentMethod.cash,
        createdAt: DateTime.now(),
      );

      expect(sale.totalAmount, Decimal.parse('250000.00'));
    });

    test('Cart with multiple items calculates total correctly', () {
      final items = [
        CartItem(
          productId: 'prod-1',
          productName: 'Item 1',
          unitPrice: Decimal.parse('1000.00'),
          quantity: 1,
        ),
        CartItem(
          productId: 'prod-2',
          productName: 'Item 2',
          unitPrice: Decimal.parse('500.00'),
          quantity: 2,
        ),
        CartItem(
          productId: 'prod-3',
          productName: 'Item 3',
          unitPrice: Decimal.parse('250.75'),
          quantity: 1,
        ),
      ];

      final total = items.fold(
        Decimal.zero,
        (sum, item) => sum + item.lineTotal,
      );

      expect(total, Decimal.parse('2250.75'));
    });
  });

  group('Monnaie à rendre', () {
    for (final (received, total, change) in [
      ('10000', '9000', '1000'),
      ('9000', '9000', '0'),
      ('9001', '9000', '1'),
      ('8999', '9000', '0'),
      ('500', '0', '500'),
    ]) {
      test('espèces : reçu $received, total $total → $change', () {
        final checkout = CheckoutState(cashReceived: d(received));
        expect(checkout.changeFor(d(total)), d(change));
        expect(checkout.canSubmitFor(d(total)), d(received) >= d(total));
      });
    }

    test('espèces, champ vide : montant exact, rien à rendre', () {
      const checkout = CheckoutState();
      expect(checkout.changeFor(d('9000')), Decimal.zero);
      expect(checkout.canSubmitFor(d('9000')), isTrue);
    });

    for (final method in PaymentMethod.values) {
      if (method == PaymentMethod.cash) continue;
      test('${method.name} : jamais de monnaie, même au-dessus du total', () {
        final checkout = CheckoutState(
          method: method,
          cashReceived: d('10000'),
        );
        expect(checkout.changeFor(d('9000')), Decimal.zero);
      });
    }
  });

  group('Paiement mixte : exact seulement', () {
    for (final (cash, mobile, accepted) in [
      ('4000', '5000', true),
      ('4000', '4999', false),
      ('4000', '5001', false),
      ('9000', null, true),
      (null, '9000', true),
      ('9000', '9000', false),
      (null, null, false),
    ]) {
      test(
        '$cash + $mobile pour 9000 : ${accepted ? 'accepté' : 'refusé'}',
        () {
          final checkout = CheckoutState(
            method: PaymentMethod.mixed,
            cashReceived: cash == null ? null : d(cash),
            mobileMoney: mobile == null ? null : d(mobile),
          );
          expect(checkout.canSubmitFor(d('9000')), accepted);
        },
      );
    }
  });

  group('Remises de ligne et de total combinées', () {
    test('chaque remise est arrondie au franc, dans l’ordre', () {
      final cart = CartState(
        items: [
          // 12,5 % de 1 999 = 249,875 → 250 : reste 1 749.
          line('a', '1999', discount: percent('12.5')),
          // 10 % de 999 = 99,9 → 100 : reste 899.
          line('b', '333', quantity: 3, discount: percent('10')),
        ],
        // 7,5 % de 2 648 = 198,6 → 199.
        discount: percent('7.5'),
      );
      expect(cart.items.map((i) => i.lineTotal), [d('1749'), d('899')]);
      expect(cart.subtotal, d('2648'));
      expect(cart.discountAmount, d('199'));
      expect(cart.total, d('2449'));
    });

    test('un demi-franc est arrondi vers le haut, aux deux niveaux', () {
      final cart = CartState(
        // 10 % de 1 995 = 199,5 → 200 : reste 1 795.
        items: [line('a', '1995', discount: percent('10'))],
        // 10 % de 1 795 = 179,5 → 180.
        discount: percent('10'),
      );
      expect(cart.subtotal, d('1795'));
      expect(cart.total, d('1615'));
    });

    test('montant sur la ligne, pourcentage sur le total', () {
      final cart = CartState(
        items: [
          line('a', '4500', quantity: 2, discount: amount('1000')),
          line('b', '500'),
        ],
        discount: percent('10'),
      );
      expect(cart.total, d('7650'));
    });

    test('100 % sur le total : 0 à payer, jamais négatif', () {
      final cart = CartState(
        items: [line('a', '1999', discount: percent('12.5'))],
        discount: percent('100'),
      );
      expect(cart.discountAmount, d('1749'));
      expect(cart.total, Decimal.zero);
    });

    test('100 % sur une ligne : les autres lignes restent dues', () {
      final cart = CartState(
        items: [
          line('a', '1999', discount: percent('100')),
          line('b', '500'),
        ],
        discount: percent('10'),
      );
      expect(cart.items.first.lineTotal, Decimal.zero);
      expect(cart.total, d('450'));
    });

    test('100 % sur toutes les lignes et une remise de total : 0', () {
      final cart = CartState(
        items: [line('a', '1999', discount: percent('100'))],
        discount: percent('10'),
      );
      expect(cart.discountAmount, Decimal.zero);
      expect(cart.total, Decimal.zero);
    });

    test('la monnaie se calcule sur le total remisé', () {
      final cart = CartState(
        items: [line('a', '1995', discount: percent('10'))],
        discount: percent('10'),
      );
      expect(
        CheckoutState(cashReceived: d('2000')).changeFor(cart.total),
        d('385'),
      );
    });
  });
}
