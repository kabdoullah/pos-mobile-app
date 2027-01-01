import 'dart:async';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/subscription/domain/entities/subscription.dart';
import 'package:mobile/features/subscription/presentation/pages/subscription_page.dart';
import 'package:mobile/features/subscription/presentation/pages/subscription_payment_page.dart';
import 'package:mobile/features/subscription/presentation/widgets/plan_card.dart';

import 'settings_screens_harness.dart';

const _tall = Size(390, 1900);

/// Formules, de haut en bas : nom, touche (« ! » = touche principale).
List<(String, String?)> _cards(WidgetTester t) => [
  for (final card in t.widgetList<PlanCard>(find.byType(PlanCard)))
    (
      card.offer.name,
      card.actionLabel == null
          ? null
          : '${card.isHighlighted ? '!' : ''}${card.actionLabel}',
    ),
];

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  void testAtNoon(String name, Future<void> Function(WidgetTester t) body) =>
      testWidgets(
        name,
        (tester) => withClock(Clock.fixed(settingsNow), () => body(tester)),
      );

  Future<void> plans(
    WidgetTester t,
    MySubscription subscription, {
    FakeSubscriptions? server,
  }) => pumpSettings(
    t,
    Routes.subscription,
    subscription: subscription,
    subscriptions: server,
    size: _tall,
  );

  group('Mon abonnement : ordre et touches', () {
    MySubscription ended(SubscriptionStatus status, PaymentRequest? request) =>
        activePlan(PlanId.discovery, status: status, request: request);

    for (final (name, subscription, expected) in [
      (
        'Découverte',
        activePlan(PlanId.discovery),
        [
          ('Découverte', null),
          ('Starter', '!Passer à Starter'),
          ('Business', 'Passer à Business'),
        ],
      ),
      (
        'Starter',
        activePlan(PlanId.starter),
        [
          ('Starter', 'Renouveler Starter'),
          ('Business', '!Passer à Business'),
          ('Découverte', null),
        ],
      ),
      (
        'Business',
        activePlan(PlanId.business),
        [
          ('Business', '!Renouveler Business'),
          ('Starter', 'Choisir Starter'),
          ('Découverte', null),
        ],
      ),
      (
        'Business expirée : la renouveler d’abord',
        ended(
          SubscriptionStatus.expired,
          paymentRequest(status: PaymentRequestStatus.approved),
        ),
        [
          ('Business', '!Renouveler Business'),
          ('Starter', 'Choisir Starter'),
          ('Découverte', null),
        ],
      ),
      (
        'formule expirée inconnue : comme Découverte',
        ended(SubscriptionStatus.expired, null),
        [
          ('Découverte', null),
          ('Starter', '!Passer à Starter'),
          ('Business', 'Passer à Business'),
        ],
      ),
      (
        'demande Business refusée : la redemander d’abord',
        ended(
          SubscriptionStatus.rejected,
          paymentRequest(status: PaymentRequestStatus.rejected),
        ),
        [
          ('Découverte', null),
          ('Business', '!Choisir Business'),
          ('Starter', 'Choisir Starter'),
        ],
      ),
      (
        'renouvellement de Starter refusé : le redemander',
        activePlan(
          PlanId.starter,
          status: SubscriptionStatus.rejected,
          request: paymentRequest(
            plan: PlanId.starter,
            status: PaymentRequestStatus.rejected,
          ),
        ),
        [
          ('Starter', '!Renouveler Starter'),
          ('Business', 'Choisir Business'),
          ('Découverte', null),
        ],
      ),
      (
        'paiement en vérification : la formule en vigueur seule, sans touche',
        activePlan(
          PlanId.starter,
          status: SubscriptionStatus.pending,
          request: paymentRequest(),
        ),
        [('Starter', null)],
      ),
    ]) {
      testAtNoon(name, (t) async {
        await plans(t, subscription);
        expect(_cards(t), expected);
        // Une seule touche principale par écran, au plus.
        expect(
          find.byType(PrimaryButton).evaluate().length,
          lessThanOrEqualTo(1),
        );
      });
    }
  });

  testAtNoon('prix, durée et contenus : ceux du serveur, même changés', (
    t,
  ) async {
    final server = FakeSubscriptions(
      catalog: SubscriptionCatalog(
        freeHistoryDays: 30,
        payment: const PaymentInstructions(
          available: true,
          receiverPhone: '+2250700000000',
        ),
        plans: [
          PlanOffer(
            plan: PlanId.business,
            name: 'Business Pro',
            price: Decimal.fromInt(10500),
            durationMonths: 3,
            features: businessFeatures,
            highlights: const ['Une ligne du serveur'],
          ),
        ],
      ),
    );
    await plans(t, activePlan(PlanId.discovery), server: server);
    expect(find.text('Business Pro'), findsOneWidget);
    expect(
      find.text('${formatFcfa(Decimal.fromInt(10500))} / 3 mois'),
      findsOneWidget,
    );
    expect(find.text('Une ligne du serveur'), findsOneWidget);
    // Formule retirée de la vente : absente.
    expect(find.text('Starter'), findsNothing);
  });

  testAtNoon('lecteur d’écran : la touche est lue seule, sans la liste', (
    t,
  ) async {
    await pumpSettings(t, Routes.subscription);
    final action = find.bySemanticsLabel('Renouveler Business');
    expect(action, findsOneWidget);
    expect(
      t.getSemantics(action),
      isSemantics(isButton: true, hasTapAction: true),
    );
    // Sa zone est celle du bouton, pas celle de la carte.
    expect(t.getSemantics(action).rect.height, lessThan(64));
  });

  testAtNoon('chaque touche ouvre le paiement de sa formule', (t) async {
    for (final (action, title, price) in [
      ('Renouveler Business', 'Payer Business', '4 000'),
      ('Choisir Starter', 'Payer Starter', '2 000'),
    ]) {
      await pumpSettings(t, Routes.subscription);
      await tapText(t, action);
      expect(find.byType(SubscriptionPaymentPage), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      expect(
        find.textContaining(
          RegExp(price.replaceAll(' ', r'\s')),
          findRichText: true,
        ),
        findsWidgets,
      );
    }
  });

  testAtNoon('échéance : fin de la dernière période payée', (t) async {
    await plans(
      t,
      MySubscription(
        plan: PlanId.business,
        status: SubscriptionStatus.active,
        features: businessFeatures,
        expiresAt: DateTime(2027, 1, 14),
        paidUntil: DateTime(2027, 2, 14),
      ),
    );
    expect(
      find.text('Votre formule, payée jusqu’au 14 février 2027'),
      findsOneWidget,
    );
  });

  testAtNoon('refus : le motif du serveur est affiché', (t) async {
    await plans(
      t,
      activePlan(
        PlanId.discovery,
        status: SubscriptionStatus.rejected,
        request: paymentRequest(
          status: PaymentRequestStatus.rejected,
          reason: 'Montant incorrect',
        ),
      ),
    );
    expect(
      find.text('Montant incorrect. Vous pouvez envoyer une nouvelle demande.'),
      findsOneWidget,
    );
  });

  testAtNoon('paiement pas encore ouvert : aucune touche, et c’est dit', (
    t,
  ) async {
    await plans(
      t,
      activePlan(PlanId.discovery),
      server: FakeSubscriptions(catalog: serverCatalog(available: false)),
    );
    expect(find.text('Souscription bientôt disponible'), findsOneWidget);
    expect(_cards(t).map((c) => c.$2), everyElement(isNull));
  });

  testAtNoon('formules illisibles : message, puis « Réessayer »', (t) async {
    final server = FakeSubscriptions()..catalogError = ConnectionException();
    await plans(t, activePlan(PlanId.discovery), server: server);
    expect(find.text('Formules indisponibles'), findsOneWidget);
    server.catalogError = null;
    await tapText(t, 'Réessayer');
    expect(_cards(t), hasLength(3));
  });

  test('ligne des Paramètres', () {
    for (final (subscription, expected) in [
      (activePlan(PlanId.discovery), 'Découverte, gratuit'),
      (activePlan(PlanId.business), 'Business, actif'),
      (
        activePlan(PlanId.business, request: paymentRequest()),
        'Paiement en vérification',
      ),
      (
        activePlan(PlanId.discovery, status: SubscriptionStatus.expired),
        'Formule expirée',
      ),
      (
        activePlan(PlanId.discovery, status: SubscriptionStatus.rejected),
        'Demande refusée',
      ),
    ]) {
      expect(subscriptionSummary(subscription), expected);
    }
  });

  group('Payer', () {
    Future<void> pay(WidgetTester t, FakeSubscriptions server) => pumpSettings(
      t,
      Routes.subscriptionPayment,
      extra: PlanId.business,
      subscriptions: server,
    );
    final phone = find.byType(TextField).first;

    testAtNoon('demande complète : montant du serveur, puis « Demande '
        'envoyée » et retour', (t) async {
      final server = FakeSubscriptions();
      await pay(t, server);
      expect(find.text('Montant à envoyer, 1 mois'), findsOneWidget);
      await t.enterText(phone, '07 01 02 03 04');
      await t.enterText(find.byType(TextField).last, 'T-123');
      await tapText(t, 'Envoyer ma demande');

      final draft = server.drafts.single;
      expect(draft.plan, PlanId.business);
      expect(draft.amountFcfa, 4000);
      expect(draft.senderPhone, '+2250701020304');
      expect(draft.waveReference, 'T-123');
      expect(draft.paidOn, settingsNow);
      expect(find.text('Demande envoyée'), findsOneWidget);
      await tapText(t, 'Terminé');
      expect(find.byType(SubscriptionPaymentPage), findsNothing);
    });

    testAtNoon('référence facultative', (t) async {
      final server = FakeSubscriptions();
      await pay(t, server);
      await t.enterText(phone, '0701020304');
      await tapText(t, 'Envoyer ma demande');
      expect(server.drafts.single.waveReference, isNull);
    });

    testAtNoon('numéro invalide : rien n’est envoyé, l’erreur est à l’écran', (
      t,
    ) async {
      final server = FakeSubscriptions();
      await pay(t, server);
      await tapText(t, 'Envoyer ma demande');
      expect(server.drafts, isEmpty);
      final error = find.textContaining('Numéro Wave à 10 chiffres');
      expect(error.hitTestable(), findsOneWidget);

      // Dix chiffres, mais pas un mobile : Wave n'y existe pas.
      await t.enterText(phone, '0221020304');
      await t.pump();
      expect(error, findsNothing);
      await tapText(t, 'Envoyer ma demande');
      expect(server.drafts, isEmpty);
      expect(error.hitTestable(), findsOneWidget);
    });

    testAtNoon('double appui : une seule demande', (t) async {
      final gate = Completer<void>();
      final server = FakeSubscriptions()..gate = gate.future;
      await pay(t, server);
      await t.enterText(phone, '0701020304');
      await t.pump();
      final send = t.getCenter(find.text('Envoyer ma demande'));
      await t.tapAt(send);
      await t.tapAt(send);
      await settle(t);
      expect(find.text('Envoi…'), findsOneWidget);
      await t.tapAt(send);
      gate.complete();
      await settle(t);
      expect(server.drafts, hasLength(1));
      expect(find.text('Demande envoyée'), findsOneWidget);
    });

    testAtNoon('refus du serveur : dit à l’écran, saisie gardée', (t) async {
      final server = FakeSubscriptions()
        ..error = ApiException(
          statusCode: 409,
          code: 'WAVE_REFERENCE_ALREADY_USED',
          detail: 'Already used.',
        );
      await pay(t, server);
      await t.enterText(phone, '0701020304');
      await tapText(t, 'Envoyer ma demande');
      expect(
        find.textContaining('déjà été envoyée').hitTestable(),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextField, '0701020304'), findsOneWidget);
    });

    testAtNoon('paiement fermé entre-temps : pas de bouton d’envoi', (t) async {
      await pay(t, FakeSubscriptions(catalog: serverCatalog(available: false)));
      expect(find.text('Envoyer ma demande'), findsNothing);
      expect(find.text('Bientôt disponible'), findsOneWidget);
    });
  });
}
