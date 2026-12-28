import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/presentation/pages/sale_checkout_page.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_checkout_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';

import 'golden_harness.dart';
import 'sales_checkout_harness.dart';

void main() {
  setUpAll(() async {
    registerCheckoutFallbacks();
    await loadAppFonts();
  });

  const portrait = Size(390, 844);
  const landscape = Size(844, 390);
  const page = SaleCheckoutPage();
  // Barres du système, comme sur les maquettes.
  const android = EdgeInsets.only(top: 44, bottom: 16);
  const iphone = EdgeInsets.only(top: 48, bottom: 24);

  Future<void> enter(WidgetTester tester, String amount) async {
    await tester.enterText(find.byType(TextField), amount);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        // Curseur fixe : l'image ne dépend pas du clignotement.
        EditableText.debugDeterministicCursor = true;
        addTearDown(() => EditableText.debugDeterministicCursor = false);
        await pump(tester);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/checkout_$name.png'),
        );
      }, skip: skipGoldens);

  golden('cash', (t) async {
    await pumpCheckout(t, page, size: portrait, safeArea: android);
    await enter(t, '10000');
  });
  golden('cash_dark', (t) async {
    await pumpCheckout(t, page, size: portrait, safeArea: android, dark: true);
    await enter(t, '10000');
  });
  golden('cash_ios', (t) async {
    await pumpCheckout(
      t,
      page,
      size: portrait,
      safeArea: iphone,
      platform: TargetPlatform.iOS,
    );
    await enter(t, '10000');
  });
  golden('missing', (t) async {
    await pumpCheckout(t, page, size: portrait, safeArea: android);
    await enter(t, '5000');
  });
  golden('mobile', (t) async {
    await pumpCheckout(t, page, size: portrait, safeArea: android);
    await tap(t, 'Mobile money');
    await tap(t, 'Wave');
  });
  golden('mixed', (t) async {
    await pumpCheckout(t, page, size: portrait, safeArea: android);
    await tap(t, 'Les deux');
    await enter(t, '5000');
  });
  golden('clear', (t) async {
    await pumpCheckout(t, page, size: portrait, safeArea: android);
    await enter(t, '10000');
    await tap(t, 'Vider');
  });
  golden('closed', (t) async {
    await pumpCheckout(
      t,
      page,
      size: portrait,
      safeArea: android,
      registerOpen: false,
    );
    await enter(t, '10000');
    await tap(t, 'Valider la vente');
  });
  golden('landscape', (t) async {
    await pumpCheckout(t, page, size: landscape);
    await enter(t, '10000');
  });
  golden('landscape_ios', (t) async {
    await pumpCheckout(
      t,
      page,
      size: landscape,
      safeArea: const EdgeInsets.fromLTRB(44, 0, 44, 16),
      platform: TargetPlatform.iOS,
    );
    await enter(t, '10000');
  });
  for (final (name, size) in const [
    ('panel', Size(372, 820)),
    ('panel_narrow', Size(352, 1180)),
  ]) {
    golden(name, (t) async {
      await pumpCheckout(
        t,
        Scaffold(
          body: SaleCheckoutView(
            layout: SaleStepLayout.panel,
            onBack: () {},
            onCompleted: (_) {},
          ),
        ),
        size: size,
      );
      await enter(t, '10000');
    });
  }

  // Sans maquette : articles dépliés, remise posée, petit écran.
  golden('editing', (t) async {
    final bench = await pumpCheckout(
      t,
      page,
      size: portrait,
      safeArea: android,
      stock: 2,
      cart: const [
        ('Riz parfumé 5 kg', 4500, 2),
        ('Huile végétale 1 L', 1500, 1),
      ],
    );
    bench.container
        .read(cartProvider.notifier)
        .setItemDiscount(
          'Riz parfumé 5 kg',
          Discount(type: DiscountType.amount, value: d(500)),
        );
    await tap(t, 'Modifier');
  });
  golden('discount', (t) async {
    final bench = await pumpCheckout(
      t,
      page,
      size: portrait,
      safeArea: android,
    );
    bench.container
        .read(cartProvider.notifier)
        .setDiscount(Discount(type: DiscountType.percentage, value: d(10)));
    await t.pumpAndSettle();
  });
  golden('small_text_200', (t) async {
    await pumpCheckout(t, page, size: const Size(320, 568), textScale: 2);
    await enter(t, '10000');
  });
}
