import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/printing/domain/repositories/printer_repository.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/widgets/confirmation_ticket.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';

import 'golden_harness.dart';
import 'sales_confirmation_harness.dart';

final _pdf = find.widgetWithText(SecondaryButton, 'Reçu PDF');

/// Ligne [label] du ticket : son montant, à la même hauteur ou dessous.
void _expectTicketLine(String label, String amount) {
  final row = find.ancestor(
    of: find.descendant(
      of: find.byType(ConfirmationTicket),
      matching: find.text(label),
    ),
    matching: find.byType(MergeSemantics),
  );
  expect(
    find.descendant(of: row, matching: find.text(amount)),
    findsOneWidget,
    reason: '$label : $amount',
  );
}

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

Future<void> _print(WidgetTester tester) async {
  await tester.tap(find.text('Imprimer le reçu'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    // Vraies largeurs de lettres : les débordements se voient.
    await loadAppFonts();
  });

  testWidgets('vente numérotée : monnaie, ticket et actions', (tester) async {
    final result = await pumpConfirmation(tester);

    expect(find.text('Vente enregistrée'), findsOneWidget);
    expect(find.text('Vente n° 13, espèces'), findsOneWidget);
    expect(find.widgetWithText(AmountBanner, 'À rendre au client'), findsOne);
    expect(find.text('Boutique Chez Awa'), findsOneWidget);
    expect(find.text('Reçu n° 13, 27/12/2026 11:42'), findsOneWidget);
    _expectTicketLine('Riz parfumé 5\u00A0kg', '4\u00A0500');
    _expectTicketLine('Total', formatFcfa(d('9000')));
    // Montant reçu : total et monnaie rendue.
    _expectTicketLine('Espèces', formatAmount(d('10000')));
    expect(tester.widget<SecondaryButton>(_pdf).onPressed, isNotNull);
    // Une seule touche principale.
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Nouvelle vente'), findsOne);
    expect(result.newSales, 0);
  });

  testWidgets('« Nouvelle vente » ne colle pas à la barre du système', (
    tester,
  ) async {
    // Gestes Android, iPhone, trois boutons Android.
    for (final inset in [16.0, 34.0, 48.0]) {
      await pumpConfirmation(tester, padding: EdgeInsets.only(bottom: inset));
      expect(
        tester.getBottomLeft(find.byType(PrimaryButton)).dy,
        844 - inset - 10,
        reason: 'encart $inset',
      );
    }
  });

  testWidgets('« Nouvelle vente » : un double appui ne compte qu’une fois', (
    tester,
  ) async {
    for (final layout in SaleStepLayout.values) {
      final result = await pumpConfirmation(
        tester,
        layout: layout,
        size: layout == SaleStepLayout.compact
            ? const Size(844, 390)
            : const Size(390, 844),
      );
      await tester.tap(find.text('Nouvelle vente'));
      await tester.tap(find.text('Nouvelle vente'));
      await tester.pumpAndSettle();
      expect(result.newSales, 1, reason: layout.name);
    }
  });

  testWidgets('montant exact : pas de bandeau de monnaie', (tester) async {
    await pumpConfirmation(tester, change: '0');
    expect(find.byType(AmountBanner), findsNothing);
    _expectTicketLine('Espèces', formatAmount(d('9000')));
  });

  testWidgets('grosse monnaie à rendre : affichée en entier', (tester) async {
    await pumpConfirmation(
      tester,
      change: '1250000',
      size: const Size(320, 568),
    );
    final amount = find.descendant(
      of: find.byType(AmountBanner),
      matching: find.textContaining(formatAmount(d('1250000'))),
    );
    final banner = tester.getRect(find.byType(AmountBanner));
    expect(tester.getRect(amount).right, lessThanOrEqualTo(banner.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile money : le moyen de paiement et le total', (
    tester,
  ) async {
    await pumpConfirmation(
      tester,
      change: '0',
      completed: sale(method: PaymentMethod.orangeMoney),
    );
    expect(find.text('Vente n° 13, Orange Money'), findsOneWidget);
    _expectTicketLine('Orange Money', formatAmount(d('9000')));
    expect(find.text('Espèces'), findsNothing);
  });

  group('paiement en deux fois', () {
    final mixed = sale(method: PaymentMethod.mixed);

    testWidgets('les deux parts, sur le ticket et en paysage', (tester) async {
      await pumpConfirmation(
        tester,
        change: '0',
        completed: mixed,
        mobileMoney: '3500',
      );
      expect(find.text('Vente n° 13, espèces et mobile money'), findsOneWidget);
      _expectTicketLine('Espèces', formatAmount(d('5500')));
      _expectTicketLine('Mobile money', formatAmount(d('3500')));

      await pumpConfirmation(
        tester,
        change: '0',
        completed: mixed,
        mobileMoney: '3500',
        layout: SaleStepLayout.compact,
        size: const Size(844, 390),
      );
      expect(find.text(formatFcfa(d('5500'))), findsOneWidget);
      expect(find.text(formatFcfa(d('3500'))), findsOneWidget);
    });

    testWidgets('une part à 0 n’a pas de ligne', (tester) async {
      await pumpConfirmation(
        tester,
        change: '0',
        completed: mixed,
        mobileMoney: '0',
      );
      _expectTicketLine('Espèces', formatAmount(d('9000')));
      expect(find.text('Mobile money'), findsNothing);
      expect(find.text('Vente n° 13, espèces'), findsOneWidget);

      await pumpConfirmation(
        tester,
        change: '0',
        completed: mixed,
        mobileMoney: '9000',
      );
      _expectTicketLine('Mobile money', formatAmount(d('9000')));
      expect(find.text('Espèces'), findsNothing);
      expect(find.text('Vente n° 13, mobile money'), findsOneWidget);
    });
  });

  testWidgets('quantité et remises visibles sur le ticket', (tester) async {
    await pumpConfirmation(
      tester,
      change: '0',
      completed: sale(total: '12000', discount: '500'),
      items: [
        item('Riz', '4500', quantity: 3).copyWith(
          discount: Discount(type: DiscountType.amount, value: d('1000')),
        ),
      ],
    );
    _expectTicketLine('Riz', formatAmount(d('13500')));
    expect(find.text('3 × ${formatAmount(d('4500'))}'), findsOneWidget);
    _expectTicketLine('Réduction', '−${formatAmount(d('1000'))}');
    _expectTicketLine('Sous-total', formatAmount(d('12500')));
    _expectTicketLine('Remise', '−500');
    _expectTicketLine('Total', formatFcfa(d('12000')));
  });

  testWidgets('le numéro apparaît dès la synchronisation, jamais 0', (
    tester,
  ) async {
    for (final layout in SaleStepLayout.values) {
      final result = await pumpConfirmation(
        tester,
        completed: sale(receiptNumber: 0),
        layout: layout,
        size: layout == SaleStepLayout.compact
            ? const Size(844, 390)
            : const Size(390, 844),
      );
      expect(find.text('Numéro du reçu en cours…'), findsOneWidget);
      expect(find.textContaining('n° 0'), findsNothing);
      expect(tester.widget<SecondaryButton>(_pdf).onPressed, isNull);
      const hint =
          'Le reçu PDF sera disponible une fois la vente synchronisée.';
      expect(find.text(hint), findsOneWidget);

      result.updates.add(sale(receiptNumber: 14));
      await tester.pumpAndSettle();
      expect(find.text('Vente n° 14, espèces'), findsOneWidget);
      expect(find.text('Numéro du reçu en cours…'), findsNothing);
      expect(tester.widget<SecondaryButton>(_pdf).onPressed, isNotNull);
      expect(find.text(hint), findsNothing);
    }
  });

  testWidgets('hors ligne : la vente est gardée, pas de PDF', (tester) async {
    await pumpConfirmation(
      tester,
      online: false,
      completed: sale(receiptNumber: 0),
    );
    expect(find.text('Gardée sur ce téléphone'), findsOneWidget);
    expect(find.text('Pas de réseau, tout va bien'), findsOneWidget);
    expect(find.text('Reçu numéroté dès le retour d’Internet'), findsOneWidget);
    expect(find.textContaining('n° 0'), findsNothing);
    expect(_pdf, findsNothing);
    expect(find.text('Imprimer le reçu'), findsOneWidget);
    expect(find.text('Envoyer par WhatsApp'), findsOneWidget);
  });

  testWidgets('réseau perdu après le numéro : le PDF explique l’attente', (
    tester,
  ) async {
    await pumpConfirmation(tester, online: false);
    expect(find.text('Vente n° 13, espèces'), findsOneWidget);
    expect(find.text('Pas de réseau, tout va bien'), findsNothing);
    expect(tester.widget<SecondaryButton>(_pdf).onPressed, isNull);
    expect(
      find.text('Le reçu PDF sera disponible au retour de la connexion.'),
      findsOneWidget,
    );
  });

  testWidgets('impression : en cours, réussie, puis de nouveau', (
    tester,
  ) async {
    final result = await pumpConfirmation(tester);
    final pending = result.printer.pending = Completer<void>();

    await tester.tap(find.text('Imprimer le reçu'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Impression…'), findsOneWidget);
    await tester.tap(find.text('Impression…'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(result.printer.printed, hasLength(1));

    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Reçu imprimé'), findsOneWidget);
    expect(find.text('Imprimer de nouveau'), findsOneWidget);
  });

  testWidgets('impression ratée : la vente reste enregistrée, réessayer '
      'imprime la même', (tester) async {
    final result = await pumpConfirmation(
      tester,
      printFailures: [printFailure(PrintFailureReason.connectionFailed)],
    );
    await _print(tester);

    expect(find.text('Vente enregistrée'), findsOneWidget);
    expect(find.text('Vente n° 13, espèces'), findsOneWidget);
    expect(find.text('Reçu non imprimé'), findsOneWidget);
    expect(
      find.text(
        'La vente n° 13 est bien enregistrée. Imprimante injoignable. '
        'Vérifiez qu’elle est allumée et à proximité.',
      ),
      findsOneWidget,
    );
    expect(find.text('Envoyer par WhatsApp'), findsOneWidget);
    expect(find.text('Nouvelle vente'), findsOneWidget);
    expect(find.text('Imprimer plus tard'), findsNothing);
    expect(find.text('Pas de reçu'), findsNothing);
    expect(result.newSales, 0);

    await tester.tap(find.text('Réessayer l’impression'));
    await tester.pumpAndSettle();
    expect(result.printer.printed, [sale(), sale()]);
    expect(find.text('Reçu non imprimé'), findsNothing);
    expect(find.text('Reçu imprimé'), findsOneWidget);
    expect(find.byType(ConfirmationTicket), findsOneWidget);
  });

  testWidgets('impression ratée sans numéro : le bandeau n’en invente pas', (
    tester,
  ) async {
    await pumpConfirmation(
      tester,
      completed: sale(receiptNumber: 0),
      printFailures: [Exception('imprévu')],
    );
    await _print(tester);
    expect(find.text('Reçu non imprimé'), findsOneWidget);
    expect(
      find.textContaining('La vente est bien enregistrée.'),
      findsOneWidget,
    );
    expect(find.textContaining('n° 0'), findsNothing);
  });

  testWidgets('sans imprimante : WhatsApp d’abord, puis configurer et revenir '
      'à la vente', (tester) async {
    await pumpConfirmation(
      tester,
      hasPrinter: false,
      printFailures: [printFailure(PrintFailureReason.noPrinterConfigured)],
    );
    expect(
      _top(tester, 'Envoyer par WhatsApp'),
      lessThan(_top(tester, 'Imprimer le reçu')),
    );
    await _print(tester);
    expect(
      find.textContaining('Aucune imprimante configurée.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Configurer l’imprimante'));
    await tester.pumpAndSettle();
    expect(find.text('réglage imprimante'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Vente enregistrée'), findsOneWidget);
    expect(find.text('Réessayer l’impression'), findsOneWidget);
  });

  testWidgets('imprimante mémorisée : imprimer avant WhatsApp', (tester) async {
    await pumpConfirmation(tester);
    expect(
      _top(tester, 'Imprimer le reçu'),
      lessThan(_top(tester, 'Envoyer par WhatsApp')),
    );
  });

  testWidgets('WhatsApp avant la synchro ; Retour ferme la feuille, pas '
      'l’étape', (tester) async {
    final result = await pumpConfirmation(
      tester,
      completed: sale(receiptNumber: 0),
    );
    await tester.tap(find.text('Envoyer par WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('Envoyer le reçu par WhatsApp'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Envoyer le reçu par WhatsApp'), findsNothing);
    expect(find.text('Vente enregistrée'), findsOneWidget);
    expect(result.newSales, 0);
  });

  testWidgets('lecteur d’écran : vente et monnaie annoncées à l’arrivée', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpConfirmation(tester);
    expect(
      tester.getSemantics(find.text('Vente enregistrée')),
      isSemantics(
        label:
            'Vente enregistrée. À rendre au client : '
            '${formatFcfa(d('1000'))}',
        isLiveRegion: true,
        isHeader: true,
      ),
    );

    await pumpConfirmation(tester, change: '0');
    expect(
      tester.getSemantics(find.text('Vente enregistrée')),
      isSemantics(label: 'Vente enregistrée', isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('30 articles : tout défile, « Nouvelle vente » reste visible', (
    tester,
  ) async {
    final items = [for (var i = 1; i <= 30; i++) item('Article $i', '300')];
    for (final layout in [SaleStepLayout.page, SaleStepLayout.panel]) {
      final result = await pumpConfirmation(
        tester,
        items: items,
        layout: layout,
        size: const Size(372, 640),
      );
      final button = find.text('Nouvelle vente').hitTestable();
      expect(button, findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Reçu PDF'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Article 30'), findsOneWidget);
      expect(button, findsOneWidget);
      await tester.tap(button);
      expect(result.newSales, 1);
    }
  });

  testWidgets('petits écrans et texte à 200 % : rien ne dépasse, aucun mot '
      'coupé', (tester) async {
    const sizes = {
      SaleStepLayout.page: Size(320, 568),
      SaleStepLayout.panel: Size(320, 568),
      SaleStepLayout.compact: Size(568, 320),
    };
    for (final MapEntry(key: layout, value: size) in sizes.entries) {
      for (final scale in [1.0, 1.2, 1.3, 1.6, 2.0]) {
        for (final fails in [false, true]) {
          final reason = '${layout.name}, $scale, échec : $fails';
          await pumpConfirmation(
            tester,
            layout: layout,
            size: size,
            textScale: scale,
            completed: sale(total: '1250000'),
            printFailures: [
              if (fails) printFailure(PrintFailureReason.connectionFailed),
            ],
          );
          if (fails) {
            await tester.ensureVisible(find.text('Imprimer le reçu'));
            await tester.pumpAndSettle();
            await _print(tester);
            expect(find.text('Reçu non imprimé'), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: reason);
          expect(
            find.text('Nouvelle vente').hitTestable(),
            findsOneWidget,
            reason: reason,
          );
          // Le titre passe à la ligne entre les mots, jamais dedans.
          final title = tester.getSize(find.text('Vente enregistrée')).height;
          final lineHeight = 28 * 1.15 * (scale > 1.5 ? 1.5 : scale);
          expect(title, lessThan(lineHeight * 2 + 2), reason: reason);
        }
      }
    }
  });
}
