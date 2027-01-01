import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/features/auth/domain/entities/account_email.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/pin_failure.dart';
import 'package:mobile/features/auth/presentation/widgets/pin_numpad.dart';
import 'package:mobile/features/settings/presentation/pages/account_page.dart';
import 'package:mobile/features/settings/presentation/pages/change_pin_page.dart';
import 'package:mobile/features/settings/presentation/pages/receipt_settings_page.dart';

import 'settings_screens_harness.dart';
import 'team_screens_harness.dart' show FakeDevices, enterPassword;

Future<void> _type(WidgetTester t, String digits) async {
  for (final digit in digits.split('')) {
    await t.tap(find.bySemanticsLabel(digit).last);
    await t.pump(const Duration(milliseconds: 250));
  }
  await settle(t);
}

/// Bouton Retour d'Android.
Future<void> _systemBack(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await settle(t);
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  void testAtNoon(String name, Future<void> Function(WidgetTester t) body) =>
      testWidgets(
        name,
        (tester) => withClock(Clock.fixed(settingsNow), () => body(tester)),
      );

  group('Reçus', () {
    testAtNoon('l’aperçu suit la saisie ; enregistrer garde le reste de la '
        'boutique', (t) async {
      final store = SettingsStoreConfig();
      await pumpSettings(t, Routes.receiptSettings, store: store);
      expect(find.text('Reçu n° 13, 27/12/2026 11:42'), findsOneWidget);
      expect(find.textContaining('Riz parfumé'), findsOneWidget);

      await t.enterText(find.byType(TextField), 'Ouvert 7j/7');
      await t.pump();
      // Dans le champ et sur le ticket.
      expect(find.text('Ouvert 7j/7'), findsNWidgets(2));

      await tapText(t, 'Enregistrer');
      expect(store.saved.single.receiptFooterText, 'Ouvert 7j/7');
      expect(store.saved.single.phone, settingsStore.phone);
      expect(find.byType(ReceiptSettingsPage), findsNothing);
    });

    testAtNoon('aucune vente sur ce téléphone : pas de vente inventée', (
      t,
    ) async {
      await pumpSettings(t, Routes.receiptSettings, hasReceipt: false);
      expect(find.text('Vos articles et le total'), findsOneWidget);
      expect(find.textContaining('Reçu n°'), findsNothing);
      expect(find.text('Total'), findsNothing);
    });

    testAtNoon('pied de page vidé : retiré', (t) async {
      final store = SettingsStoreConfig();
      await pumpSettings(t, Routes.receiptSettings, store: store);
      await t.enterText(find.byType(TextField), '  ');
      await tapText(t, 'Enregistrer');
      expect(store.saved.single.receiptFooterText, isNull);
    });

    testAtNoon('hors ligne : rien n’est envoyé, la saisie reste', (t) async {
      final store = SettingsStoreConfig();
      await pumpSettings(
        t,
        Routes.receiptSettings,
        store: store,
        isOnline: false,
      );
      await t.enterText(find.byType(TextField), 'Ouvert 7j/7');
      await tapText(t, 'Enregistrer');
      expect(store.saved, isEmpty);
      expect(find.widgetWithText(TextField, 'Ouvert 7j/7'), findsOneWidget);
    });

    testAtNoon('échec : dit, saisie gardée, nouvel essai possible', (t) async {
      final store = SettingsStoreConfig()..error = ConnectionException();
      await pumpSettings(t, Routes.receiptSettings, store: store);
      await t.enterText(find.byType(TextField), 'Ouvert 7j/7');
      await tapText(t, 'Enregistrer');
      expect(find.text('Enregistrement impossible'), findsOneWidget);
      await tapText(t, 'Enregistrer');
      expect(store.saved, hasLength(1));
    });

    testAtNoon('double appui : un seul enregistrement', (t) async {
      final gate = Completer<void>();
      final store = SettingsStoreConfig()..gate = gate.future;
      await pumpSettings(t, Routes.receiptSettings, store: store);
      await t.enterText(find.byType(TextField), 'Ouvert 7j/7');
      await t.pump();
      final save = t.getCenter(find.text('Enregistrer'));
      await t.tapAt(save);
      await t.tapAt(save);
      await settle(t);
      await t.tapAt(save);
      gate.complete();
      await settle(t);
      expect(store.saved, hasLength(1));
      expect(find.text('page ${Routes.settings}'), findsNothing);
    });
  });

  group('retour avec une saisie non enregistrée', () {
    for (final (name, route) in [
      ('Mon magasin', Routes.storeSettings),
      ('Reçus', Routes.receiptSettings),
      ('Mon compte', Routes.account),
    ]) {
      testAtNoon('$name : confirmé si elle a changé, sinon non', (t) async {
        final router = await pumpSettings(t, route);
        await _systemBack(t);
        expect(router.state.uri.path, Routes.settings);

        unawaited(router.push(route));
        await settle(t);
        await t.enterText(find.byType(TextField).first, 'Autre chose');
        await t.pump();
        await _systemBack(t);
        expect(find.text('Abandonner ces changements ?'), findsOneWidget);
        await tapText(t, 'Continuer la saisie');
        expect(find.widgetWithText(TextField, 'Autre chose'), findsOneWidget);

        await _systemBack(t);
        await tapText(t, 'Abandonner');
        expect(router.state.uri.path, Routes.settings);
      });
    }
  });

  group('Mon magasin', () {
    testAtNoon('informations fiscales toujours visibles ; TVA enregistrée', (
      t,
    ) async {
      final store = SettingsStoreConfig();
      await pumpSettings(t, Routes.storeSettings, store: store);
      expect(find.text('Informations fiscales'), findsOneWidget);
      await tapText(t, 'Assujetti à la TVA');
      await tapText(t, 'Enregistrer');
      expect(store.saved.single.isSubjectToVat, isTrue);
      expect(store.saved.single.receiptFooterText, 'Merci de votre visite !');
    });

    testAtNoon('nom vidé : refusé', (t) async {
      final store = SettingsStoreConfig();
      await pumpSettings(t, Routes.storeSettings, store: store);
      await t.enterText(find.byType(TextField).first, ' ');
      await tapText(t, 'Enregistrer');
      expect(store.saved, isEmpty);
    });

    testAtNoon('tablette : enregistré sur place, sans fermer', (t) async {
      final store = SettingsStoreConfig();
      await pumpSettings(
        t,
        Routes.settings,
        store: store,
        size: const Size(1180, 820),
      );
      await tapText(t, 'Mon magasin');
      await t.enterText(find.byType(TextField).first, 'Chez Awa');
      await tapText(t, 'Enregistrer');
      expect(store.saved.single.name, 'Chez Awa');
      expect(find.text('Magasin enregistré'), findsOneWidget);
      // Plus rien à perdre : on change de réglage sans question.
      await tapText(t, 'Synchronisation');
      expect(find.text('Tout est envoyé'), findsOneWidget);
    });
  });

  group('Mon compte', () {
    testAtNoon('nom du vendeur : phrase du reçu à jour, puis enregistré', (
      t,
    ) async {
      final seller = SettingsSeller();
      await pumpSettings(t, Routes.account, seller: seller);
      await t.enterText(find.byType(TextField), 'Awa K.');
      await t.pump();
      expect(find.textContaining('« Vendeur : Awa K. »'), findsOneWidget);
      await tapText(t, 'Enregistrer');
      expect(seller.saved, ['Awa K.']);
      expect(find.byType(AccountPage), findsNothing);
    });

    testAtNoon('e-mail non confirmé : « Renvoyer » renvoie, la ligne corrige', (
      t,
    ) async {
      final email = SettingsEmail();
      await pumpSettings(t, Routes.account, email: email);
      expect(find.textContaining('Non confirmée'), findsOneWidget);
      await tapText(t, 'Renvoyer');
      expect(email.resends, 1);
      expect(
        find.textContaining('Lien envoyé à boutique@gmail.com'),
        findsOneWidget,
      );

      await tapText(t, 'Adresse e-mail');
      expect(find.text('Corriger mon e-mail'), findsOneWidget);
      expect(
        find.widgetWithText(TextField, 'boutique@gmail.com'),
        findsOneWidget,
      );
      expect(email.resends, 1);
    });

    testAtNoon('trop de renvois : message traduit', (t) async {
      final email = SettingsEmail()
        ..resendError = ApiException(
          statusCode: 429,
          code: 'RATE_LIMITED',
          detail: 'Too many requests. Try again later.',
        );
      await pumpSettings(t, Routes.account, email: email);
      await tapText(t, 'Renvoyer');
      expect(find.textContaining('Trop de tentatives'), findsOneWidget);
    });

    testAtNoon('e-mail confirmé : rien à faire ; absent : l’ajouter', (
      t,
    ) async {
      await pumpSettings(
        t,
        Routes.account,
        email: SettingsEmail(
          const AccountEmail(email: 'awa@example.com', isVerified: true),
        ),
      );
      expect(find.textContaining('Confirmée'), findsOneWidget);
      expect(find.text('Renvoyer'), findsNothing);
      await tapText(t, 'Adresse e-mail');
      expect(find.text('Corriger mon e-mail'), findsNothing);

      await pumpSettings(
        t,
        Routes.account,
        email: SettingsEmail(
          const AccountEmail(email: null, isVerified: false),
        ),
      );
      await tapText(t, 'Ajouter');
      expect(find.text('Ajouter un e-mail'), findsOneWidget);
    });
  });

  testAtNoon(
    'téléphone couché, clavier ouvert : le champ est entier ; un appui '
    'à côté rend le bouton',
    (t) async {
      addTearDown(t.view.resetViewInsets);
      await pumpSettings(t, Routes.storeSettings, size: const Size(844, 390));
      final save = find.text('Enregistrer');
      expect(save.hitTestable(), findsOneWidget);

      final name = find.byType(TextField).first;
      await t.tap(name);
      t.view.viewInsets = const FakeViewPadding(bottom: 220);
      await settle(t);
      expect(save, findsNothing);
      expect(t.getRect(name).bottom, lessThanOrEqualTo(390 - 220));
      expect(t.getRect(name).top, greaterThanOrEqualTo(56));

      await t.tap(find.text('Mon magasin'));
      await t.pump();
      expect(t.testTextInput.isVisible, isFalse);
      t.view.viewInsets = FakeViewPadding.zero;
      await settle(t);
      expect(save.hitTestable(), findsOneWidget);
    },
  );

  testAtNoon(
    'lecteur d’écran : après « Continuer la saisie », le bouton est lu '
    'là où il est dessiné',
    (t) async {
      addTearDown(t.view.resetViewInsets);
      await pumpSettings(t, Routes.storeSettings);
      await t.enterText(find.byType(TextField).first, 'Autre nom');
      t.view.viewInsets = const FakeViewPadding(bottom: 330);
      await settle(t);
      await _systemBack(t);
      t.view.viewInsets = FakeViewPadding.zero;
      await settle(t);
      await tapText(t, 'Continuer la saisie');

      var read = Rect.zero;
      SemanticsNode? node = t.getSemantics(find.text('Enregistrer'));
      read = node.rect;
      for (; node != null; node = node.parent) {
        if (node.transform case final transform?) {
          read = MatrixUtils.transformRect(transform, read);
        }
      }
      final drawn = t.getRect(find.text('Enregistrer'));
      expect(read.contains(drawn.center), isTrue, reason: '$read / $drawn');
    },
  );

  group('Modifier le PIN', () {
    testAtNoon('mot de passe, nouveau code deux fois, enregistré', (t) async {
      final auth = SettingsAuth(settingsOwner);
      final devices = FakeDevices();
      await pumpSettings(t, Routes.account, auth: auth, devices: devices);
      await tapText(t, 'Modifier le PIN');
      expect(find.byType(ChangePinPage), findsNothing);
      await enterPassword(t);
      expect(find.text('Nouveau code PIN'), findsOneWidget);

      await _type(t, '482915');
      expect(find.text('Confirmez le nouveau code'), findsOneWidget);
      await _type(t, '482915');
      expect(auth.savedPins, ['482915']);
      expect(devices.stepUps, 1);
      expect(find.text('Code PIN modifié'), findsOneWidget);
      expect(find.byType(AccountPage), findsOneWidget);
    });

    testAtNoon('sans mot de passe : l’écran du code ne s’ouvre pas', (t) async {
      final auth = SettingsAuth(settingsOwner);
      await pumpSettings(t, Routes.account, auth: auth);
      await tapText(t, 'Modifier le PIN');
      await t.tap(find.byTooltip('Fermer').last);
      await settle(t);
      expect(find.byType(ChangePinPage), findsNothing);
      expect(auth.savedPins, isEmpty);
    });

    testAtNoon('hors ligne : refusé avant le mot de passe', (t) async {
      await pumpSettings(t, Routes.account, isOnline: false);
      await tapText(t, 'Modifier le PIN');
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(ChangePinPage), findsNothing);
    });

    testAtNoon('code trop simple ou codes différents : on recommence, rien '
        'n’est envoyé', (t) async {
      final auth = SettingsAuth(settingsOwner);
      await pumpSettings(t, Routes.changePin, auth: auth);
      await _type(t, '111111');
      expect(find.text('Nouveau code PIN'), findsOneWidget);

      await _type(t, '482915');
      await _type(t, '482916');
      expect(find.textContaining('différents'), findsOneWidget);
      expect(find.text('Nouveau code PIN'), findsOneWidget);
      expect(auth.savedPins, isEmpty);
    });

    testAtNoon('échec du réseau : dit que l’ancien code reste valable', (
      t,
    ) async {
      final auth = SettingsAuth(settingsOwner)
        ..pinErrors.add('Pas de connexion internet.');
      await pumpSettings(t, Routes.changePin, auth: auth);
      await _type(t, '482915');
      await _type(t, '482915');
      expect(find.textContaining('l’ancien reste valable'), findsOneWidget);
      expect(find.byType(ChangePinPage), findsOneWidget);
      await _type(t, '482915');
      await _type(t, '482915');
      expect(auth.savedPins, ['482915']);
    });

    testAtNoon('mot de passe trop ancien : redemandé, puis enregistré', (
      t,
    ) async {
      final auth = SettingsAuth(settingsOwner)..pinErrors.add(stepUpExpired());
      await pumpSettings(t, Routes.changePin, auth: auth);
      await _type(t, '482915');
      await _type(t, '482915');
      await enterPassword(t);
      expect(auth.savedPins, ['482915']);
    });

    testAtNoon('refusé par le serveur comme trop simple : motif affiché', (
      t,
    ) async {
      final auth = SettingsAuth(settingsOwner)
        ..pinErrors.add(const PinTooWeak(null));
      await pumpSettings(t, Routes.changePin, auth: auth);
      await _type(t, '482915');
      await _type(t, '482915');
      expect(find.text('Nouveau code PIN'), findsOneWidget);
      expect(auth.savedPins, isEmpty);
    });

    testAtNoon('retour : à la confirmation, au premier code ; ensuite, à '
        'Mon compte', (t) async {
      final router = await pumpSettings(t, Routes.changePin);
      await _type(t, '482915');
      await _systemBack(t);
      expect(find.text('Nouveau code PIN'), findsOneWidget);
      await _systemBack(t);
      expect(router.state.uri.path, Routes.settings);
    });

    testAtNoon('enregistrement en cours : ni retour, ni second envoi', (
      t,
    ) async {
      final gate = Completer<void>();
      final auth = SettingsAuth(settingsOwner)..pinGate = gate.future;
      await pumpSettings(t, Routes.changePin, auth: auth);
      await _type(t, '482915');
      await _type(t, '482915');
      await _systemBack(t);
      // Effacer puis retaper relancerait l'envoi.
      await t.tap(find.bySemanticsLabel('Effacer'), warnIfMissed: false);
      await t.pump();
      expect(t.widget<PinDots>(find.byType(PinDots)).filledCount, 6);
      await _type(t, '5');
      expect(find.byType(ChangePinPage), findsOneWidget);
      gate.complete();
      await settle(t);
      expect(auth.savedPins, ['482915']);
    });

    testAtNoon('réservé au propriétaire qui a déjà un code à 6 chiffres', (
      t,
    ) async {
      for (final member in [
        null,
        const Member(
          id: 'awa',
          displayName: 'Awa',
          role: 'owner',
          credentialVersion: 0,
          pinSet: false,
        ),
      ]) {
        await pumpSettings(t, Routes.account, member: member);
        expect(find.text('Modifier le PIN'), findsNothing);
      }
    });
  });
}
