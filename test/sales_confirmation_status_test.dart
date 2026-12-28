import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';

import 'sales_confirmation_harness.dart';

SyncStatusError _errorAt(Duration afterSale) =>
    SyncStatusError(message: 'injoignable', failedAt: saleDate.add(afterSale));

/// Ouvre l'étape pour une vente qui n'a pas encore de numéro.
Future<void> _open(
  WidgetTester tester, {
  bool online = true,
  SyncStatus sync = const SyncStatusSyncing(),
  bool rejected = false,
  bool isOwner = true,
  SaleStepLayout layout = SaleStepLayout.page,
}) => pumpConfirmation(
  tester,
  size: layout == SaleStepLayout.compact
      ? const Size(740, 360)
      : const Size(360, 800),
  layout: layout,
  completed: sale(receiptNumber: 0),
  change: '0',
  hasPrinter: false,
  online: online,
  sync: sync,
  rejected: rejected,
  isOwner: isOwner,
);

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

/// Le bandeau [title], suivi de [message], dans la tonalité [tone].
void _expectNotice(
  WidgetTester tester,
  String title,
  String message,
  StatusTone tone,
) {
  final notice = find.widgetWithText(NoticeBanner, title);
  expect(tester.widget<NoticeBanner>(notice).tone, tone);
  final text = find.descendant(of: notice, matching: find.text(message));
  expect(text, findsOneWidget);
  expect(tester.widget<Text>(text).maxLines, isNull);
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

  testWidgets('hors ligne : rien d’alarmant, phrases entières à 360 dp', (
    tester,
  ) async {
    for (final layout in SaleStepLayout.values) {
      await _open(
        tester,
        online: false,
        sync: const SyncStatusIdle(),
        layout: layout,
      );
      _expectNotice(
        tester,
        'Pas de réseau, tout va bien',
        'Vente enregistrée ici. Envoi réessayé automatiquement.',
        StatusTone.neutral,
      );
    }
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
        lastSyncAt: saleDate.add(const Duration(seconds: 4)),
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
        lastSyncAt: saleDate.subtract(const Duration(seconds: 4)),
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
    for (final layout in SaleStepLayout.values) {
      // Même hors ligne : le refus est définitif, il passe avant l'attente.
      for (final online in [true, false]) {
        await _open(tester, rejected: true, online: online, layout: layout);
        _expectNotice(
          tester,
          'Vente refusée par le serveur',
          'Voir « Opérations refusées ».',
          StatusTone.error,
        );
        expect(find.text(pdfHint), findsNothing);
        expect(find.text('Pas de réseau, tout va bien'), findsNothing);
      }
    }

    // « Opérations refusées » n'est visible que du propriétaire.
    await _open(tester, rejected: true, isOwner: false);
    _expectNotice(
      tester,
      'Vente refusée par le serveur',
      'Prévenez le propriétaire.',
      StatusTone.error,
    );
  });
}
