import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/features/activity/domain/entities/activity_item.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/presentation/pages/member_detail_page.dart';
import 'package:mocktail/mocktail.dart';

import 'team_fixtures.dart';

final _lastSale = ActivityItem(
  kind: ActivityKind.sale,
  id: 's214',
  at: DateTime(2026, 12, 12, 15, 2),
  memberId: 'c1',
  amount: Decimal.fromInt(4500),
  details: const {'receipt_number': 214},
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('indicateurs : ventes du jour sur ce téléphone et dernière '
      'vente (en ligne)', (tester) async {
    final harness = TeamHarness(
      members: [teamMember('c1', 'Koffi')],
      stats: {'c1': todayStats(12, 84500)},
      lastSale: _lastSale,
    );
    await harness.pump(tester, const MemberDetailPage(memberId: 'c1'));

    expect(find.text('84\u00A0500'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('DERNIÈRE'), findsOneWidget);
    expect(find.text('Vente n° 214'), findsOneWidget);
    expect(
      find.text('Ventes du jour enregistrées sur ce téléphone.'),
      findsOneWidget,
    );
    expect(find.text('Défini'), findsOneWidget);
    expect(find.text('Réinitialiser le code PIN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hors ligne : la dernière vente est masquée', (tester) async {
    final harness = TeamHarness(
      members: [teamMember('c1', 'Koffi')],
      stats: {'c1': todayStats(12, 84500)},
      lastSale: _lastSale,
      online: false,
    );
    await harness.pump(tester, const MemberDetailPage(memberId: 'c1'));

    expect(find.text('84\u00A0500'), findsOneWidget);
    expect(find.text('DERNIÈRE'), findsNothing);
  });

  testWidgets('membre désactivé : réactivation, pas de zone sensible', (
    tester,
  ) async {
    final harness = TeamHarness(
      members: [
        teamMember(
          'c4',
          'Yao',
          isActive: false,
          reason: MemberDisabledReason.manual,
        ),
      ],
    );
    await harness.pump(tester, const MemberDetailPage(memberId: 'c4'));

    expect(find.text('Réactiver Yao'), findsOneWidget);
    expect(find.text('Zone sensible'), findsNothing);
    expect(find.text('Réinitialiser le code PIN'), findsNothing);
  });

  testWidgets('employé en attente : PIN en attente, nouveau code '
      'd’activation', (tester) async {
    final harness = TeamHarness(
      members: [teamMember('c3', 'Fatou', pinSet: false)],
    );
    await harness.pump(tester, const MemberDetailPage(memberId: 'c3'));

    expect(find.text('En attente d’activation'), findsNWidgets(2));
    expect(find.text('Nouveau code d’activation'), findsOneWidget);
  });

  testWidgets('désactivation : dialogue honnête, Annuler n’écrit rien', (
    tester,
  ) async {
    final harness = TeamHarness(members: [teamMember('c1', 'Koffi')]);
    await harness.pump(tester, const MemberDetailPage(memberId: 'c1'));

    await tester.ensureVisible(find.text('Désactiver Koffi'));
    await tester.tap(find.text('Désactiver Koffi'));
    await tester.pumpAndSettle();

    expect(find.text('Désactiver Koffi ?'), findsOneWidget);
    expect(
      find.text(
        'Un téléphone resté hors ligne peut encore l’accepter jusqu’à sa '
        'prochaine connexion.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Votre mot de passe sera demandé pour confirmer.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Désactiver Koffi ?'), findsNothing);
    verifyNever(
      () => harness.membersRepo.updateMember(
        any(),
        stepUpToken: any(named: 'stepUpToken'),
        isActive: any(named: 'isActive'),
      ),
    );
  });

  testWidgets('désactivation confirmée : écriture, message, fiche à jour', (
    tester,
  ) async {
    final harness = TeamHarness(members: [teamMember('c1', 'Koffi')]);
    when(
      () => harness.membersRepo.updateMember(
        'c1',
        stepUpToken: 'jeton',
        isActive: false,
      ),
    ).thenAnswer((_) async {
      harness.members = [
        teamMember(
          'c1',
          'Koffi',
          isActive: false,
          reason: MemberDisabledReason.manual,
        ),
      ];
      return harness.members.first;
    });
    await harness.pump(tester, const MemberDetailPage(memberId: 'c1'));

    await tester.ensureVisible(find.text('Désactiver Koffi'));
    await tester.tap(find.text('Désactiver Koffi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Désactiver'));
    await tester.pumpAndSettle();

    verify(
      () => harness.membersRepo.updateMember(
        'c1',
        stepUpToken: 'jeton',
        isActive: false,
      ),
    ).called(1);
    expect(find.text('Koffi est désactivé'), findsOneWidget);
    expect(find.text('Réactiver Koffi'), findsOneWidget);
    expect(find.text('Zone sensible'), findsNothing);
  });
}
