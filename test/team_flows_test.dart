import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/icons/app_icons.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/activity/domain/entities/activity_item.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/sales/presentation/widgets/late_tap_guard.dart';
import 'package:mobile/features/subscription/presentation/widgets/upgrade_sheet.dart';

import 'cash_harness.dart' show cashierPermissions, pressTwice;
import 'permission_fixtures.dart';
import 'team_screens_harness.dart';

const _team = Routes.team;
const _koffi = '${Routes.teamMember}?id=koffi';
const _code = '4827 1936';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  void test(String name, Future<void> Function(WidgetTester t) body) =>
      testWidgets(name, (t) => withClock(Clock.fixed(teamNow), () => body(t)));

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String text) => tap(t, find.text(text));

  /// Formulaire d'ajout rempli.
  Future<void> fillAdd(WidgetTester t) async {
    await tapText(t, 'Ajouter un employé');
    await t.enterText(find.byType(TextField), 'Mariam');
    await t.pumpAndSettle();
  }

  Finder primary(String label) => find.widgetWithText(PrimaryButton, label);

  /// Attend la fin de la garde contre les appuis en retard.
  Future<void> waitGuard(WidgetTester t) async {
    await t.pump(LateTapGuard.delay);
    await t.pumpAndSettle();
  }

  group('ajout d’un employé', () {
    test('mot de passe, puis le code, montré une seule fois', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _team, members: members);
      await fillAdd(t);
      await tapText(t, 'Gérant');
      await tapAndOpen(t, 'Ajouter');
      expect(members.writes, isEmpty, reason: 'rien avant le mot de passe');
      await enterPassword(t);

      expect(members.writes, ['create Mariam manager']);
      expect(find.text(_code), findsOneWidget);
      // Ni le retour du téléphone ni un appui à côté ne ferment le code.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tapAt(const Offset(200, 20));
      await t.pumpAndSettle();
      expect(find.text(_code), findsOneWidget);

      await waitGuard(t);
      await tapText(t, 'C’est noté');
      expect(find.text(_code), findsNothing);
      // La fiche du nouveau membre ne le montre pas non plus.
      await tap(t, find.text('Mariam').last);
      expect(find.text('En attente d’activation'), findsOneWidget);
      expect(find.text(_code), findsNothing);
    });

    test('deux appuis sur « Ajouter » : un seul employé', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _team, members: members);
      await fillAdd(t);
      pressTwice(t, primary('Ajouter'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Confirmez avec votre mot de passe'), findsOneWidget);
      await enterPassword(t);
      expect(members.writes, ['create Mariam cashier']);
    });

    test('mot de passe refusé : rien créé, le formulaire reste', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _team, members: members);
      await fillAdd(t);
      await tapAndOpen(t, 'Ajouter');
      await t.enterText(find.byType(TextField).last, 'mauvais');
      await t.pump();
      await t.tap(find.text('Confirmer'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      await t.tap(find.byIcon(AppIcons.x).last);
      await t.pumpAndSettle();
      expect(find.text('Mariam'), findsWidgets);
      expect(primary('Ajouter'), findsOneWidget);
      expect(members.writes, isEmpty);
    });

    test('feuille tirée vers le bas pendant la création : le code est montré '
        'quand même', (t) async {
      final gate = Completer<void>();
      final members = FakeMembers()..gate = gate.future;
      await pumpTeam(t, _team, members: members);
      await fillAdd(t);
      await tapAndOpen(t, 'Ajouter');
      await t.enterText(find.byType(TextField).last, 'secret123');
      await t.pump();
      await t.tap(find.text('Confirmer'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(members.writes, hasLength(1));

      await t.fling(
        find.text('Ajouter un employé').last,
        const Offset(0, 500),
        2000,
      );
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Rôle'), findsNothing);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.text(_code), findsOneWidget);
    });

    test('hors ligne : refusé avant le formulaire', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _team, members: members, isOnline: false);
      await tapText(t, 'Ajouter un employé');
      expect(find.text('Rôle'), findsNothing);
      expect(members.writes, isEmpty);
    });

    test('formule Découverte : la formule Business est proposée', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _team, members: members, isFreePlan: true);
      await tapText(t, 'Ajouter un employé');
      expect(find.text('Rôle'), findsNothing);
      expect(find.byType(UpgradeSheet), findsOneWidget);
    });
  });

  group('vrais doubles appuis : la feuille suivante reste ouverte', () {
    /// Deux appuis au même endroit, séparés de [delay] ms.
    Future<void> doubleTap(WidgetTester t, Finder finder, int delay) async {
      await t.ensureVisible(finder);
      await t.pump();
      final at = t.getCenter(finder);
      await t.tapAt(at);
      await t.pump();
      await t.pump(Duration(milliseconds: delay));
      await t.tapAt(at);
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('ajout et désactivation, ${platform.name}', (t) async {
        for (final delay in [5, 30, 80, 120, 200, 300, 450]) {
          await withClock(Clock.fixed(teamNow), () async {
            await pumpTeam(t, _team, platform: platform);
            await doubleTap(t, find.text('Ajouter un employé'), delay);
            expect(find.text('Rôle'), findsOneWidget, reason: '$delay ms');
            await t.enterText(find.byType(TextField), 'Mariam');
            await t.pump();
            await doubleTap(t, primary('Ajouter'), delay);
            expect(
              find.text('Confirmez avec votre mot de passe'),
              findsOneWidget,
              reason: '$delay ms',
            );
            await t.pumpWidget(const SizedBox());

            await pumpTeam(
              t,
              _koffi,
              platform: platform,
              size: const Size(390, 1400),
            );
            await doubleTap(t, primary('Désactiver Koffi'), delay);
            expect(
              find.text('Désactiver Koffi ?'),
              findsOneWidget,
              reason: '$delay ms',
            );
            await doubleTap(t, primary('Désactiver'), delay);
            expect(
              find.text('Confirmez avec votre mot de passe'),
              findsOneWidget,
              reason: '$delay ms',
            );
            await t.pumpWidget(const SizedBox());
          });
        }
      });
    }
  });

  group('code d’activation', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('double appui à la place de « C’est noté » : le code reste, '
          '${platform.name}', (t) async {
        for (final delay in [0, 5, 30, 80, 120, 200, 300, 450]) {
          await withClock(Clock.fixed(teamNow), () async {
            await pumpTeam(t, _team, platform: platform);
            await fillAdd(t);
            await tapAndOpen(t, 'Ajouter');
            await t.enterText(find.byType(TextField).last, 'secret123');
            await t.pump();
            await t.tap(find.text('Confirmer'));
            // La feuille arrive ; le doigt retombe au même endroit.
            for (var i = 0; i < 100 && !t.any(find.text(_code)); i++) {
              await t.pump(const Duration(milliseconds: 16));
            }
            expect(find.text(_code), findsOneWidget);
            await t.pump(Duration(milliseconds: delay));
            await t.tap(primary('C’est noté'), warnIfMissed: false);
            await t.pumpAndSettle();
            expect(find.text(_code), findsOneWidget, reason: '$delay ms');
            await t.pumpWidget(const SizedBox());
          });
        }
      });
    }

    test('« Copier le code » : 8 chiffres sans espace, et c’est dit', (
      t,
    ) async {
      final copied = <Object?>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copied.add(call.arguments);
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpTeam(t, _koffi);
      await tapAndOpen(t, 'Réinitialiser le code PIN');
      await enterPassword(t);
      await waitGuard(t);
      await tapText(t, 'Copier le code');
      expect(copied, [
        {'text': '48271936'},
      ]);
      expect(find.text('Code copié'), findsOneWidget);
    });

    test('lu chiffre par chiffre', (t) async {
      final handle = t.ensureSemantics();
      await pumpTeam(t, _koffi);
      await tapAndOpen(t, 'Réinitialiser le code PIN');
      await enterPassword(t);
      expect(find.bySemanticsLabel('Code 4 8 2 7 1 9 3 6'), findsOneWidget);
      handle.dispose();
    });
  });

  group('fiche', () {
    test('réinitialisation : une seule écriture pour deux appuis, et la page '
        'ne se quitte pas avant le code', (t) async {
      final gate = Completer<void>();
      final members = FakeMembers()..gate = gate.future;
      await pumpTeam(t, _koffi, members: members);
      final row = t.widget<IconRow>(
        find.ancestor(
          of: find.text('Réinitialiser le code PIN'),
          matching: find.byType(IconRow),
        ),
      );
      row.onTap!();
      row.onTap!();
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.enterText(find.byType(TextField).last, 'secret123');
      await t.pump();
      await t.tap(find.text('Confirmer'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(members.writes, ['reset koffi']);

      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Zone sensible'), findsOneWidget);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.text(_code), findsOneWidget);
      expect(members.writes, hasLength(1));
    });

    test('erreur du serveur : dite, et la page se quitte de nouveau', (
      t,
    ) async {
      final members = FakeMembers()..error = Exception('boom');
      await pumpTeam(t, _koffi, members: members);
      await tapAndOpen(t, 'Réinitialiser le code PIN');
      await enterPassword(t);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(_code), findsNothing);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('page ${Routes.settings}'), findsOneWidget);
    });

    test('désactivation : une écriture pour deux appuis', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _koffi, members: members, size: const Size(390, 1400));
      pressTwice(t, primary('Désactiver Koffi'));
      await t.pumpAndSettle();
      expect(find.text('Désactiver Koffi ?'), findsOneWidget);
      pressTwice(t, primary('Désactiver'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await enterPassword(t);
      expect(members.writes, ['update koffi null null false']);
      expect(find.text('Désactivé'), findsOneWidget);
      expect(find.text('Réactiver Koffi'), findsOneWidget);
    });

    test('modification : seul ce qui change est envoyé', (t) async {
      final members = FakeMembers();
      await pumpTeam(t, _koffi, members: members);
      await tapText(t, 'Modifier le nom ou le rôle');
      await tapText(t, 'Gérant');
      await tapAndOpen(t, 'Enregistrer');
      await enterPassword(t);
      expect(members.writes, ['update koffi null manager null']);
      expect(find.text('Modifications enregistrées'), findsOneWidget);
    });

    test('ligne lue d’un trait, sans l’initiale', (t) async {
      final handle = t.ensureSemantics();
      await pumpTeam(t, _team);
      expect(
        find.bySemanticsLabel(RegExp(r'^Koffi\nCaissier\n18\s200 FCFA$')),
        findsOneWidget,
      );
      handle.dispose();
    });

    test('propriétaire : à lire, sans aucune action', (t) async {
      await pumpTeam(t, _team);
      await tapText(t, 'Awa');
      expect(find.text('28\u00A0300'), findsOneWidget);
      expect(find.text('Informations'), findsOneWidget);
      expect(find.text('Gestion'), findsNothing);
      expect(find.text('Zone sensible'), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(LinkRow), findsNothing);
    });

    test('tablette : pendant l’écriture, ni autre membre ni autre onglet', (
      t,
    ) async {
      final gate = Completer<void>();
      final members = FakeMembers()..gate = gate.future;
      await pumpTeam(t, _team, members: members, size: const Size(1180, 820));
      await tapText(t, 'Koffi');
      await tapAndOpen(t, 'Réinitialiser le code PIN');
      await t.enterText(find.byType(TextField).last, 'secret123');
      await t.pump();
      await t.tap(find.text('Confirmer'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.tap(find.text('Awa'));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Stock'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Désactiver Koffi'), findsOneWidget);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.text(_code), findsOneWidget);
    });
  });

  group('appareils', () {
    const devices = Routes.devices;

    test('retrait refusé s’il reste une vente à envoyer', (t) async {
      final repo = FakeDevices();
      await pumpTeam(t, devices, devices: repo, queue: FakeQueue(1));
      await tapText(t, 'Retirer');
      expect(find.text('Synchronisez d’abord'), findsOneWidget);
      await tapText(t, 'Voir la synchronisation');
      expect(find.text('page ${Routes.syncStatus}'), findsOneWidget);
      expect(repo.writes, isEmpty);
    });

    test('retrait refusé si la caisse est ouverte', (t) async {
      final repo = FakeDevices();
      await pumpTeam(t, devices, devices: repo, cash: TeamCash(isOpen: true));
      await tapText(t, 'Retirer');
      expect(find.text('Clôturez d’abord la caisse'), findsOneWidget);
      await tapText(t, 'Clôturer la caisse');
      expect(find.text('page ${Routes.cashClose}'), findsOneWidget);
      expect(repo.writes, isEmpty);
    });

    test('retrait refusé si une opération de caisse attend', (t) async {
      final repo = FakeDevices();
      await pumpTeam(
        t,
        devices,
        devices: repo,
        cash: TeamCash(hasPending: true),
      );
      await tapText(t, 'Retirer');
      expect(
        find.text('Déconnexion impossible pour l’instant'),
        findsOneWidget,
      );
      expect(repo.writes, isEmpty);
    });

    test('retrait refusé hors ligne, même confirmé', (t) async {
      final repo = FakeDevices();
      await pumpTeam(t, devices, devices: repo);
      await tapText(t, 'Retirer');
      expect(find.text('Retirer cet appareil ?'), findsOneWidget);
      await tapText(t, 'Annuler');
      expect(repo.writes, isEmpty);

      await t.pumpWidget(const SizedBox());
      // La liste vient du serveur : hors ligne, elle reste celle déjà lue.
      await pumpTeam(t, devices, devices: repo, isOnline: false);
      await tapText(t, 'Retirer');
      await tap(t, primary('Retirer'));
      expect(repo.writes, isEmpty);
    });

    test('retrait confirmé : un seul envoi pour deux appuis', (t) async {
      final repo = FakeDevices();
      await pumpTeam(t, devices, devices: repo);
      final button = t.widget<TextButton>(
        find.widgetWithText(TextButton, 'Retirer'),
      );
      button.onPressed!();
      button.onPressed!();
      await t.pumpAndSettle();
      expect(find.text('Retirer cet appareil ?'), findsOneWidget);
      pressTwice(t, primary('Retirer'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(repo.writes, ['unenroll']);
    });

    test('révocation : mot de passe, une seule écriture pour deux appuis', (
      t,
    ) async {
      final repo = FakeDevices();
      await pumpTeam(t, devices, devices: repo);
      final button = t.widget<TextButton>(
        find.widgetWithText(TextButton, 'Révoquer'),
      );
      button.onPressed!();
      button.onPressed!();
      await t.pumpAndSettle();
      expect(find.text('Révoquer « Tecno Spark 20 » ?'), findsOneWidget);
      pressTwice(t, primary('Révoquer'));
      await t.pumpAndSettle();
      expect(repo.writes, isEmpty, reason: 'rien avant le mot de passe');
      await enterPassword(t);
      expect(repo.stepUps, 1);
      expect(repo.writes, ['revoke d2']);
      expect(find.text('Révoqué par vous, 27 déc.'), findsOneWidget);
    });

    test('texte agrandi : l’action passe sous le nom entier', (t) async {
      await pumpTeam(t, devices, size: const Size(360, 1600), textScale: 2);
      final name = t.getRect(find.text('Samsung Galaxy A15'));
      final action = t.getRect(find.text('Retirer'));
      expect(action.top, greaterThan(name.bottom));
      expect(action.left, closeTo(name.left, 1));
    });
  });

  group('activité', () {
    const page = Routes.activity;

    test('à l’ouverture : la journée d’aujourd’hui, toute l’équipe', (t) async {
      final activity = FakeActivity();
      await pumpTeam(t, page, activity: activity);
      final query = activity.queries.single;
      expect(query.from, DateTime(2026, 12, 27));
      expect(query.to, DateTime(2026, 12, 28));
      expect(query.memberId, isNull);
      expect(query.kinds, isEmpty);
      expect(find.text('Vente n° 13'), findsOneWidget);
    });

    test('les 7 derniers jours restent proposés', (t) async {
      final activity = FakeActivity();
      await pumpTeam(t, page, activity: activity);
      await tap(t, find.widgetWithText(QuickChoiceButton, 'Aujourd’hui'));
      expect(find.text('7 derniers jours'), findsOneWidget);
    });

    test('un membre choisi filtre le journal, puis toute l’équipe', (t) async {
      final activity = FakeActivity();
      await pumpTeam(t, page, activity: activity);
      await tapText(t, 'Toute l’équipe');
      await tapText(t, 'Koffi');
      expect(activity.queries.last.memberId, 'koffi');
      expect(find.text('Vente n° 13'), findsNothing);
      await tap(t, find.widgetWithText(QuickChoiceButton, 'Koffi'));
      await tapText(t, 'Toute l’équipe');
      expect(find.text('Vente n° 13'), findsOneWidget);
    });

    test('montant sortant : signe à l’écran, « moins » à l’oreille', (t) async {
      final handle = t.ensureSemantics();
      await pumpTeam(t, page);
      expect(find.text('−\u00A02\u00A0000'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('moins 2\u00A0000\u00A0?.?FCFA')),
        findsOneWidget,
      );
      handle.dispose();
    });

    test('hors ligne : ni filtre ni ligne, et rien n’est demandé', (t) async {
      final activity = FakeActivity();
      await pumpTeam(t, page, activity: activity, isOnline: false);
      expect(find.text('Activité disponible en ligne'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Toute l’équipe'), findsNothing);
      expect(find.text('Ventes'), findsNothing);
    });

    test('depuis « Équipe » sans la formule : la formule est proposée', (
      t,
    ) async {
      final activity = FakeActivity();
      await pumpTeam(t, _team, activity: activity, isFreePlan: true);
      await tapText(t, 'Activité');
      expect(find.text('Toute l’équipe'), findsNothing);
      expect(find.byType(UpgradeSheet), findsOneWidget);
    });

    test('sans activity.view : ni raccourci ni « Voir son activité »', (
      t,
    ) async {
      final permissions = onlyPermissionsOverride({
        AppPermission.membersManage,
        AppPermission.salesViewAll,
      });
      await pumpTeam(t, _team, permissions: permissions);
      expect(find.text('Activité'), findsNothing);
      expect(find.text('Appareils'), findsNothing);
      await tapText(t, 'Koffi');
      expect(find.text('Voir son activité'), findsNothing);
      expect(find.text('Dernière'), findsNothing);
    });

    test('un jour sans rien', (t) async {
      await pumpTeam(
        t,
        page,
        activity: FakeActivity(items: const <ActivityItem>[]),
      );
      expect(find.text('Aucune activité'), findsOneWidget);
    });
  });

  group('accès réservé', () {
    test('« Retour » ramène à la page d’avant', (t) async {
      await pumpTeam(
        t,
        '/no-access',
        permissions: onlyPermissionsOverride(cashierPermissions),
      );
      await tapText(t, 'Retour');
      expect(find.text('page ${Routes.settings}'), findsOneWidget);
    });

    test('sans page dessous (onglet) : pas de « Retour »', (t) async {
      final router = await pumpTeam(t, Routes.settings);
      router.go('/no-access');
      await t.pumpAndSettle();
      expect(find.text('Accès réservé'), findsOneWidget);
      expect(find.text('Retour'), findsNothing);
    });
  });
}
