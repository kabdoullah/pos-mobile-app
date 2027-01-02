import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/cash_register/presentation/pages/open_cash_session_page.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/pages/sale_checkout_page.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/providers/checkout_provider.dart';
import 'package:mobile/features/sales/presentation/providers/sales_providers.dart';
import 'package:mobile/features/sales/presentation/widgets/cart_item_tile.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_checkout_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';

import 'golden_harness.dart' show loadAppFonts;
import 'home_harness.dart' show openSession;
import 'sales_checkout_harness.dart';

const _portrait = Size(390, 844);
const _landscape = Size(844, 390);

Finder get _validate => find.widgetWithText(PrimaryButton, 'Valider la vente');

bool _canValidate(WidgetTester tester) =>
    tester.widget<PrimaryButton>(_validate).onPressed != null;

String _typed(WidgetTester tester) => tester
    .widget<TextField>(find.byType(TextField))
    .controller!
    .text
    .replaceAll('\u00A0', ' ');

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String amount) async {
  await tester.enterText(find.byType(TextField), amount);
  await tester.pumpAndSettle();
}

Future<void> _resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
}

/// « Vendre » réduit à un bouton qui ouvre la page Encaisser.
class _Shop extends StatelessWidget {
  const _Shop();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SaleCheckoutPage())),
      child: const Text('Ouvrir'),
    ),
  );
}

Widget _step(
  SaleStepLayout layout, {
  VoidCallback? onBack,
  ValueChanged<CompletedSale>? onCompleted,
}) => Scaffold(
  body: SaleCheckoutView(
    layout: layout,
    onBack: onBack ?? () {},
    onCompleted: onCompleted ?? (_) {},
  ),
);

void main() {
  setUpAll(() async {
    registerCheckoutFallbacks();
    await loadAppFonts();
    await initializeDateFormatting('fr_FR');
  });

  group('contenu', () {
    testWidgets('articles repliés, total, champ vide = montant exact', (
      tester,
    ) async {
      await pumpCheckout(tester, const SaleCheckoutPage());
      expect(find.text('Riz, huile, lait, eau'), findsOneWidget);
      expect(find.byType(CartItemTile), findsNothing);
      expect(find.text('Remise sur le total'), findsOneWidget);
      expect(find.byType(AmountBanner), findsNothing);
      expect(_canValidate(tester), isTrue);
    });

    testWidgets('monnaie à rendre, puis montant insuffisant', (tester) async {
      await pumpCheckout(tester, const SaleCheckoutPage());
      await _enter(tester, '10000');
      expect(_typed(tester), '10 000');
      final banner = tester.widget<AmountBanner>(find.byType(AmountBanner));
      expect(banner.label, 'À rendre au client');
      expect(banner.amount, d(1000));

      await _enter(tester, '9000');
      expect(find.byType(AmountBanner), findsNothing);
      expect(_canValidate(tester), isTrue);

      await _enter(tester, '5000');
      expect(
        find.text(
          'Il manque ${formatFcfa(d(4000))}. Ajoutez des espèces ou '
          'choisissez « Les deux ».',
        ),
        findsOneWidget,
      );
      expect(find.byType(AmountBanner), findsNothing);
      expect(_canValidate(tester), isFalse);
    });

    testWidgets('mobile money : l’opérateur d’abord, puis le SMS', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      await _tap(tester, 'Mobile money');
      expect(find.text('Quel opérateur ?'), findsOneWidget);
      expect(find.text('Avant de valider'), findsNothing);
      expect(_canValidate(tester), isFalse);
      // Bloqué aussi sans passer par le bouton.
      final submission = bench.container.read(saleSubmissionProvider.notifier);
      expect(await submission.submit(), isNull);
      verifyNever(bench.cash.getActiveSession);

      await _tap(tester, 'Wave');
      expect(bench.container.read(checkoutProvider).method, PaymentMethod.wave);
      expect(find.text('Avant de valider'), findsOneWidget);
      expect(_canValidate(tester), isTrue);
    });

    testWidgets('les deux : reste calculé, sans choix d’opérateur', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      await _tap(tester, 'Les deux');
      expect(_canValidate(tester), isFalse);
      await _enter(tester, '5000');
      var banner = tester.widget<AmountBanner>(find.byType(AmountBanner));
      expect(banner.label, 'Reste en mobile money');
      expect(banner.amount, d(4000));
      expect(find.text('Avant de valider'), findsOneWidget);
      expect(find.text('Wave'), findsNothing);
      expect(_canValidate(tester), isTrue);

      // Le total change : la part mobile money suit.
      bench.container
          .read(cartProvider.notifier)
          .setDiscount(Discount(type: DiscountType.amount, value: d(1000)));
      await tester.pumpAndSettle();
      banner = tester.widget<AmountBanner>(find.byType(AmountBanner));
      expect(banner.amount, d(3000));
      expect(_canValidate(tester), isTrue);

      await _enter(tester, '8500');
      expect(
        find.text('Dépasse le total de ${formatFcfa(d(500))}.'),
        findsOneWidget,
      );
      expect(find.byType(AmountBanner), findsNothing);
      expect(_canValidate(tester), isFalse);
    });

    testWidgets('les deux : panier changé pendant que l’étape est fermée', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const _Shop());
      bench.container.read(checkoutProvider.notifier)
        ..selectMethod(PaymentMethod.mixed)
        ..splitMixed(d(5000), d(9000));
      bench.container.read(cartProvider.notifier).updateQuantity('eau', 3);
      await _tap(tester, 'Ouvrir');
      expect(bench.container.read(checkoutProvider).mobileMoney, d(5000));
      expect(_canValidate(tester), isTrue);
    });

    testWidgets('remise posée : sous-total, remise modifiable, total', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      bench.container
          .read(cartProvider.notifier)
          .setDiscount(Discount(type: DiscountType.percentage, value: d(10)));
      await tester.pumpAndSettle();
      expect(find.text('Sous-total'), findsOneWidget);
      expect(find.text('−900\u00A0FCFA'), findsOneWidget);
      await _tap(tester, 'Remise sur le total');
      expect(find.byType(BottomSheet), findsOneWidget);
    });
  });

  group('« Modifier » les articles', () {
    testWidgets('quantité, retrait annulable, puis « Terminé »', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      final cart = bench.container.read(cartProvider.notifier);
      await _tap(tester, 'Modifier');
      expect(find.byType(CartItemTile), findsNWidgets(4));
      expect(find.text('1 × ${formatFcfa(d(4500))}'), findsOneWidget);

      await tester.tap(find.byTooltip('Augmenter').first);
      await tester.pumpAndSettle();
      expect(cart.quantityOf('Riz'), 2);

      await tester.tap(find.text('Retirer').first);
      await tester.pumpAndSettle();
      expect(cart.quantityOf('Riz'), 0);
      // Le message laisse « Valider la vente » libre.
      expect(_validate.hitTestable(), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(cart.quantityOf('Riz'), 2);
      expect(bench.container.read(cartProvider).items.first.productId, 'Riz');

      await _tap(tester, 'Terminé');
      expect(find.byType(CartItemTile), findsNothing);
    });

    testWidgets('remise sur une ligne', (tester) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      await _tap(tester, 'Modifier');
      await tester.tap(find.text('Remise sur la ligne').first);
      await tester.pumpAndSettle();
      await _tap(tester, 'Montant');
      await tester.enterText(find.byType(TextField).last, '500');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(bench.container.read(cartProvider).total, d(8500));
      expect(find.text('Remise sur la ligne : −500\u00A0FCFA'), findsOneWidget);
    });

    testWidgets('dernier article retiré : panier vide, retrait annulable', (
      tester,
    ) async {
      final bench = await pumpCheckout(
        tester,
        const SaleCheckoutPage(),
        cart: const [('Riz', 4500, 2)],
        stock: 2,
      );
      await _tap(tester, 'Modifier');
      expect(find.text('Stock maximum atteint'), findsOneWidget);
      await _tap(tester, 'Retirer');
      expect(find.text('Panier vide'), findsOneWidget);
      expect(find.text('Vider'), findsNothing);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(bench.container.read(cartProvider).unitCount, 2);
    });
  });

  group('valider', () {
    testWidgets('double appui : une vente et un seul onCompleted', (
      tester,
    ) async {
      final completed = <CompletedSale>[];
      final bench = await pumpCheckout(
        tester,
        _step(SaleStepLayout.page, onCompleted: completed.add),
      );
      final pending = Completer<Sale>();
      whenCreateSale(bench.createSale, () => pending.future);
      await _enter(tester, '10000');

      // Deux appuis avant que l'écran ait pu se redessiner, puis un autre.
      await tester.tap(_validate);
      await tester.tap(_validate);
      await tester.pump();
      await tester.tap(_validate, warnIfMissed: false);
      pending.complete(checkoutSale(9000));
      await tester.pumpAndSettle();

      expect(createdSales(bench.createSale), 1);
      expect(completed.single.change, d(1000));
      expect(completed.single.items, hasLength(4));
      expect(bench.container.read(cartProvider).isEmpty, isTrue);
    });

    testWidgets('confirmation à la même place, puis retour à Vendre', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const _Shop());
      whenCreateSale(bench.createSale, () async => checkoutSale(9000));
      await _tap(tester, 'Ouvrir');
      await _enter(tester, '10000');
      await tester.tap(_validate);
      await tester.pumpAndSettle();
      expect(find.byType(SaleCheckoutView), findsNothing);

      // Une rotation garde la confirmation.
      for (final size in [_landscape, _portrait]) {
        await _resize(tester, size);
        final view = tester.widget<SaleConfirmationView>(
          find.byType(SaleConfirmationView),
        );
        expect(view.completed.change, d(1000));
      }

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Ouvrir'), findsOneWidget);
      expect(bench.container.read(cartProvider).isEmpty, isTrue);
      expect(bench.container.read(checkoutProvider).cashReceived, isNull);
    });

    testWidgets('« Nouvelle vente » ferme la page', (tester) async {
      final bench = await pumpCheckout(tester, const _Shop());
      whenCreateSale(bench.createSale, () async => checkoutSale(9000));
      await _tap(tester, 'Ouvrir');
      await tester.tap(_validate);
      await tester.pumpAndSettle();
      tester
          .widget<SaleConfirmationView>(find.byType(SaleConfirmationView))
          .onNewSale();
      await tester.pumpAndSettle();
      expect(find.byType(SaleCheckoutPage), findsNothing);
    });

    testWidgets('retour pendant l’enregistrement : la confirmation reste', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const _Shop());
      final pending = Completer<Sale>();
      whenCreateSale(bench.createSale, () => pending.future);
      await _tap(tester, 'Ouvrir');
      await tester.tap(_validate);
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.tap(find.byTooltip('Retour'), warnIfMissed: false);
      await tester.tap(find.text('Vider'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SaleCheckoutPage), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);

      pending.complete(checkoutSale(9000));
      await tester.pumpAndSettle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });

    testWidgets('article retiré puis vente validée : plus d’« Annuler »', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const _Shop());
      final pending = Completer<Sale>();
      whenCreateSale(bench.createSale, () => pending.future);
      await _tap(tester, 'Ouvrir');
      await _tap(tester, 'Modifier');
      await tester.tap(find.text('Retirer').first);
      await tester.pumpAndSettle();
      final undo = tester
          .widget<SnackBarAction>(find.byType(SnackBarAction))
          .onPressed;

      await tester.tap(_validate);
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      // Même reçu trop tard, l'appui ne fait plus rien.
      undo();
      expect(bench.container.read(cartProvider).unitCount, 3);

      pending.complete(checkoutSale(4500));
      await tester.pumpAndSettle();
      undo();
      expect(find.byType(SnackBar), findsNothing);
      expect(bench.container.read(cartProvider).isEmpty, isTrue);
    });

    testWidgets('pendant l’enregistrement, rien ne se modifie', (tester) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      final pending = Completer<Sale>();
      whenCreateSale(bench.createSale, () => pending.future);
      await _enter(tester, '10000');
      await _tap(tester, 'Modifier');
      await tester.tap(_validate);
      await tester.pump();
      for (final target in [
        find.byTooltip('Augmenter').first,
        find.text('Retirer').first,
        find.text('Remise sur la ligne').first,
        find.text('Remise sur le total'),
        find.text('Mobile money'),
        find.text('Terminé'),
        find.text('Vider'),
      ]) {
        await tester.tap(target, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(find.byType(TextField), warnIfMissed: false);
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isFalse,
      );
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(bench.container.read(cartProvider).unitCount, 4);
      final draft = bench.container.read(checkoutProvider);
      expect(draft.cashReceived, d(10000));
      expect(draft.isPickingOperator, isFalse);

      pending.complete(checkoutSale(9000));
      await tester.pumpAndSettle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });

    testWidgets('échec de l’enregistrement : dit, et tout est gardé', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      whenCreateSale(bench.createSale, () => Future.error(StateError('base')));
      await _enter(tester, '10000');
      await tester.tap(_validate);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(bench.container.read(cartProvider).unitCount, 4);
      expect(_typed(tester), '10 000');
      expect(_canValidate(tester), isTrue);
    });
  });

  group('caisse fermée à la validation', () {
    testWidgets('« Plus tard » : rien d’enregistré, tout est gardé', (
      tester,
    ) async {
      final bench = await pumpCheckout(
        tester,
        const SaleCheckoutPage(),
        registerOpen: false,
      );
      await _enter(tester, '10000');
      await tester.tap(_validate);
      await tester.pumpAndSettle();
      expect(find.text('Ouvrez la caisse pour encaisser'), findsOneWidget);
      await _tap(tester, 'Plus tard');

      expect(find.byType(OpenCashSessionPage), findsNothing);
      verifyZeroInteractions(bench.createSale);
      expect(bench.container.read(cartProvider).unitCount, 4);
      expect(_typed(tester), '10 000');
      expect(_canValidate(tester), isTrue);
    });

    testWidgets('« Ouvrir la caisse », puis le commerçant valide de nouveau', (
      tester,
    ) async {
      final bench = await pumpCheckout(
        tester,
        const SaleCheckoutPage(),
        registerOpen: false,
      );
      whenCreateSale(bench.createSale, () async => checkoutSale(9000));
      await _enter(tester, '10000');
      await tester.tap(_validate);
      await tester.pumpAndSettle();
      await _tap(tester, 'Ouvrir la caisse');
      expect(find.byType(OpenCashSessionPage), findsOneWidget);

      when(bench.cash.getActiveSession).thenAnswer((_) async => openSession);
      Navigator.of(tester.element(find.byType(OpenCashSessionPage))).pop(true);
      await tester.pumpAndSettle();
      verifyZeroInteractions(bench.createSale);
      expect(_typed(tester), '10 000');

      await tester.tap(_validate);
      await tester.pumpAndSettle();
      expect(createdSales(bench.createSale), 1);
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });
  });

  group('rotation et clavier', () {
    // Taille, bords, clavier : iPhone, Android courant, petit Android.
    for (final (size, safeArea, keyboard) in const [
      (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34), 291.0),
      (Size(360, 800), EdgeInsets.only(top: 24, bottom: 24), 280.0),
      (Size(360, 640), EdgeInsets.only(top: 24), 240.0),
    ]) {
      testWidgets('clavier ouvert, $size : monnaie ou manque se lisent sans '
          'défiler', (tester) async {
        await pumpCheckout(
          tester,
          const SaleCheckoutPage(),
          size: size,
          safeArea: safeArea,
        );
        addTearDown(tester.view.resetViewInsets);
        await tester.tap(find.byType(TextField));
        await tester.pump();
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();

        void expectVisible(Finder finder) {
          final rect = tester.getRect(finder);
          expect(rect.bottom, lessThan(tester.getRect(_validate).top));
          expect(
            rect.top,
            greaterThan(tester.getRect(find.text('Encaisser')).bottom),
          );
        }

        await _enter(tester, '5000');
        expectVisible(find.textContaining('Il manque'));
        expectVisible(find.byType(EditableText));
        await _enter(tester, '10000');
        expectVisible(find.byType(AmountBanner));
        expectVisible(find.byType(EditableText));

        FocusManager.instance.primaryFocus?.unfocus();
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        await _tap(tester, 'Les deux');
        await tester.tap(find.byType(TextField));
        await tester.pump();
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        await _enter(tester, '6000');
        expectVisible(find.byType(AmountBanner));
        expectVisible(find.byType(EditableText));
      });
    }

    testWidgets('à mi-saisie : montant, curseur et clavier gardés', (
      tester,
    ) async {
      final bench = await pumpCheckout(tester, const SaleCheckoutPage());
      await _enter(tester, '10000');
      final field = tester.state(find.byType(AppTextField));
      for (final size in [_landscape, _portrait]) {
        await _resize(tester, size);
        expect(tester.state(find.byType(AppTextField)), same(field));
        expect(_typed(tester), '10 000');
        expect(
          tester
              .state<EditableTextState>(find.byType(EditableText))
              .widget
              .focusNode
              .hasFocus,
          isTrue,
        );
      }
      expect(bench.container.read(checkoutProvider).cashReceived, d(10000));

      // Une saisie refusée reste lisible elle aussi.
      await _enter(tester, '5000,5');
      await _resize(tester, _landscape);
      expect(_typed(tester), '5000,5');
      expect(tester.takeException(), isNull);
    });

    testWidgets('le mode et l’attente d’opérateur survivent', (tester) async {
      await pumpCheckout(tester, const SaleCheckoutPage());
      await _tap(tester, 'Mobile money');
      await _resize(tester, _landscape);
      expect(find.text('Quel opérateur ?'), findsOneWidget);
      expect(_canValidate(tester), isFalse);
      // Autre vue du même brouillon : page puis panneau.
      await _tap(tester, 'MTN');
      await _resize(tester, _portrait);
      expect(find.text('Avant de valider'), findsOneWidget);
    });

    for (final size in const [_landscape, Size(640, 360), Size(320, 568)]) {
      testWidgets('clavier ouvert, $size : champ et bouton atteignables', (
        tester,
      ) async {
        await pumpCheckout(tester, const SaleCheckoutPage(), size: size);
        await tester.ensureVisible(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byType(TextField));
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final field = tester.getRect(find.byType(EditableText));
        expect(field.top, greaterThanOrEqualTo(0));
        expect(field.bottom, lessThanOrEqualTo(size.height - 230));
        await _enter(tester, '10000');
        await tester.ensureVisible(_validate);
        await tester.pumpAndSettle();
        expect(_validate.hitTestable(), findsOneWidget);
        expect(_typed(tester), '10 000');
      });
    }
  });

  group('« Vider » et retour', () {
    testWidgets('confirmé : panier vidé, puis retour', (tester) async {
      final bench = await pumpCheckout(tester, const _Shop());
      await _tap(tester, 'Ouvrir');
      await _tap(tester, 'Vider');
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Vider le panier'),
        ),
      );
      await tester.pumpAndSettle();
      expect(bench.container.read(cartProvider).isEmpty, isTrue);
      expect(find.byType(SaleCheckoutPage), findsNothing);
    });

    testWidgets('panneau : « ‹ Panier » rappelle, sans « Vider »', (
      tester,
    ) async {
      var back = 0;
      await pumpCheckout(
        tester,
        _step(SaleStepLayout.panel, onBack: () => back++),
        size: const Size(336, 820),
      );
      expect(find.text('Vider'), findsNothing);
      await _tap(tester, 'Panier');
      expect(back, 1);
    });

    testWidgets('iPhone : « ‹ Vendre » et titre centré', (tester) async {
      await pumpCheckout(tester, const _Shop(), platform: TargetPlatform.iOS);
      await _tap(tester, 'Ouvrir');
      expect(tester.getCenter(find.text('Encaisser')).dx, closeTo(195, 1));
      await _tap(tester, 'Vendre');
      expect(find.byType(SaleCheckoutPage), findsNothing);
    });
  });

  group('rien ne dépasse', () {
    const longCart = [
      ('Riz parfumé long grain qualité supérieure sac de 25 kg', 1850000, 12),
      ('Huile végétale raffinée bidon 5 L', 7250, 3),
    ];
    for (final (layout, size) in const [
      (SaleStepLayout.page, Size(320, 568)),
      (SaleStepLayout.compact, Size(600, 320)),
      (SaleStepLayout.compact, Size(844, 390)),
      (SaleStepLayout.panel, Size(336, 700)),
    ]) {
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$layout $size, $platform, texte × $scale', (
            tester,
          ) async {
            final bench = await pumpCheckout(
              tester,
              _step(layout),
              size: size,
              platform: platform,
              textScale: scale,
              dark: true,
              cart: longCart,
              stock: 12,
            );
            expect(tester.takeException(), isNull);
            bench.container
                .read(cartProvider.notifier)
                .setDiscount(
                  Discount(type: DiscountType.amount, value: d(1250000)),
                );
            await tester.pumpAndSettle();
            await _tap(tester, 'Modifier');
            for (final mode in ['Mobile money', 'Les deux', 'Espèces']) {
              await _tap(tester, mode);
              if (mode == 'Mobile money') {
                await _tap(tester, 'Orange Money');
              } else {
                await tester.ensureVisible(find.byType(TextField));
                await _enter(tester, '10000');
              }
              expect(tester.takeException(), isNull, reason: mode);
            }
            bench.container.read(cartProvider.notifier).clear();
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'panier vide');
          });
        }
      }
    }
  });
}
