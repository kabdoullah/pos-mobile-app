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
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_sheet.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

import 'permission_fixtures.dart';

class _MockSales extends Mock implements SalesRepository {}

class _NoPrinter extends Printer {
  @override
  PrinterState build() => const PrinterDisconnected();
}

class _Sync extends SyncOrchestrator {
  _Sync(this.initial);

  final SyncStatus initial;

  @override
  SyncStatus build() => initial;
}

final _createdAt = DateTime(2026, 12, 27, 10);

final _sale = Sale(
  id: 'v1',
  receiptNumber: 0,
  totalAmount: Decimal.parse('3025'),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: _createdAt,
  discountAmount: Decimal.zero,
);

SyncStatusError _errorAt(Duration afterSale) => SyncStatusError(
  message: 'injoignable',
  failedAt: _createdAt.add(afterSale),
);

Future<void> _open(
  WidgetTester tester, {
  bool online = true,
  SyncStatus sync = const SyncStatusSyncing(),
  bool rejected = false,
  bool isOwner = true,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = _MockSales();
  when(() => repo.watchSale(any())).thenAnswer((_) => Stream.value(null));
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        if (isOwner)
          allPermissionsOverride
        else
          onlyPermissionsOverride({AppPermission.salesCreate}),
        salesRepositoryProvider.overrideWithValue(repo),
        isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        printerProvider.overrideWith(_NoPrinter.new),
        syncOrchestratorProvider.overrideWith(() => _Sync(sync)),
        rejectedOperationsProvider.overrideWith(
          (ref) => Stream.value([
            if (rejected)
              RejectedOperation(
                entityType: 'sale',
                entityId: 'v1',
                code: 'member_disabled',
                createdAt: _createdAt,
              ),
          ]),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SaleConfirmationSheet(
            sale: _sale,
            items: const [],
            change: Decimal.zero,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Le statut [label], affiché en entier, dans la tonalité [tone].
void _expectStatus(WidgetTester tester, String label, StatusTone tone) {
  final status = tester.widget<StatusIndicator>(
    find.widgetWithText(StatusIndicator, label),
  );
  expect(status.tone, tone);
  final text = tester.renderObject<RenderBox>(find.text(label));
  expect(text.size.width, lessThanOrEqualTo(360));
  expect(tester.widget<Text>(find.text(label)).maxLines, isNull);
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('en ligne, envoi en cours : neutre, sans alerte (UX-08)', (
    tester,
  ) async {
    for (final sync in [const SyncStatusSyncing(), const SyncStatusIdle()]) {
      await _open(tester, sync: sync);
      _expectStatus(tester, 'Numéro du reçu en cours…', StatusTone.neutral);
    }
  });

  testWidgets('hors ligne : phrase entière à 360 dp', (tester) async {
    await _open(tester, online: false, sync: const SyncStatusIdle());
    _expectStatus(
      tester,
      'Reçu numéroté dès le retour d’Internet',
      StatusTone.warning,
    );
  });

  testWidgets('envoi échoué : la vente est gardée, l’envoi recommencera', (
    tester,
  ) async {
    await _open(tester, sync: _errorAt(const Duration(seconds: 6)));
    _expectStatus(
      tester,
      'Vente enregistrée ici. Envoi réessayé automatiquement.',
      StatusTone.warning,
    );
  });

  testWidgets('synchro finie après la vente, toujours sans numéro : le serveur '
      'ne l’a pas encore prise, l’envoi recommencera', (tester) async {
    await _open(
      tester,
      sync: SyncStatusIdle(
        lastSyncAt: _createdAt.add(const Duration(seconds: 4)),
      ),
    );
    _expectStatus(
      tester,
      'Vente enregistrée ici. Envoi réessayé automatiquement.',
      StatusTone.warning,
    );

    // Synchro finie avant la vente : elle ne dit rien de cette vente.
    await _open(
      tester,
      sync: SyncStatusIdle(
        lastSyncAt: _createdAt.subtract(const Duration(seconds: 4)),
      ),
    );
    _expectStatus(tester, 'Numéro du reçu en cours…', StatusTone.neutral);
  });

  testWidgets('échec d’une synchro antérieure à la vente : pas d’alerte', (
    tester,
  ) async {
    await _open(tester, sync: _errorAt(const Duration(minutes: -3)));
    _expectStatus(tester, 'Numéro du reçu en cours…', StatusTone.neutral);
  });

  testWidgets('refusée par le serveur : où regarder, selon les droits', (
    tester,
  ) async {
    const pdfHint =
        'Le reçu PDF sera disponible une fois la vente synchronisée.';
    await _open(tester, rejected: true);
    _expectStatus(
      tester,
      'Vente refusée par le serveur. Voir « Opérations refusées ».',
      StatusTone.error,
    );
    expect(find.text(pdfHint), findsNothing);

    // « Opérations refusées » n'est visible que du propriétaire.
    await _open(tester, rejected: true, isOwner: false);
    _expectStatus(
      tester,
      'Vente refusée par le serveur. Prévenez le propriétaire.',
      StatusTone.error,
    );
  });
}
