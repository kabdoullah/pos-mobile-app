import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/activity/data/activity_remote_datasource.dart';
import 'package:mobile/features/activity/data/activity_repository_impl.dart';
import 'package:mobile/features/activity/domain/entities/activity_item.dart';
import 'package:mobile/features/activity/domain/repositories/activity_repository.dart';
import 'package:mobile/features/activity/presentation/activity_labels.dart';
import 'package:mobile/features/activity/presentation/pages/activity_page.dart';
import 'package:mobile/features/activity/providers/activity_di_providers.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/domain/repositories/members_repository.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ActivityRemoteDataSource {}

class _MockActivity extends Mock implements ActivityRepository {}

class _MockMembers extends Mock implements MembersRepository {}

const _koffi = StoreMember(
  id: 'c1',
  displayName: 'Koffi',
  role: MemberRole.cashier,
  isActive: false,
  pinSet: true,
  credentialVersion: 1,
);

const _awa = StoreMember(
  id: 'm1',
  displayName: 'Awa',
  role: MemberRole.owner,
  isActive: true,
  pinSet: true,
  credentialVersion: 1,
);

ActivityItem _item(
  ActivityKind kind, {
  String? eventType,
  String? memberId = 'c1',
  String? target,
  Map<String, Object?> details = const {},
  String? amount,
  bool toReview = false,
  DateTime? at,
  DateTime? clientAt,
}) => ActivityItem(
  kind: kind,
  eventType: eventType,
  id: 'id-${kind.key}-$eventType',
  memberId: memberId,
  targetMemberId: target,
  at: at ?? DateTime.utc(2026, 12, 7, 15, 26),
  clientAt: clientAt,
  amount: amount == null ? null : Decimal.parse(amount),
  toReview: toReview,
  details: details,
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      ActivityQuery(from: DateTime(2026), to: DateTime(2026)),
    );
    return initializeDateFormatting('fr_FR');
  });

  group('contrat GET /activity', () {
    test(
      'page décodée ; nature inconnue ignorée ; paramètres envoyés',
      () async {
        final remote = _MockRemote();
        when(
          () => remote.activity(
            50,
            from: any(named: 'from'),
            to: any(named: 'to'),
            memberId: any(named: 'memberId'),
            kinds: any(named: 'kinds'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer(
          (_) async => ActivityPageDto.fromJson({
            'items': [
              {
                'kind': 'event',
                'event_type': 'operator_switched',
                'id': 'e1',
                'member_id': 'c1',
                'target_member_id': 'm1',
                'device_id': 'd1',
                'at': '2026-12-07T15:26:24Z',
                'client_at': '2026-12-07T15:26:20Z',
                'attribution_status': null,
                'amount': null,
                'details': {'from_member_id': 'm1'},
              },
              {
                'kind': 'sale',
                'event_type': null,
                'id': 's1',
                'member_id': 'c1',
                'target_member_id': null,
                'device_id': 'd1',
                'at': '2026-12-07T15:20:00Z',
                'client_at': null,
                'attribution_status': 'offline_window',
                'amount': '5000.00',
                'details': {'receipt_number': 4},
              },
              {
                'kind': 'future_kind',
                'id': 'x',
                'at': '2026-12-07T15:00:00Z',
                'details': <String, Object?>{},
              },
            ],
            'next_cursor': 'c2',
            'has_more': true,
          }),
        );

        final page = await ActivityRepositoryImpl(remote: remote).activity(
          ActivityQuery(
            from: DateTime.utc(2026, 12, 1),
            to: DateTime.utc(2026, 12, 8),
            memberId: 'c1',
            kinds: const {ActivityKind.sale, ActivityKind.event},
          ),
        );

        expect(page.items, hasLength(2));
        expect(page.items.first.eventType, 'operator_switched');
        expect(page.items.first.targetMemberId, 'm1');
        expect(page.items.last.amount, Decimal.parse('5000'));
        expect(page.items.last.toReview, isTrue);
        expect(page.nextCursor, 'c2');
        final call = verify(
          () => remote.activity(
            50,
            from: captureAny(named: 'from'),
            to: captureAny(named: 'to'),
            memberId: captureAny(named: 'memberId'),
            kinds: captureAny(named: 'kinds'),
            cursor: any(named: 'cursor'),
          ),
        ).captured;
        expect(call[0], '2026-12-01T00:00:00.000Z');
        expect(call[1], '2026-12-08T00:00:00.000Z');
        expect(call[2], 'c1');
        expect(call[3], unorderedEquals(['sale', 'event']));
      },
    );

    test('has_more faux : pas de page suivante', () {
      final page = ActivityPageDto.fromJson({
        'items': <Object>[],
        'next_cursor': 'abc',
        'has_more': false,
      });
      expect(page.nextCursor, isNull);
    });
  });

  group('libellés', () {
    test('titres', () {
      expect(
        activityTitle(
          _item(ActivityKind.sale, details: {'receipt_number': 12}),
        ),
        'Vente n° 12',
      );
      expect(
        activityTitle(
          _item(
            ActivityKind.event,
            eventType: 'product_updated',
            details: {'name': 'Riz 5kg'},
          ),
        ),
        'Produit modifié : Riz 5kg',
      );
      expect(
        activityTitle(_item(ActivityKind.event, eventType: 'pin_locked')),
        'PIN bloqué (hors ligne)',
      );
      expect(
        activityTitle(_item(ActivityKind.event, eventType: 'not_yet_known')),
        'Événement',
      );
      expect(
        activityTitle(
          _item(ActivityKind.cashMovement, details: {'type': 'cash_out'}),
        ),
        'Sortie d’espèces',
      );
    });

    test('prix modifié : ancien et nouveau ; prix d’achat seulement nommé', () {
      expect(
        activityDetail(
          _item(
            ActivityKind.event,
            eventType: 'product_updated',
            details: {
              'changed': ['selling_price'],
              'selling_price': {'old': '5000.00', 'new': '5500.00'},
            },
          ),
        ),
        'Prix : ${formatAmount(Decimal.parse('5000'))} → '
        '${formatFcfa(Decimal.parse('5500'))}',
      );
      expect(
        activityDetail(
          _item(
            ActivityKind.event,
            eventType: 'product_updated',
            details: {
              'changed': ['purchase_price', 'min_stock'],
            },
          ),
        ),
        'Modifié : prix d’achat, stock minimum',
      );
    });

    test('écart de clôture et ajustement de stock', () {
      expect(
        activityDetail(
          _item(
            ActivityKind.cashClose,
            details: {'discrepancy_amount': '-500.00'},
          ),
        ),
        'Écart : −500 FCFA',
      );
      expect(
        activityDetail(
          _item(
            ActivityKind.stockAdjustment,
            details: {'quantity_delta': 3, 'resulting_stock': 15},
          ),
        ),
        '+3, stock 15',
      );
    });

    test('personnes : auteur, membre visé, système', () {
      expect(
        activityPeople(_item(ActivityKind.sale), author: 'Koffi', target: null),
        'Par Koffi',
      );
      expect(
        activityPeople(
          _item(ActivityKind.event, eventType: 'member_disabled', target: 'c2'),
          author: 'Awa',
          target: 'Koffi',
        ),
        'Awa → Koffi',
      );
      expect(
        activityPeople(
          _item(ActivityKind.event, memberId: null),
          author: null,
          target: null,
        ),
        'Système',
      );
    });
  });

  group('écran « Activité »', () {
    late _MockActivity activity;
    late _MockMembers members;

    setUp(() {
      activity = _MockActivity();
      members = _MockMembers();
      when(() => members.findLocal('c1')).thenAnswer((_) async => _koffi);
      when(() => members.findLocal('m1')).thenAnswer((_) async => _awa);
      when(
        () => members.localMembers(),
      ).thenAnswer((_) async => const [_awa, _koffi]);
    });

    void answer(ActivityFeedPage page) => when(
      () => activity.activity(any(), cursor: any(named: 'cursor')),
    ).thenAnswer((_) async => page);

    List<ActivityQuery> queries() => [
      for (final call in verify(
        () => activity.activity(captureAny(), cursor: any(named: 'cursor')),
      ).captured)
        call as ActivityQuery,
    ];

    Future<void> pumpPage(
      WidgetTester tester, {
      String? memberId,
      bool online = true,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(online)),
            activityRepositoryProvider.overrideWithValue(activity),
            membersRepositoryProvider.overrideWithValue(members),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: ActivityPage(memberId: memberId),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lignes, badge « À vérifier », « Voir plus »', (tester) async {
      when(
        () => activity.activity(any(), cursor: any(named: 'cursor')),
      ).thenAnswer((inv) async {
        final cursor = inv.namedArguments[#cursor] as String?;
        return cursor == null
            ? ActivityFeedPage(
                items: [
                  _item(
                    ActivityKind.sale,
                    details: {'receipt_number': 4},
                    amount: '5000',
                    toReview: true,
                  ),
                ],
                nextCursor: 'c2',
              )
            : ActivityFeedPage(
                items: [
                  _item(
                    ActivityKind.event,
                    eventType: 'operator_switched',
                    memberId: 'm1',
                    target: 'c1',
                  ),
                ],
              );
      });
      await pumpPage(tester);

      expect(find.text('Vente n° 4'), findsOneWidget);
      expect(find.text('Par Koffi'), findsOneWidget);
      expect(
        find.text('À vérifier : changement d’utilisateur hors ligne'),
        findsOneWidget,
      );
      // Une page de plus à charger : le compte peut encore grandir.
      expect(find.text('À vérifier · 1+'), findsOneWidget);
      expect(find.text('5\u00A0000 FCFA'), findsOneWidget);
      expect(find.text('1 opération'), findsOneWidget);

      await tester.ensureVisible(find.text('Voir plus'));
      await tester.tap(find.text('Voir plus'));
      await tester.pumpAndSettle();
      expect(find.text('Changement d’utilisateur'), findsOneWidget);
      // Awa prend la main après Koffi.
      expect(find.text('Koffi → Awa'), findsOneWidget);
      expect(find.text('Voir plus'), findsNothing);
    });

    testWidgets('filtre de nature : nouvelle requête avec les natures '
        'retenues', (tester) async {
      answer(const ActivityFeedPage(items: []));
      await pumpPage(tester);
      expect(find.text('Aucune activité'), findsOneWidget);

      await tester.tap(find.text('Caisse'));
      await tester.pumpAndSettle();

      final last = queries().last;
      expect(last.kinds, {
        ActivityKind.cashMovement,
        ActivityKind.cashOpen,
        ActivityKind.cashClose,
      });
      expect(last.memberId, isNull);
      expect(last.to.difference(last.from), const Duration(days: 7));
    });

    testWidgets('filtre de membre : désactivé proposé et choisi', (
      tester,
    ) async {
      answer(const ActivityFeedPage(items: []));
      await pumpPage(tester);

      await tester.tap(find.text('Toute l’équipe'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Koffi (désactivé)'));
      await tester.pumpAndSettle();

      expect(queries().last.memberId, 'c1');
      expect(find.text('Koffi'), findsOneWidget);
    });

    testWidgets('depuis un employé : membre fixé, pas de filtre membre', (
      tester,
    ) async {
      answer(const ActivityFeedPage(items: []));
      await pumpPage(tester, memberId: 'c1');

      expect(find.text('Activité de Koffi'), findsOneWidget);
      expect(find.text('Toute l’équipe'), findsNothing);
      expect(queries().single.memberId, 'c1');
    });

    testWidgets('erreur : message et « Réessayer »', (tester) async {
      when(
        () => activity.activity(any(), cursor: any(named: 'cursor')),
      ).thenThrow(Exception('boom'));
      await pumpPage(tester);
      expect(find.text('Chargement impossible'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('« À vérifier » : ne garde que les lignes marquées, sans '
        'filtre de nature côté serveur', (tester) async {
      answer(
        ActivityFeedPage(
          items: [
            _item(
              ActivityKind.sale,
              details: {'receipt_number': 9},
              amount: '12400',
              toReview: true,
            ),
            _item(ActivityKind.sale, details: {'receipt_number': 8}),
          ],
        ),
      );
      await pumpPage(tester);
      expect(find.text('Vente n° 8'), findsOneWidget);

      await tester.tap(find.text('À vérifier · 1'));
      await tester.pumpAndSettle();
      expect(find.text('Vente n° 9'), findsOneWidget);
      expect(find.text('Vente n° 8'), findsNothing);
      expect(queries().last.kinds, isEmpty);
    });

    testWidgets('hors ligne, sécurité, montant sortant', (tester) async {
      answer(
        ActivityFeedPage(
          items: [
            _item(
              ActivityKind.sale,
              details: {'receipt_number': 5},
              at: DateTime.utc(2026, 12, 7, 12, 30),
              clientAt: DateTime.utc(2026, 12, 7, 11, 58),
            ),
            _item(ActivityKind.event, eventType: 'pin_locked'),
            _item(
              ActivityKind.cashMovement,
              details: {'type': 'cash_out', 'reason': 'Transport'},
              amount: '2000',
            ),
          ],
        ),
      );
      await pumpPage(tester);
      final local = DateTime.utc(2026, 12, 7, 11, 58).toLocal();
      expect(
        find.text(
          'Faite hors ligne à ${local.hour}:'
          '${local.minute.toString().padLeft(2, '0')}',
        ),
        findsOneWidget,
      );
      expect(find.text('SÉCURITÉ'), findsOneWidget);
      expect(find.text('−2 000 FCFA'), findsOneWidget);
      expect(find.text('3 opérations'), findsOneWidget);
    });

    testWidgets('hors ligne : journal disponible en ligne', (tester) async {
      answer(const ActivityFeedPage(items: []));
      await pumpPage(tester, online: false);
      expect(find.text('Activité disponible en ligne'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Aucune activité'), findsNothing);
    });
  });

  group('frise', () {
    test('hors ligne au-delà de 2 minutes seulement', () {
      final at = DateTime.utc(2026, 12, 7, 12, 30);
      ActivityItem sale(Duration gap) =>
          _item(ActivityKind.sale, at: at, clientAt: at.subtract(gap));
      expect(offlineAt(sale(const Duration(minutes: 1))), isNull);
      expect(offlineAt(sale(const Duration(minutes: 2))), isNull);
      expect(
        offlineAt(sale(const Duration(minutes: 32))),
        DateTime.utc(2026, 12, 7, 11, 58),
      );
      expect(offlineAt(_item(ActivityKind.sale)), isNull);
    });

    test('événements de sécurité', () {
      bool security(String type) =>
          isSecurityEvent(_item(ActivityKind.event, eventType: type));
      expect(security('pin_locked'), isTrue);
      expect(security('device_revoked'), isTrue);
      expect(security('member_disabled'), isTrue);
      expect(security('attribution_anomaly'), isTrue);
      expect(security('product_updated'), isFalse);
      expect(security('operator_switched'), isFalse);
      expect(security('cash_handover_skipped'), isFalse);
      expect(isSecurityEvent(_item(ActivityKind.sale)), isFalse);
    });

    test('regroupement par jour local', () {
      DateTime local(int day, int hour) => DateTime(2026, 12, day, hour);
      final days = groupByDay([
        _item(ActivityKind.sale, at: local(12, 15)),
        _item(ActivityKind.sale, at: local(12, 9)),
        _item(ActivityKind.sale, at: local(11, 19)),
        _item(ActivityKind.sale, at: local(7, 10)),
      ], DateTime(2026, 12, 12, 18));
      expect(
        [for (final d in days) d.label],
        ['Aujourd’hui', 'Hier', 'Lundi 7 déc.'],
      );
      expect(days.first.date, 'sam. 12 déc.');
      expect(days.first.items, hasLength(2));
      expect(days.last.date, isNull);
    });

    test('compte « À vérifier »', () {
      final items = [
        _item(ActivityKind.sale, toReview: true),
        _item(ActivityKind.sale),
      ];
      expect(reviewCount(items, more: false), '1');
      expect(reviewCount(items, more: true), '1+');
      expect(reviewCount([_item(ActivityKind.sale)], more: true), isNull);
    });
  });
}
