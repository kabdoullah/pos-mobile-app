import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/presentation/pages/store_setup_page.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/printing/presentation/pages/bluetooth_setup_page.dart';
import 'package:mobile/features/settings/presentation/pages/account_page.dart';
import 'package:mobile/features/settings/presentation/pages/sync_status_page.dart';
import 'package:mobile/features/subscription/domain/entities/subscription.dart';

import 'onboarding_tour_harness.dart' show FakeTours;
import 'settings_screens_harness.dart';
import 'team_screens_harness.dart' show TeamCash;
import 'under_bar_harness.dart';

/// Écran assez haut pour toutes les rubriques, sans défiler.
const _tall = Size(390, 1900);
const _tablet = Size(1180, 820);
const _landscape = Size(844, 390);

final _rejected = [
  RejectedOperation(
    entityType: 'sale',
    entityId: 's1',
    code: 'member_disabled',
    createdAt: DateTime(2026, 12, 26, 9, 30),
    amount: Decimal.fromInt(1200),
  ),
];

/// Titres de groupes et de lignes, de haut en bas.
List<String> _outline(WidgetTester tester) {
  final finders = [
    for (final e in find.byType(SectionHeader).evaluate())
      ('# ${(e.widget as SectionHeader).title}', e),
    for (final e in find.byType(IconRow).evaluate())
      ((e.widget as IconRow).title, e),
    for (final e in find.text('Apparence').evaluate()) ('Apparence', e),
  ];
  double top(Element e) =>
      (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
  return ([...finders]..sort((a, b) => top(a.$2).compareTo(top(b.$2))))
      .map((entry) => entry.$1)
      .toList();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  void testAtNoon(String name, Future<void> Function(WidgetTester t) body) =>
      testWidgets(
        name,
        (tester) => withClock(Clock.fixed(settingsNow), () => body(tester)),
      );

  const owner = [
    '# Commerce',
    'Mon magasin',
    'Reçus',
    'Imprimante',
    'Mon abonnement',
    '# Équipe et compte',
    'Équipe',
    'Mon compte',
    'Changer d’utilisateur',
    '# Application',
    'Synchronisation',
    'Opérations refusées',
    'Apparence',
    'Exporter les ventes',
    '# Aide',
    'Revoir les visites guidées',
    'Politique de confidentialité',
    '# Compte',
    'Se déconnecter',
    'Supprimer mon compte',
  ];
  const help = [
    '# Aide',
    'Revoir les visites guidées',
    'Politique de confidentialité',
  ];
  const managerCore = [
    'Imprimante',
    'Changer d’utilisateur',
    '# Équipe',
    'Opérations à vérifier',
    'Activité',
    '# Application',
    'Synchronisation',
    'Apparence',
    'Exporter les ventes',
    ...help,
  ];

  testAtNoon('« Revoir les visites guidées » : toutes reviennent', (t) async {
    final tours = FakeTours(isAllSeen: true);
    await pumpSettings(t, Routes.settings, tours: tours, size: _tall);
    await t.tap(find.text('Revoir les visites guidées'));
    await t.pump();
    expect(tours.seen, {settingsOwner.id: <Tour>{}});
    expect(find.textContaining('commencez par l’accueil'), findsOneWidget);
  });

  group('rubriques visibles', () {
    // Le propriétaire voit tout, quelle que soit sa formule.
    for (final plan in PlanId.values) {
      testAtNoon('propriétaire, formule ${plan.label}', (t) async {
        await pumpSettings(
          t,
          Routes.settings,
          subscription: activePlan(plan),
          rejected: _rejected,
          size: _tall,
        );
        expect(_outline(t), owner);
      });

      testAtNoon('gérant, formule ${plan.label}', (t) async {
        await pumpSettings(
          t,
          Routes.settings,
          member: settingsManager,
          subscription: activePlan(plan),
          // Les refus portent sur les membres : pour le propriétaire seul.
          rejected: _rejected,
          size: _tall,
        );
        expect(_outline(t), [
          for (final row in managerCore)
            // Opérations à vérifier : seulement avec des employés (formule).
            if (row != 'Opérations à vérifier' || plan == PlanId.business) row,
        ]);
      });

      testAtNoon('caissier, formule ${plan.label}', (t) async {
        await pumpSettings(
          t,
          Routes.settings,
          member: settingsCashier,
          subscription: activePlan(plan),
          rejected: _rejected,
          size: _tall,
        );
        expect(_outline(t), [
          'Imprimante',
          'Changer d’utilisateur',
          '# Application',
          'Synchronisation',
          'Apparence',
          ...help,
        ]);
      });
    }

    testAtNoon('seul dans la boutique, sans refus : ni « Changer '
        'd’utilisateur », ni « Opérations refusées »', (t) async {
      await pumpSettings(t, Routes.settings, hasTeam: false, size: _tall);
      expect(_outline(t), [
        for (final row in owner)
          if (row != 'Changer d’utilisateur' && row != 'Opérations refusées')
            row,
      ]);
    });

    testAtNoon('boutique pas encore configurée : on la configure, pas de '
        'reçu à régler', (t) async {
      await pumpSettings(
        t,
        Routes.settings,
        store: SettingsStoreConfig(null),
        size: _tall,
      );
      expect(find.text('Configurer ma boutique'), findsOneWidget);
      expect(find.text('Reçus'), findsNothing);
    });

    testAtNoon('membre qui ne gère que les appareils : la ligne reste', (
      t,
    ) async {
      await pumpSettings(
        t,
        Routes.settings,
        member: const Member(
          id: 'x',
          displayName: 'Issa',
          role: 'manager',
          credentialVersion: 1,
          pinSet: true,
          permissions: {AppPermission.devicesRevoke},
        ),
        size: _tall,
      );
      await tapText(t, 'Appareils');
      expect(find.text('page ${Routes.devices}'), findsOneWidget);
    });
  });

  testAtNoon('gérant : le nombre à vérifier, et « Activité » hors formule '
      'explique la formule', (t) async {
    await pumpSettings(
      t,
      Routes.settings,
      member: settingsManager,
      size: _tall,
    );
    expect(find.text('1 opération à vérifier'), findsOneWidget);
    await tapText(t, 'Activité');
    expect(find.text('page ${Routes.activity}'), findsOneWidget);

    await pumpSettings(
      t,
      Routes.settings,
      member: settingsManager,
      subscription: activePlan(PlanId.starter),
      size: _tall,
    );
    await tapText(t, 'Activité');
    expect(find.text('page ${Routes.activity}'), findsNothing);
    expect(
      find.textContaining('fait partie de la formule Business'),
      findsOneWidget,
    );
    // Le gérant ne gère pas l'abonnement.
    expect(find.text('Voir les formules'), findsNothing);
  });

  testAtNoon('téléphone : chaque ligne ouvre son écran', (t) async {
    final router = await pumpSettings(t, Routes.settings, size: _tall);
    for (final (row, title) in [
      ('Mon magasin', 'Informations fiscales'),
      ('Reçus', 'Aperçu'),
      ('Imprimante', 'Imprimantes appairées au téléphone'),
      ('Mon abonnement', 'Renouveler Business'),
      ('Mon compte', 'Modifier le PIN'),
      ('Synchronisation', 'Tout est envoyé'),
    ]) {
      await tapText(t, row);
      expect(find.text(title), findsOneWidget, reason: row);
      router.pop();
      await settle(t);
    }
  });

  group('à côté de la liste', () {
    testAtNoon('tablette : imprimante d’abord, puis le réglage choisi, sans '
        'quitter la liste', (t) async {
      await pumpSettings(t, Routes.settings, size: _tablet);
      expect(find.byType(BluetoothSetupPage), findsOneWidget);
      expect(find.text('Imprimantes appairées à la tablette'), findsOneWidget);
      await tapText(t, 'Synchronisation');
      expect(find.byType(SyncStatusPage), findsOneWidget);
      expect(find.byType(BluetoothSetupPage), findsNothing);
      // La liste est restée à gauche.
      expect(find.text('Apparence'), findsOneWidget);
    });

    testAtNoon('saisie commencée : la quitter se confirme', (t) async {
      await pumpSettings(t, Routes.settings, size: _tablet);
      await tapText(t, 'Mon compte');
      await t.enterText(find.byType(TextField), 'Awa Koné');
      await t.pump();

      await tapText(t, 'Synchronisation');
      expect(find.text('Abandonner ces changements ?'), findsOneWidget);
      await tapText(t, 'Continuer la saisie');
      expect(find.byType(AccountPage), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Awa Koné'), findsOneWidget);

      await tapText(t, 'Synchronisation');
      await tapText(t, 'Abandonner');
      expect(find.byType(SyncStatusPage), findsOneWidget);
    });

    testAtNoon('téléphone en paysage : une saisie s’ouvre en plein écran, '
        'pour survivre à la rotation', (t) async {
      await pumpSettings(t, Routes.settings, size: _landscape);
      await tapText(t, 'Mon magasin');
      expect(find.byType(StoreSetupPage), findsOneWidget);
      expect(find.text('Paramètres'), findsNothing);
      await t.enterText(find.byType(TextField).first, 'Chez Awa 2');
      await t.pump();

      t.view.physicalSize = const Size(390, 844);
      await settle(t);
      expect(find.widgetWithText(TextField, 'Chez Awa 2'), findsOneWidget);
    });

    testAtNoon('le réglage affiché n’est pas permis à ce membre : '
        'l’imprimante', (t) async {
      await pumpSettings(
        t,
        Routes.settings,
        member: settingsCashier,
        size: _tablet,
      );
      expect(find.byType(BluetoothSetupPage), findsOneWidget);
    });
  });

  group('se déconnecter', () {
    testAtNoon('modifications en attente : ce qui serait perdu est dit', (
      t,
    ) async {
      final auth = SettingsAuth(settingsOwner);
      await pumpSettings(
        t,
        Routes.settings,
        auth: auth,
        pending: 3,
        size: _tall,
      );
      await tapText(t, 'Se déconnecter');
      expect(find.textContaining('elles seront effacées'), findsOneWidget);
      await tapText(t, 'Annuler');
      expect(auth.logouts, 0);

      await tapText(t, 'Se déconnecter');
      await t.tap(find.text('Se déconnecter').last);
      await settle(t);
      expect(auth.logouts, 1);
    });

    testAtNoon('caisse ouverte : refusé, on mène à la clôture', (t) async {
      final auth = SettingsAuth(settingsOwner);
      await pumpSettings(
        t,
        Routes.settings,
        auth: auth,
        cash: TeamCash(isOpen: true),
        size: _tall,
      );
      await tapText(t, 'Se déconnecter');
      await tapText(t, 'Clôturer la caisse');
      expect(find.text('page ${Routes.cashClose}'), findsOneWidget);
      expect(auth.logouts, 0);
    });
  });

  group('supprimer mon compte', () {
    testAtNoon('hors ligne : refusé avant toute question', (t) async {
      await pumpSettings(t, Routes.settings, isOnline: false, size: _tall);
      await tapText(t, 'Supprimer mon compte');
      expect(find.text('Supprimer votre compte ?'), findsNothing);
    });

    testAtNoon('un double appui sur « Continuer » n’avale pas la feuille ; '
        'rien n’est supprimé sans mot de passe', (t) async {
      final auth = SettingsAuth(settingsOwner);
      await pumpSettings(
        t,
        Routes.settings,
        auth: auth,
        pending: 1,
        size: _tall,
      );
      await tapText(t, 'Supprimer mon compte');
      expect(
        find.text('1 modification n’est pas encore synchronisée.'),
        findsOneWidget,
      );
      final next = t.getCenter(find.text('Continuer'));
      await t.tapAt(next);
      await t.pump(const Duration(milliseconds: 60));
      await t.tapAt(next);
      await settle(t);
      expect(find.text('Confirmez avec votre mot de passe'), findsOneWidget);

      await t.tap(find.text('Supprimer définitivement'));
      await settle(t);
      expect(auth.deletions, isEmpty);

      await t.enterText(find.byType(TextField), 'secret123');
      await t.pump();
      await t.tap(find.text('Supprimer définitivement'));
      await settle(t);
      expect(auth.deletions, ['secret123']);
    });
  });

  testAtNoon('sous la barre d’iPhone : la fin reste visible', (t) async {
    await pumpSettings(t, Routes.settings);
    await expectEndsAboveTabBar(t, find.byType(ListView).first);
  });

  testAtNoon('texte à 200 %, petit écran : rien ne déborde', (t) async {
    await pumpSettings(
      t,
      Routes.settings,
      size: const Size(320, 568),
      textScale: 2,
      rejected: _rejected,
    );
    await t.drag(find.byType(ListView).first, const Offset(0, -4000));
    await settle(t);
    expect(t.takeException(), isNull);
  });
}
