import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/features/activity/domain/entities/activity_item.dart';

import 'golden_harness.dart';
import 'team_fixtures.dart' show teamMember;
import 'team_screens_harness.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await withClock(Clock.fixed(teamNow), () => pump(tester));
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/team_$name.png'),
        );
      }, skip: skipGoldens);

  const small = Size(320, 568);
  const large = Size(360, 760);
  const tablet = Size(1180, 820);
  const portrait = Size(820, 1180);
  const landscape = Size(844, 390);
  const ios = TargetPlatform.iOS;
  final dark = AppTheme.dark();
  const team = Routes.team;
  const devices = Routes.devices;
  const activity = Routes.activity;
  const koffi = '${Routes.teamMember}?id=koffi';

  Future<void> tap(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text));
    await t.tap(find.text(text));
    await t.pumpAndSettle();
  }

  // Équipe.
  golden('list', (t) => pumpTeam(t, team));
  golden('list_dark', (t) => pumpTeam(t, team, theme: dark));
  golden('list_ios', (t) => pumpTeam(t, team, platform: ios));
  golden('list_small', (t) => pumpTeam(t, team, size: small));
  golden('list_text_200', (t) => pumpTeam(t, team, size: large, textScale: 2));
  golden('list_tablet', (t) => pumpTeam(t, team, size: tablet));
  golden(
    'list_tablet_koffi',
    (t) => pumpTeam(t, team, size: tablet).then((_) => tap(t, 'Koffi')),
  );
  golden('list_tablet_portrait', (t) => pumpTeam(t, team, size: portrait));
  golden('list_landscape', (t) => pumpTeam(t, team, size: landscape));
  golden(
    'list_review',
    (t) => pumpTeam(
      t,
      team,
      activity: FakeActivity(review: mockReview()),
      members: FakeMembers([
        ...mockTeam(),
        teamMember('issa', 'Issa', isActive: false),
      ]),
    ),
  );

  // Fiche.
  golden('member', (t) => pumpTeam(t, koffi));
  golden('member_dark', (t) => pumpTeam(t, koffi, theme: dark));
  golden(
    'member_owner',
    (t) => pumpTeam(t, '${Routes.teamMember}?id=awa', platform: ios),
  );
  golden(
    'member_text_200',
    (t) => pumpTeam(t, koffi, size: large, textScale: 2),
  );
  golden(
    'member_edit',
    (t) => pumpTeam(t, koffi).then((_) => tap(t, 'Modifier le nom ou le rôle')),
  );
  golden(
    'member_deactivate',
    (t) => pumpTeam(t, koffi).then((_) => tap(t, 'Désactiver Koffi')),
  );

  // Ajout, mot de passe et code.
  Future<void> add(WidgetTester t, {ThemeData? theme, Size? size}) async {
    await pumpTeam(t, team, theme: theme, size: size ?? const Size(390, 844));
    await tap(t, 'Ajouter un employé');
    await t.enterText(find.byType(TextField), 'Mariam');
    await tap(t, 'Gérant');
  }

  golden('add', add);
  golden('add_password', (t) async {
    await add(t);
    await tapAndOpen(t, 'Ajouter');
    await t.enterText(find.byType(TextField).last, 'secret123');
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
  });
  for (final (name, theme, size) in [
    ('code', null, null),
    ('code_dark', dark, null),
    ('code_small', null, small),
    ('code_tablet', null, tablet),
  ]) {
    golden(name, (t) async {
      await add(t, theme: theme, size: size);
      await tapAndOpen(t, 'Ajouter');
      await enterPassword(t);
    });
  }

  // Appareils.
  golden('devices', (t) => pumpTeam(t, devices));
  golden('devices_dark', (t) => pumpTeam(t, devices, theme: dark));
  golden('devices_ios', (t) => pumpTeam(t, devices, platform: ios));
  golden('devices_tablet', (t) => pumpTeam(t, devices, size: tablet));
  golden(
    'devices_text_200',
    (t) => pumpTeam(t, devices, size: large, textScale: 2),
  );
  golden(
    'devices_pending',
    (t) => pumpTeam(
      t,
      devices,
      queue: FakeQueue(1),
    ).then((_) => tap(t, 'Retirer')),
  );
  golden(
    'devices_revoke',
    (t) => pumpTeam(t, devices).then((_) => tap(t, 'Révoquer')),
  );
  golden(
    'devices_error',
    (t) => pumpTeam(
      t,
      devices,
      devices: FakeDevices(
        error: ApiException(statusCode: 500, code: 'X', detail: 'x'),
      ),
    ),
  );

  // Activité.
  ActivityItem marked() => ActivityItem(
    kind: ActivityKind.sale,
    id: 'marked',
    memberId: 'koffi',
    at: DateTime(2026, 12, 27, 11, 45),
    clientAt: DateTime(2026, 12, 27, 10, 58),
    amount: Decimal.fromInt(1200),
    toReview: true,
    details: const {'receipt_number': 14},
  );
  FakeActivity withMarks() =>
      FakeActivity(items: [marked(), ...mockActivity()]);
  golden('activity', (t) => pumpTeam(t, activity, activity: withMarks()));
  golden(
    'activity_dark',
    (t) => pumpTeam(t, activity, activity: withMarks(), theme: dark),
  );
  golden('activity_ios', (t) => pumpTeam(t, activity, platform: ios));
  golden('activity_tablet', (t) => pumpTeam(t, activity, size: tablet));
  golden('activity_landscape', (t) => pumpTeam(t, activity, size: landscape));
  golden(
    'activity_text_200',
    (t) =>
        pumpTeam(t, activity, activity: withMarks(), size: large, textScale: 2),
  );
  golden('activity_offline', (t) => pumpTeam(t, activity, isOnline: false));
  golden(
    'activity_members',
    (t) => pumpTeam(t, activity).then((_) => tap(t, 'Toute l’équipe')),
  );
  golden('activity_member', (t) => pumpTeam(t, '$activity?member=koffi'));

  // Opérations à vérifier, refusées ; accès réservé.
  golden(
    'review',
    (t) => pumpTeam(
      t,
      Routes.operationsToReview,
      activity: FakeActivity(review: mockReview()),
    ),
  );
  golden(
    'review_text_200',
    (t) => pumpTeam(
      t,
      Routes.operationsToReview,
      activity: FakeActivity(review: mockReview()),
      size: large,
      textScale: 2,
    ),
  );
  golden('review_empty', (t) => pumpTeam(t, Routes.operationsToReview));
  golden(
    'rejected',
    (t) => pumpTeam(
      t,
      Routes.rejectedOperations,
      rejected: [
        RejectedOperation(
          entityType: 'sale',
          entityId: 's1',
          code: 'author_device_revoked',
          createdAt: DateTime(2026, 12, 26, 18, 55),
          amount: Decimal.fromInt(2300),
        ),
      ],
    ),
  );
  golden('no_access', (t) => pumpTeam(t, '/no-access'));
}
