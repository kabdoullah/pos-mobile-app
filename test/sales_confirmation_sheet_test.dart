import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/printing/domain/repositories/printer_repository.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_sheet.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

class _MockSales extends Mock implements SalesRepository {}

/// Imprimante simulée : échoue avec [failures] dans l'ordre, puis réussit.
/// Par défaut une imprimante est mémorisée ; [hasPrinter] = false simule
/// l'absence d'imprimante.
class FakePrinter extends Printer {
  FakePrinter(this.failures, {this.hasPrinter = true});

  final List<PrintFailureReason> failures;
  final bool hasPrinter;
  int calls = 0;

  @override
  PrinterState build() => hasPrinter
      ? const PrinterDisconnected(savedMac: '00:11:22:33:44:55')
      : const PrinterDisconnected();

  @override
  Future<void> print({required Sale sale, List<CartItem>? items}) async {
    calls++;
    if (failures.isNotEmpty) {
      throw PrintException(reason: failures.removeAt(0), details: 'test');
    }
  }
}

/// Envoi de la vente en cours, sans la vraie synchro.
class _Syncing extends SyncOrchestrator {
  @override
  SyncStatus build() => const SyncStatusSyncing();
}

Decimal d(String value) => Decimal.parse(value);

Sale sale({int receiptNumber = 19}) => Sale(
  id: 'v1',
  receiptNumber: receiptNumber,
  totalAmount: d('3025'),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 11, 13),
  discountAmount: Decimal.zero,
);

Future<FakePrinter> openSheet(
  WidgetTester tester, {
  int receiptNumber = 19,
  String change = '1975',
  List<PrintFailureReason> failures = const [],
  bool hasPrinter = true,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = _MockSales();
  when(() => repo.watchSale(any())).thenAnswer((_) => Stream.value(null));
  final printer = FakePrinter([...failures], hasPrinter: hasPrinter);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        salesRepositoryProvider.overrideWithValue(repo),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        printerProvider.overrideWith(() => printer),
        syncOrchestratorProvider.overrideWith(_Syncing.new),
        rejectedOperationsProvider.overrideWith(
          (ref) => Stream.value(const <RejectedOperation>[]),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSaleConfirmationSheet(
                context,
                sale: sale(receiptNumber: receiptNumber),
                items: const [],
                change: d(change),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
  return printer;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('vente synchronisée : reçu, monnaie, actions', (tester) async {
    await openSheet(tester);
    expect(find.text('Vente enregistrée'), findsOneWidget);
    expect(
      find.text('Reçu n° 19 · Espèces · ${formatFcfa(d('3025'))}'),
      findsOneWidget,
    );
    expect(find.text('À rendre au client'), findsOneWidget);
    expect(find.text(formatFcfa(d('1975'))), findsOneWidget);
    expect(find.text('Imprimer le reçu'), findsOneWidget);
    expect(
      tester
          .widget<SecondaryButton>(
            find.widgetWithText(SecondaryButton, 'Reçu PDF'),
          )
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.text('Nouvelle vente'));
    await tester.pumpAndSettle();
    expect(find.text('Vente enregistrée'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grosse monnaie à rendre : affichée en entier', (tester) async {
    await openSheet(tester, change: '1250000');
    expect(find.text(formatFcfa(d('1250000'))), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pas encore synchronisée : en attente, PDF indisponible', (
    tester,
  ) async {
    await openSheet(tester, receiptNumber: 0, change: '0');
    expect(find.text('Numéro du reçu en cours…'), findsOneWidget);
    expect(find.text('À rendre au client'), findsNothing);
    expect(
      tester
          .widget<SecondaryButton>(
            find.widgetWithText(SecondaryButton, 'Reçu PDF'),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.text('Le reçu PDF sera disponible une fois la vente synchronisée.'),
      findsOneWidget,
    );
  });

  testWidgets('échec d’impression : 3 choix, Réessayer imprime', (
    tester,
  ) async {
    final printer = await openSheet(
      tester,
      failures: [PrintFailureReason.connectionFailed],
    );
    await tester.tap(find.text('Imprimer le reçu'));
    await tester.pumpAndSettle();

    expect(find.text('Reçu non imprimé'), findsOneWidget);
    expect(find.text('La vente n° 19 est bien enregistrée'), findsOneWidget);
    expect(find.text('Imprimer plus tard'), findsOneWidget);
    expect(find.text('Pas de reçu'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(printer.calls, 2);
    expect(find.text('Vente enregistrée'), findsOneWidget);
    expect(find.text('Reçu imprimé'), findsOneWidget);
  });

  testWidgets('sans imprimante : configurer, ou « Pas de reçu » ferme', (
    tester,
  ) async {
    await openSheet(tester, failures: [PrintFailureReason.noPrinterConfigured]);
    await tester.tap(find.text('Imprimer le reçu'));
    await tester.pumpAndSettle();

    expect(find.text('Aucune imprimante configurée.'), findsOneWidget);
    expect(find.text('Configurer l’imprimante'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);

    await tester.tap(find.text('Pas de reçu'));
    await tester.pumpAndSettle();
    expect(find.text('Reçu non imprimé'), findsNothing);
  });

  testWidgets('imprimante mémorisée : imprimer en principal, WhatsApp à côté', (
    tester,
  ) async {
    await openSheet(tester);

    expect(find.widgetWithText(PrimaryButton, 'Imprimer le reçu'), findsOne);
    expect(find.widgetWithText(SecondaryButton, 'WhatsApp'), findsOne);
    expect(find.text('Envoyer par WhatsApp'), findsNothing);
  });

  testWidgets('sans imprimante : WhatsApp en principal, ouvre la feuille', (
    tester,
  ) async {
    // Vente non synchronisée : WhatsApp reste disponible (reçu provisoire).
    await openSheet(tester, hasPrinter: false, receiptNumber: 0);

    expect(find.text('Imprimer le reçu'), findsNothing);
    final whatsApp = find.widgetWithText(PrimaryButton, 'Envoyer par WhatsApp');
    expect(tester.widget<PrimaryButton>(whatsApp).onPressed, isNotNull);

    await tester.tap(whatsApp);
    await tester.pumpAndSettle();
    expect(find.text('Envoyer le reçu par WhatsApp'), findsOneWidget);
  });
}
