import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/features/printing/domain/repositories/printer_repository.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';

import 'golden_harness.dart';
import 'sales_confirmation_harness.dart';

/// Barres du système dans les maquettes de téléphone Android.
const _status = EdgeInsets.only(top: 44, bottom: 26);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await pump(tester);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/confirmation_$name.png'),
        );
      }, skip: skipGoldens);

  golden('page', (t) => pumpConfirmation(t, padding: _status));
  golden('page_dark', (t) => pumpConfirmation(t, padding: _status, dark: true));
  golden(
    'page_ios',
    (t) => pumpConfirmation(
      t,
      padding: const EdgeInsets.only(top: 44, bottom: 34),
    ),
  );
  golden(
    'offline',
    (t) => pumpConfirmation(
      t,
      padding: _status,
      online: false,
      completed: sale(receiptNumber: 0),
    ),
  );
  golden('print_failed', (t) async {
    await pumpConfirmation(
      t,
      padding: _status,
      printFailures: [printFailure(PrintFailureReason.connectionFailed)],
    );
    await t.tap(find.text('Imprimer le reçu'));
    await t.pumpAndSettle();
  });
  golden(
    'landscape',
    (t) => pumpConfirmation(
      t,
      layout: SaleStepLayout.compact,
      size: const Size(844, 390),
    ),
  );
  golden(
    'landscape_ios',
    (t) => pumpConfirmation(
      t,
      layout: SaleStepLayout.compact,
      size: const Size(844, 390),
      padding: const EdgeInsets.fromLTRB(44, 0, 44, 16),
    ),
  );
  golden(
    'panel',
    (t) => pumpConfirmation(
      t,
      layout: SaleStepLayout.panel,
      size: const Size(372, 820),
    ),
  );
  golden(
    'details',
    (t) => pumpConfirmation(
      t,
      padding: _status,
      hasPrinter: false,
      change: '0',
      completed: sale(receiptNumber: 0, total: '12000', discount: '500'),
      items: [
        item(
          'Riz parfumé long grain qualité supérieure 5 kg',
          '4500',
          quantity: 3,
        ).copyWith(
          discount: Discount(type: DiscountType.amount, value: d('1000')),
        ),
      ],
    ),
  );
  golden(
    'text_200',
    (t) => pumpConfirmation(t, size: const Size(320, 900), textScale: 2),
  );
}
