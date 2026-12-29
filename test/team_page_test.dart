import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/presentation/pages/team_page.dart';
import 'package:mobile/features/members/presentation/widgets/activation_code_sheet.dart';
import 'package:mobile/features/sales/presentation/widgets/late_tap_guard.dart';

import 'permission_fixtures.dart';
import 'team_fixtures.dart';

/// Six membres : recherche et filtres visibles.
List<StoreMember> _sixMembers() => [
  teamMember('o1', 'Awa', role: MemberRole.owner),
  teamMember('m1', 'Abou', role: MemberRole.manager),
  teamMember('c1', 'Koffi'),
  teamMember('c2', 'Mariam'),
  teamMember('c3', 'Fatou', pinSet: false),
  teamMember('c4', 'Yao', isActive: false, reason: MemberDisabledReason.manual),
];

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('statuts : actif, en attente, désactivé, suspendu (formule)', (
    tester,
  ) async {
    final harness = TeamHarness(
      members: [
        teamMember('o1', 'Zoé', role: MemberRole.owner),
        teamMember('c1', 'Koffi'),
        teamMember('c2', 'Awa', role: MemberRole.manager, pinSet: false),
        teamMember(
          'c3',
          'Bintou',
          isActive: false,
          reason: MemberDisabledReason.manual,
        ),
        teamMember(
          'c4',
          'Yao',
          isActive: false,
          reason: MemberDisabledReason.planDowngrade,
        ),
      ],
    );
    await harness.pump(tester, const TeamPage());

    expect(find.text('Propriétaire'), findsOneWidget);
    expect(find.text('Caissier'), findsOneWidget);
    expect(find.text('Gérant, en attente d’activation'), findsOneWidget);
    expect(find.text('Caissier, désactivé'), findsOneWidget);
    expect(
      find.text('Caissier, suspendu : formule Business expirée'),
      findsOneWidget,
    );
    // Moins de six membres : pas de recherche.
    expect(find.text('Rechercher un employé'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ventes du jour sur ce téléphone : montant et légende, '
      'propriétaire compris', (tester) async {
    final harness = TeamHarness(
      members: [
        teamMember('o1', 'Zoé', role: MemberRole.owner),
        teamMember('c1', 'Koffi'),
      ],
      stats: {'o1': todayStats(3, 50000), 'c1': todayStats(12, 84500)},
    );
    await harness.pump(tester, const TeamPage());

    expect(
      find.text('Montants : ventes du jour enregistrées sur ce téléphone.'),
      findsOneWidget,
    );
    expect(find.text('84\u00A0500'), findsOneWidget);
    expect(find.text('50\u00A0000'), findsOneWidget);
  });

  testWidgets('rôle masqué quand il répète le nom', (tester) async {
    final harness = TeamHarness(
      members: [
        teamMember('o1', 'Propriétaire', role: MemberRole.owner),
        teamMember('c1', 'Caissier', pinSet: false),
      ],
    );
    await harness.pump(tester, const TeamPage());

    expect(find.text('Propriétaire'), findsOneWidget);
    expect(find.text('Caissier'), findsOneWidget);
    expect(find.text('En attente d’activation'), findsOneWidget);
  });

  testWidgets('bandeau des opérations à vérifier et raccourcis', (
    tester,
  ) async {
    final harness = TeamHarness(
      members: [teamMember('c1', 'Koffi')],
      reviewCount: (count: 3, more: false),
    );
    await harness.pump(tester, const TeamPage());

    expect(find.text('3 opérations à vérifier'), findsOneWidget);
    expect(find.text('Qui a fait quoi'), findsOneWidget);
    expect(find.text('2 téléphones'), findsOneWidget);
  });

  testWidgets('sans activity.view ni devices.revoke : ni bandeau ni '
      'raccourcis', (tester) async {
    final harness = TeamHarness(
      members: [teamMember('c1', 'Koffi')],
      reviewCount: (count: 3, more: false),
      permissions: onlyPermissionsOverride({AppPermission.membersManage}),
    );
    await harness.pump(tester, const TeamPage());

    expect(find.text('3 opérations à vérifier'), findsNothing);
    expect(find.text('Activité'), findsNothing);
    expect(find.text('Appareils'), findsNothing);
    // Sans sales.view_all, pas de légende des montants.
    expect(
      find.text('Montants : ventes du jour enregistrées sur ce téléphone.'),
      findsNothing,
    );
  });

  testWidgets('six membres : filtres par statut et recherche', (tester) async {
    final harness = TeamHarness(members: _sixMembers());
    await harness.pump(tester, const TeamPage());

    expect(find.text('Rechercher un employé'), findsOneWidget);
    await tester.ensureVisible(find.text('En attente 1'));
    await tester.tap(find.text('En attente 1'));
    await tester.pumpAndSettle();
    expect(find.text('Fatou'), findsOneWidget);
    expect(find.text('Koffi'), findsNothing);

    await tester.ensureVisible(find.text('Tous 6'));
    await tester.tap(find.text('Tous 6'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kof');
    await tester.pumpAndSettle();
    expect(find.text('Koffi'), findsOneWidget);
    expect(find.text('Mariam'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun employé ne correspond.'), findsOneWidget);
  });

  testWidgets('« Ajouter un employé » fixé en bas, hors de la liste qui '
      'défile', (tester) async {
    final harness = TeamHarness(members: _sixMembers());
    await harness.pump(tester, const TeamPage(), size: const Size(390, 844));

    final add = find.text('Ajouter un employé');
    expect(add, findsOneWidget);
    expect(
      find.ancestor(of: add, matching: find.byType(ListView)),
      findsNothing,
    );
    // Visible sans défiler, en bas de l'écran.
    expect(tester.getRect(add).bottom, lessThanOrEqualTo(844));
    expect(tester.getCenter(add).dy, greaterThan(844 * 0.8));

    // Défiler la liste ne déplace pas le bouton.
    final before = tester.getCenter(add);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.getCenter(add), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablette : la fiche s’affiche à côté de la liste', (
    tester,
  ) async {
    final harness = TeamHarness(
      members: [
        teamMember('o1', 'Zoé', role: MemberRole.owner),
        teamMember('c1', 'Koffi'),
      ],
    );
    await harness.pump(tester, const TeamPage(), size: const Size(1100, 900));

    // Le premier de la liste, le propriétaire : une fiche à lire.
    expect(find.text('Informations'), findsOneWidget);
    expect(find.text('Gestion'), findsNothing);
    expect(find.text('Zone sensible'), findsNothing);

    await tester.tap(find.text('Koffi'));
    await tester.pumpAndSettle();
    expect(find.text('Désactiver Koffi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('code d’activation : affiché groupé, une fois, fermé par '
      '« C’est noté »', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showActivationCode(
              context,
              name: 'Koffi',
              code: ActivationCode(
                memberId: 'c1',
                code: '12345678',
                expiresAt: DateTime(2026, 12, 8, 10),
              ),
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('1234 5678'), findsOneWidget);
    expect(find.text('Code d’activation de Koffi'), findsOneWidget);

    // Le retour du téléphone ne ferme pas un code montré une seule fois.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('1234 5678'), findsOneWidget);

    await tester.pump(LateTapGuard.delay);
    await tester.pumpAndSettle();
    await tester.tap(find.text('C’est noté'));
    await tester.pumpAndSettle();
    expect(find.text('1234 5678'), findsNothing);
  });
}
