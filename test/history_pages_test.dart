import 'dart:async';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/returns/domain/entities/sale_return.dart';
import 'package:mobile/features/returns/presentation/pages/sale_return_page.dart';
import 'package:mobile/features/returns/presentation/widgets/sale_return_view.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/entities/sale_item_brief.dart';
import 'package:mobile/features/sales/presentation/pages/date_range_filter_sheet.dart';
import 'package:mobile/features/sales/presentation/pages/sale_detail_page.dart';
import 'package:mobile/features/sales/presentation/pages/sales_history_page.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_detail_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_tile.dart';

import 'history_harness.dart';

const _tablet = Size(1088, 820);

/// « Retour, vente n° 13 » : titre de l'étape 1.
final _step1 = find.text('Retour, vente n° 13');
final _step2 = find.text('État et remboursement');

Finder _amount(int value) => find.text(formatAmount(Decimal.fromInt(value)));

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  /// Test à l'heure des maquettes.
  void at(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(
        name,
        (tester) => withClock(Clock.fixed(historyNow), () => body(tester)),
      );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Étape 1 remplie (une huile), puis étape 2 avec un motif.
  Future<void> fillReturn(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Augmenter').at(1));
    await tap(tester, find.text('Continuer'));
    await tester.scrollUntilVisible(
      find.text('Mauvais produit'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(SaleReturnView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Mauvais produit'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Mauvais produit'));
  }

  final refundButton = find.widgetWithText(
    PrimaryButton,
    keepCurrencyWithAmount('Rembourser ${formatFcfa(Decimal.fromInt(1500))}'),
  );

  /// Deux appels avant la moindre image : un lecteur d'écran n'est pas retenu
  /// par le navigateur, qui absorbe seulement les appuis du doigt.
  void pressTwice(WidgetTester tester, Finder button) {
    final onPressed = tester.widget<PrimaryButton>(button).onPressed!;
    onPressed();
    onPressed();
  }

  Future<void> confirmReturn(WidgetTester tester) async {
    await tap(tester, refundButton);
    await tap(tester, find.byType(Checkbox));
    await tap(tester, find.text('Enregistrer le retour'));
  }

  at('liste : des noms longs ne coupent pas le mode de paiement', (
    tester,
  ) async {
    await pumpHistory(
      tester,
      Scaffold(
        body: SaleTile(
          sale: historySales.first,
          items: const [
            SaleItemBrief(productName: 'Riz parfumé 5 kg', quantity: 1),
            SaleItemBrief(productName: 'Huile végétale 1 L', quantity: 2),
            SaleItemBrief(productName: 'Lait en poudre 400 g', quantity: 1),
            SaleItemBrief(productName: 'Savon', quantity: 1),
          ],
          onTap: () {},
        ),
      ),
      size: const Size(360, 640),
    );
    final details = tester.renderObject<RenderParagraph>(
      find.textContaining('Lait en poudre 400 g + 1, Espèces'),
    );
    expect(details.didExceedMaxLines, isFalse);
  });

  group('détail d’une vente', () {
    at('« Retourner des articles » visible sans défiler en 360 × 640 (A-11)', (
      tester,
    ) async {
      await pumpHistory(
        tester,
        SaleDetailPage(sale: historySales.first),
        size: const Size(360, 640),
      );
      final button = tester.getRect(
        find.widgetWithText(SecondaryButton, 'Retourner des articles'),
      );
      expect(button.bottom, lessThanOrEqualTo(640));
      expect(find.text('Retourner des articles').hitTestable(), findsOneWidget);
    });

    at('le moyen de paiement seul : le montant reçu n’est pas enregistré '
        '(A-09)', (tester) async {
      await pumpHistory(tester, SaleDetailPage(sale: historySales.first));
      expect(find.text('Paiement'), findsOneWidget);
      expect(find.text('Espèces'), findsOneWidget);
      expect(find.text('Espèces reçues'), findsNothing);
      expect(find.text('Rendu'), findsNothing);
    });

    at('paiement mixte : les deux parts', (tester) async {
      final mixed = historySale(
        13,
        11,
        42,
        9000,
        method: PaymentMethod.mixed,
        mobileMoney: 5400,
      );
      await pumpHistory(tester, SaleDetailPage(sale: mixed), sales: [mixed]);
      expect(find.text('Espèces'), findsOneWidget);
      expect(_amount(3600), findsOneWidget);
      expect(find.text('Mobile money'), findsOneWidget);
      expect(_amount(5400), findsOneWidget);
      expect(find.text('Paiement'), findsNothing);
    });

    at('paiement mixte sans la part mobile money : « Mixte »', (tester) async {
      final mixed = historySale(13, 11, 42, 9000, method: PaymentMethod.mixed);
      await pumpHistory(tester, SaleDetailPage(sale: mixed), sales: [mixed]);
      expect(find.text('Mixte'), findsOneWidget);
      expect(find.text('Mobile money'), findsNothing);
    });

    at('coût et marge : propriétaire seulement', (tester) async {
      await pumpHistory(tester, SaleDetailPage(sale: historySales.first));
      expect(find.text('Infos internes'), findsOneWidget);
      expect(_amount(7020), findsOneWidget);
      expect(
        find.text('+ ${formatAmount(Decimal.fromInt(1980))}'),
        findsOneWidget,
      );
      expect(find.text('Vendeur'), findsNothing);
    });

    at('caissier : ni marge ni retour, son nom', (tester) async {
      final own = historySales.first.copyWith(performedByMemberId: 'koffi');
      await pumpHistory(
        tester,
        SaleDetailPage(sale: own),
        sales: [own],
        isCashier: true,
      );
      expect(find.text('Infos internes'), findsNothing);
      expect(find.text('Retourner des articles'), findsNothing);
      expect(find.text('Koffi'), findsOneWidget);
    });

    at('caissier : la vente d’un autre reste fermée', (tester) async {
      final other = historySales.first.copyWith(performedByMemberId: 'awa');
      await pumpHistory(
        tester,
        SaleDetailPage(sale: other),
        sales: [other],
        isCashier: true,
      );
      expect(find.text('Accès réservé'), findsOneWidget);
      expect(_amount(4500), findsNothing);
    });
  });

  group('retour sur téléphone', () {
    final page = SaleReturnPage(sale: historySales.first);

    at('deux appuis au même instant : un seul récapitulatif, un seul retour', (
      tester,
    ) async {
      final gate = Completer<void>();
      final returns = await pumpHistory(
        tester,
        page,
        returns: FakeReturns(gate: gate),
      );
      await fillReturn(tester);
      pressTwice(tester, refundButton);
      await tester.pumpAndSettle();
      expect(find.text('Confirmer le retour'), findsOneWidget);
      await tap(tester, find.byType(Checkbox));
      pressTwice(
        tester,
        find.widgetWithText(PrimaryButton, 'Enregistrer le retour'),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      // Le second appui n'a pas fermé la page sous la feuille.
      expect(_step2, findsOneWidget);
      // Écriture en cours : ni second envoi, ni abandon.
      await tester.tap(find.text('Enregistrement…'));
      await tester.tap(find.byTooltip('Retour'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Confirmer le retour'), findsNothing);
      expect(_step2, findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Retour enregistré'), findsOneWidget);
      expect(returns.created, hasLength(1));
      expect(returns.created.single.refundAmount, Decimal.fromInt(1500));
    });

    at('un double appui du doigt sur « Rembourser » garde le récapitulatif', (
      tester,
    ) async {
      for (final (platform, delay) in [
        for (final platform in const [
          TargetPlatform.android,
          TargetPlatform.iOS,
        ])
          for (final delay in const [0, 5, 30, 80, 120, 200, 300, 450])
            (platform, delay),
      ]) {
        await pumpHistory(tester, page, platform: platform);
        await fillReturn(tester);
        final spot = tester.getCenter(refundButton);
        await tester.tapAt(spot);
        await tester.pump();
        await tester.pump(Duration(milliseconds: delay));
        await tester.tapAt(spot);
        await tester.pumpAndSettle();
        expect(
          find.text('Confirmer le retour'),
          findsOneWidget,
          reason: '$platform, $delay ms',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    at('plusieurs articles, chacun son état', (tester) async {
      final returns = await pumpHistory(tester, page);
      await tap(tester, find.byTooltip('Augmenter').at(0));
      await fillReturn(tester);
      await tester.drag(find.byType(ListView), const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Endommagé').first);
      expect(find.text('Ne sera pas remis en stock'), findsOneWidget);
      await tap(tester, find.textContaining('Rembourser'));
      expect(
        find.text('1 remis en stock, 1 non remis en stock'),
        findsOneWidget,
      );
      await tap(tester, find.byType(Checkbox));
      await tap(tester, find.text('Enregistrer le retour'));
      final saved = returns.created.single;
      expect(saved.refundAmount, Decimal.fromInt(6000));
      expect(saved.lines.map((l) => l.condition), [
        ItemCondition.damaged,
        ItemCondition.resellable,
      ]);
    });

    at('quitter un retour commencé demande confirmation', (tester) async {
      await pumpHistory(tester, page);
      await tap(tester, find.byTooltip('Augmenter').first);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Abandonner ce retour ?'), findsOneWidget);
      await tap(tester, find.text('Continuer le retour'));
      expect(_step1, findsOneWidget);
    });

    at('le commentaire du motif survit à un aller-retour', (tester) async {
      await pumpHistory(tester, page);
      await fillReturn(tester);
      await tester.ensureVisible(find.text('Autre'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Autre'));
      await tester.enterText(find.byType(TextField), 'Goût étrange');
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Retour'));
      await tap(tester, find.text('Continuer'));
      await tester.ensureVisible(find.byType(TextField));
      expect(find.text('Goût étrange'), findsOneWidget);
    });

    at('« Terminé » ignore l’appui qui suit l’enregistrement', (tester) async {
      await pumpHistory(tester, page);
      await fillReturn(tester);
      await tap(tester, refundButton);
      await tap(tester, find.byType(Checkbox));
      await tester.tap(find.text('Enregistrer le retour'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (find.text('Terminé').evaluate().isNotEmpty) break;
      }
      final guard = tester.widget<AbsorbPointer>(
        find
            .ancestor(
              of: find.text('Terminé'),
              matching: find.byType(AbsorbPointer),
            )
            .first,
      );
      expect(guard.absorbing, isTrue);
      await tester.pumpAndSettle();
    });

    for (final (name, size) in const [
      ('téléphone', Size(390, 844)),
      ('tablette', _tablet),
    ]) {
      at('caisse fermée, puis ouverte : le message laisse « Rembourser » '
          'libre, $name', (tester) async {
        final isTablet = size == _tablet;
        final returns = await pumpHistory(
          tester,
          isTablet ? const SalesHistoryPage() : page,
          size: size,
          isCashOpen: false,
        );
        if (isTablet) await tap(tester, find.text('Retourner des articles'));
        await fillReturn(tester);
        await confirmReturn(tester);
        expect(returns.created, isEmpty);
        await tap(tester, find.textContaining('Ouvrir avec'));
        expect(find.textContaining('Caisse ouverte'), findsOneWidget);
        final message = tester.getRect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          ),
        );
        expect(message.bottom, lessThan(tester.getRect(refundButton).top));
        await confirmReturn(tester);
        expect(returns.created, hasLength(1));
      });
    }

    at('remboursement Orange Money : aucune caisse demandée', (tester) async {
      final returns = await pumpHistory(tester, page, isCashOpen: false);
      await fillReturn(tester);
      await tester.ensureVisible(find.text('Orange Money'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Orange Money'));
      expect(find.text('Par Orange Money'), findsOneWidget);
      await confirmReturn(tester);
      expect(returns.created.single.refundMethod, RefundMethod.orangeMoney);
      expect(find.text('Remboursé, Orange Money'), findsOneWidget);
    });
  });

  group('tablette', () {
    at('la première vente est ouverte, puis celle qu’on touche', (
      tester,
    ) async {
      await pumpHistory(tester, const SalesHistoryPage(), size: _tablet);
      SaleDetailView detail() =>
          tester.widget<SaleDetailView>(find.byType(SaleDetailView));
      expect(detail().sale.id, 's13');
      await tap(tester, find.text('Vente n° 9'));
      expect(detail().sale.id, 's9');
      expect(
        tester
            .widgetList<SaleTile>(find.byType(SaleTile))
            .where((t) => t.isSelected)
            .map((t) => t.sale.id),
        ['s9'],
      );
    });

    at('retour complet dans le panneau, puis la vente', (tester) async {
      final returns = await pumpHistory(
        tester,
        const SalesHistoryPage(),
        size: _tablet,
      );
      await tap(tester, find.text('Retourner des articles'));
      expect(_step1, findsOneWidget);
      expect(find.byType(SaleDetailView), findsNothing);
      expect(find.byType(SaleTile), findsWidgets);
      await fillReturn(tester);
      await confirmReturn(tester);
      expect(returns.created, hasLength(1));
      await tap(tester, find.text('Terminé'));
      expect(find.byType(SaleDetailView), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Retour n° 2'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(SaleDetailView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Retour n° 2'), findsOneWidget);
    });

    at('toucher une autre vente ne jette pas un retour commencé', (
      tester,
    ) async {
      await pumpHistory(tester, const SalesHistoryPage(), size: _tablet);
      await tap(tester, find.text('Retourner des articles'));
      await tap(tester, find.byTooltip('Augmenter').at(1));
      await tap(tester, find.text('Vente n° 9'));
      expect(find.text('Abandonner ce retour ?'), findsOneWidget);
      await tap(tester, find.text('Continuer le retour'));
      expect(_step1, findsOneWidget);
      expect(
        tester
            .widgetList<QuantityStepper>(find.byType(QuantityStepper))
            .map((s) => s.quantity),
        [0, 1, 0, 0],
      );
      await tap(tester, find.text('Vente n° 9'));
      await tap(tester, find.text('Abandonner'));
      expect(
        tester.widget<SaleDetailView>(find.byType(SaleDetailView)).sale.id,
        's9',
      );
    });

    at('une autre vente ne remplace pas un retour en cours d’écriture', (
      tester,
    ) async {
      final gate = Completer<void>();
      final returns = await pumpHistory(
        tester,
        const SalesHistoryPage(),
        size: _tablet,
        returns: FakeReturns(gate: gate),
      );
      await tap(tester, find.text('Retourner des articles'));
      await fillReturn(tester);
      await tap(tester, refundButton);
      await tap(tester, find.byType(Checkbox));
      await tester.tap(find.text('Enregistrer le retour'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Vente n° 9'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SaleReturnView), findsOneWidget);
      expect(find.text('Abandonner ce retour ?'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Retour enregistré'), findsOneWidget);
      expect(returns.created, hasLength(1));
    });

    at('Retour d’Android : étape 1, puis la vente', (tester) async {
      await pumpHistory(tester, const SalesHistoryPage(), size: _tablet);
      await tap(tester, find.text('Retourner des articles'));
      await fillReturn(tester);
      expect(_step2, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_step1, findsOneWidget);
      await tap(tester, find.byTooltip('Diminuer').at(1));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SaleDetailView), findsOneWidget);
    });

    at('tablette tournée, puis fenêtre réduite : la saisie reste', (
      tester,
    ) async {
      await pumpHistory(tester, const SalesHistoryPage(), size: _tablet);
      await tap(tester, find.text('Retourner des articles'));
      await fillReturn(tester);
      for (final size in const [
        Size(684, 1024),
        Size(390, 1000),
        Size(760, 390),
        _tablet,
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size');
        expect(_step2, findsOneWidget, reason: '$size');
        expect(refundButton, findsOneWidget, reason: '$size');
        expect(
          tester.widget<PrimaryButton>(refundButton).onPressed,
          isNotNull,
          reason: '$size',
        );
      }
    });

    at('changer de période garde le retour commencé', (tester) async {
      await pumpHistory(tester, const SalesHistoryPage(), size: _tablet);
      await tap(tester, find.text('Retourner des articles'));
      await tap(tester, find.byTooltip('Augmenter').first);
      await tap(tester, find.text('Hier'));
      expect(_step1, findsOneWidget);
    });

    at('téléphone en paysage : la recherche prend la place du titre', (
      tester,
    ) async {
      await pumpHistory(
        tester,
        const SalesHistoryPage(),
        size: const Size(760, 390),
      );
      expect(find.byType(TextField), findsNothing);
      await tap(tester, find.byTooltip('Rechercher une vente'));
      await tester.enterText(find.byType(TextField), 'bissap');
      await tester.pumpAndSettle();
      expect(find.byType(SaleTile), findsOneWidget);
      await tap(tester, find.byTooltip('Fermer la recherche'));
      expect(find.text('Historique'), findsOneWidget);
      expect(find.byType(SaleTile), findsWidgets);
      expect(find.text('Vente n° 13'), findsWidgets);
    });
  });

  group('période', () {
    final today = DateTime(2026, 12, 27);

    Future<Future<DateTimeRange?>> open(WidgetTester tester) async {
      late Future<DateTimeRange?> result;
      await pumpHistory(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => result = showAppSheet<DateTimeRange>(
              context: context,
              builder: (_) => DateRangeFilterSheet(
                initialRange: DateTimeRange(start: today, end: today),
              ),
            ),
            child: const Text('ouvrir'),
          ),
        ),
      );
      await tap(tester, find.text('ouvrir'));
      return result;
    }

    at('deux jours touchés forment la période', (tester) async {
      final result = await open(tester);
      expect(find.text('Afficher le 27 déc.'), findsOneWidget);
      await tap(tester, find.text('3'));
      expect(find.text('Afficher le 3 déc.'), findsOneWidget);
      await tap(tester, find.text('9'));
      await tap(tester, find.text('Afficher du 3 au 9 déc.'));
      expect(
        await result,
        DateTimeRange(start: DateTime(2026, 12, 3), end: DateTime(2026, 12, 9)),
      );
    });

    at('un jour plus tôt recommence, un jour futur ne fait rien', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('9'));
      await tap(tester, find.text('3'));
      expect(find.text('Afficher le 3 déc.'), findsOneWidget);
      await tap(tester, find.text('28'));
      expect(find.text('Afficher le 3 déc.'), findsOneWidget);
    });

    at('période à cheval sur deux mois, 90 jours en arrière au plus', (
      tester,
    ) async {
      await open(tester);
      IconButton arrow(String tooltip) => tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip(tooltip),
          matching: find.byType(IconButton),
        ),
      );
      expect(arrow('Mois suivant').onPressed, isNull);
      await tap(tester, find.byTooltip('Mois précédent'));
      await tap(tester, find.text('28'));
      await tap(tester, find.byTooltip('Mois suivant'));
      await tap(tester, find.text('2'));
      expect(find.text('Afficher du 28 nov. au 2 déc.'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tap(tester, find.byTooltip('Mois précédent'));
      }
      expect(find.text('Septembre 2026'), findsOneWidget);
      expect(arrow('Mois précédent').onPressed, isNull);
      // 27 décembre moins 90 jours : 28 septembre.
      await tap(tester, find.text('27'));
      expect(find.text('Afficher du 28 nov. au 2 déc.'), findsOneWidget);
      await tap(tester, find.text('28'));
      expect(find.text('Afficher le 28 sept.'), findsOneWidget);
    });

    at('fermer ne change rien', (tester) async {
      final result = await open(tester);
      await tap(tester, find.text('Hier'));
      await tap(tester, find.byTooltip('Fermer'));
      expect(await result, isNull);
    });
  });
}
