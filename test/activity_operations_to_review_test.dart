import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme.dart';
import 'package:mobile/features/activity/data/activity_remote_datasource.dart';
import 'package:mobile/features/activity/data/activity_repository_impl.dart';
import 'package:mobile/features/activity/domain/entities/review_operation.dart';
import 'package:mobile/features/activity/domain/repositories/activity_repository.dart';
import 'package:mobile/features/activity/presentation/pages/operations_to_review_page.dart';
import 'package:mobile/features/activity/providers/activity_di_providers.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/domain/repositories/members_repository.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ActivityRemoteDataSource {}

class _MockActivity extends Mock implements ActivityRepository {}

class _MockMembers extends Mock implements MembersRepository {}

Map<String, dynamic> _item(String kind, {String? amount}) => {
  'kind': kind,
  'id': 'op-$kind',
  'member_id': 'c1',
  'device_id': 'd1',
  'device_seq': 118,
  'created_at': '2026-12-05T09:12:00Z',
  'amount': amount,
  'received_at': '2026-12-05T10:40:03Z',
};

ReviewOperation _op(String id, {String amount = '1500.00'}) => ReviewOperation(
  kind: ReviewOperationKind.sale,
  id: id,
  memberId: 'c1',
  createdAt: DateTime.utc(2026, 12, 5, 9, 12),
  receivedAt: DateTime.utc(2026, 12, 5, 10, 40),
  amount: Decimal.parse(amount),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('contrat GET /operations/to-review', () {
    test('page décodée : montants en Decimal, curseur si has_more', () async {
      final remote = _MockRemote();
      when(() => remote.operationsToReview(50, cursor: null)).thenAnswer(
        (_) async => ReviewPageDto.fromJson({
          'items': [
            _item('sale', amount: '1500.00'),
            _item('cash_close'),
            _item('unknown_kind'),
          ],
          'next_cursor': 'abc',
          'has_more': true,
        }),
      );

      final page = await ActivityRepositoryImpl(
        remote: remote,
      ).operationsToReview();

      // Nature inconnue ignorée (serveur plus récent que l'app).
      expect(page.items, hasLength(2));
      expect(page.items.first.kind, ReviewOperationKind.sale);
      expect(page.items.first.amount, Decimal.parse('1500'));
      expect(page.items.first.memberId, 'c1');
      expect(page.items.first.receivedAt, DateTime.utc(2026, 12, 5, 10, 40, 3));
      expect(page.items.last.kind, ReviewOperationKind.cashClose);
      expect(page.items.last.amount, isNull);
      expect(page.nextCursor, 'abc');
    });

    test('has_more faux : pas de page suivante', () {
      final page = ReviewPageDto.fromJson({
        'items': <Object>[],
        'next_cursor': 'abc',
        'has_more': false,
      });
      expect(page.nextCursor, isNull);
    });
  });

  group('écran « Opérations à vérifier »', () {
    late _MockActivity activity;
    late _MockMembers members;

    setUp(() {
      activity = _MockActivity();
      members = _MockMembers();
      when(() => members.findLocal('c1')).thenAnswer(
        (_) async => const StoreMember(
          id: 'c1',
          displayName: 'Koffi',
          role: MemberRole.cashier,
          isActive: false,
          pinSet: true,
          credentialVersion: 1,
        ),
      );
    });

    Future<void> pumpPage(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityRepositoryProvider.overrideWithValue(activity),
            membersRepositoryProvider.overrideWithValue(members),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const OperationsToReviewPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('liste vide : rien à vérifier', (tester) async {
      when(
        () => activity.operationsToReview(),
      ).thenAnswer((_) async => const ReviewPage(items: []));
      await pumpPage(tester);
      expect(find.text('Rien à vérifier'), findsOneWidget);
    });

    testWidgets('lignes : nature, auteur (même désactivé), montant ; '
        '« Voir plus » charge la page suivante', (tester) async {
      when(() => activity.operationsToReview()).thenAnswer(
        (_) async => ReviewPage(items: [_op('s1')], nextCursor: 'next'),
      );
      when(
        () => activity.operationsToReview(cursor: 'next'),
      ).thenAnswer((_) async => ReviewPage(items: [_op('s2', amount: '700')]));
      await pumpPage(tester);

      expect(find.text('Vente'), findsOneWidget);
      expect(find.text('Koffi'), findsOneWidget);
      expect(find.text('1\u00A0500\u00A0FCFA'), findsOneWidget);

      // La ligne ouvre la vente : annoncée comme un bouton.
      expect(
        tester.getSemantics(find.text('Koffi')),
        isSemantics(isButton: true, hasTapAction: true),
      );

      await tester.tap(find.text('Voir plus'));
      await tester.pumpAndSettle();
      expect(find.text('Vente'), findsNWidgets(2));
      expect(find.text('1\u00A0500\u00A0FCFA'), findsOneWidget);
      expect(find.text('700\u00A0FCFA'), findsOneWidget);
      expect(find.text('Voir plus'), findsNothing);
    });

    testWidgets('échec : message et « Réessayer »', (tester) async {
      when(() => activity.operationsToReview()).thenThrow(Exception('réseau'));
      await pumpPage(tester);
      expect(find.text('Chargement impossible'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });
  });
}
