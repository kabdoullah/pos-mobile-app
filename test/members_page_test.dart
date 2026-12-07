import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/presentation/pages/members_page.dart';
import 'package:mobile/features/members/presentation/providers/members_providers.dart';

import 'subscription_fixtures.dart';

StoreMember _member(
  String id,
  String name, {
  MemberRole role = MemberRole.cashier,
  bool isActive = true,
  bool pinSet = true,
  MemberDisabledReason? reason,
}) => StoreMember(
  id: id,
  displayName: name,
  role: role,
  isActive: isActive,
  disabledReason: reason,
  pinSet: pinSet,
  credentialVersion: 1,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('statuts : actif, en attente, désactivé, suspendu (formule)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allFeaturesOverride,
          storeMembersProvider.overrideWith(
            (ref) async => [
              _member('o1', 'Zoé', role: MemberRole.owner),
              _member('c1', 'Koffi'),
              _member('c2', 'Awa', role: MemberRole.manager, pinSet: false),
              _member(
                'c3',
                'Bintou',
                isActive: false,
                reason: MemberDisabledReason.manual,
              ),
              _member(
                'c4',
                'Yao',
                isActive: false,
                reason: MemberDisabledReason.planDowngrade,
              ),
            ],
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const MembersPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Actif'), findsNWidgets(2));
    expect(find.text('En attente d’activation'), findsOneWidget);
    expect(find.text('Désactivé'), findsOneWidget);
    expect(find.text('Suspendu : formule Business expirée'), findsOneWidget);
    expect(find.text('Gérant'), findsOneWidget);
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

    await tester.tap(find.text('C’est noté'));
    await tester.pumpAndSettle();
    expect(find.text('1234 5678'), findsNothing);
  });
}
