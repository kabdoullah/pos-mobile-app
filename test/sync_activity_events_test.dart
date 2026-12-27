import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/api_models/sync_responses_dto.dart';
import 'package:mobile/core/session/activity_log.dart';
import 'package:mobile/core/session/operation_author.dart';
import 'package:mobile/core/sync/cash_sync_remote_datasource.dart';
import 'package:mobile/core/sync/push_service.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/core/sync/sync_remote_datasource.dart';
import 'package:mobile/database/app_database.dart';
import 'package:mocktail/mocktail.dart';

class _Remote extends Mock implements SyncRemoteDataSource {}

class _CashRemote extends Mock implements CashRegisterRemoteDataSource {}

/// Événements de l'appareil (phase 9) : mise en file avec séquence et
/// auteur, puis envoi par `POST /sync/activity` après les opérations.
void main() {
  late AppDatabase db;
  Operator? operator;
  String? deviceId;
  late SyncQueueRepository queue;
  late ActivityLog log;
  late _Remote remote;
  late PushService push;

  setUpAll(() {
    registerFallbackValue(const SalesSyncBatchRequestDto(sales: []));
    registerFallbackValue(const ActivitySyncBatchRequestDto(events: []));
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    operator = (memberId: 'm-owner', level: AuthLevel.server);
    deviceId = 'dev-1';
    queue = SyncQueueRepository(
      db: db,
      currentOperator: () => operator,
      deviceId: () async => deviceId,
    );
    log = ActivityLog(queue);
    remote = _Remote();
    push = PushService(
      remoteDataSource: remote,
      cashRemoteDataSource: _CashRemote(),
      queueRepository: queue,
      db: db,
    );
  });
  tearDown(() => db.close());

  Future<List<SyncQueueData>> activityEntries() =>
      (db.select(db.syncQueue)
            ..where(
              (t) => t.entityType.equals(SyncQueueRepository.activityEventType),
            )
            ..orderBy([(t) => drift.OrderingTerm(expression: t.id)]))
          .get();

  Map<String, dynamic> payloadOf(SyncQueueData entry) =>
      jsonDecode(entry.payload) as Map<String, dynamic>;

  /// Le serveur répond [status] à chaque événement envoyé ; les lots reçus
  /// sont gardés dans la liste retournée.
  List<List<Map<String, dynamic>>> answerAll(
    String status, {
    String? errorCode,
  }) {
    final batches = <List<Map<String, dynamic>>>[];
    when(() => remote.pushActivity(any())).thenAnswer((inv) async {
      final batch =
          inv.positionalArguments.first as ActivitySyncBatchRequestDto;
      batches.add(batch.events);
      return ActivitySyncBatchResponseDto(
        results: [
          for (final event in batch.events)
            ActivitySyncResultDto(
              id: event['id'] as String,
              status: status,
              errorCode: errorCode,
            ),
        ],
      );
    });
    return batches;
  }

  group('mise en file', () {
    test('séquence et auteur figés, comme une opération', () async {
      await log.handoverSkipped(
        fromMemberId: 'm-owner',
        toMemberId: 'm-cashier',
        cashSessionId: 'cs1',
      );
      final entry = (await activityEntries()).single;
      final payload = payloadOf(entry);
      expect(entry.deviceSeq, 1);
      expect(payload['event_type'], 'cash_handover_skipped');
      expect(payload['id'], entry.entityId);
      expect(payload['occurred_at'], endsWith('Z'));
      expect(payload['details'], {
        'to_member_id': 'm-cashier',
        'cash_session_id': 'cs1',
      });
      // L'opérateur courant garde son niveau.
      expect(payload['author'], {
        'member_id': 'm-owner',
        'device_id': 'dev-1',
        'device_seq': 1,
        'auth_level': 'server',
      });
    });

    test('auteur autre que l’opérateur : niveau « device »', () async {
      await log.pinLocked('m-cashier');
      final payload = payloadOf((await activityEntries()).single);
      expect(payload['author'], containsPair('member_id', 'm-cashier'));
      expect(payload['author'], containsPair('auth_level', 'device'));
      expect(payload.containsKey('details'), isFalse);
    });

    test('sans appareil enregistré : rien en file', () async {
      deviceId = null;
      await log.pinLocked('m-cashier');
      await log.operatorUnlocked('m-owner');
      expect(await activityEntries(), isEmpty);
    });

    test('un événement en attente compte dans la synchro', () async {
      await log.pinLocked('m-cashier');
      expect(await queue.watchPendingCount().first, 1);
    });
  });

  group('operator_switched', () {
    test('premier choix sans `from_member_id`, puis le précédent', () async {
      await log.operatorUnlocked('m-owner');
      await log.operatorUnlocked('m-cashier');
      final events = [for (final e in await activityEntries()) payloadOf(e)];
      expect(events.first['details'], isNull);
      expect(events.first['author'], containsPair('member_id', 'm-owner'));
      expect(events.last['details'], {'from_member_id': 'm-owner'});
      expect(events.last['author'], containsPair('member_id', 'm-cashier'));
    });

    test('le même membre revient, même après un redémarrage : rien', () async {
      await log.operatorUnlocked('m-owner');
      // Nouveau journal sur la même base : l'app a redémarré.
      await ActivityLog(queue).operatorUnlocked('m-owner');
      expect(await activityEntries(), hasLength(1));
    });

    test('autre enregistrement d’appareil : repart de zéro', () async {
      await log.operatorUnlocked('m-owner');
      deviceId = 'dev-2';
      await log.operatorUnlocked('m-owner');
      final last = payloadOf((await activityEntries()).last);
      expect(last['details'], isNull);
      expect(last['author'], containsPair('device_id', 'dev-2'));
    });
  });

  group('envoi', () {
    Future<void> insertSale(String id) => db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            id: id,
            receiptNumber: 0,
            totalAmount: '1000',
            vatAmount: '0',
            paymentMethod: 'cash',
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );

    test('après les ventes, même créées plus tard', () async {
      await log.operatorUnlocked('m-owner');
      await insertSale('s1');
      await queue.enqueueSale(
        saleId: 's1',
        salePayload: {
          'id': 's1',
          'total_amount': '1000',
          'vat_amount': '0',
          'payment_method': 'cash',
          'created_at': '2026-12-01T00:00:00.000Z',
          'items': <Object>[],
        },
      );
      final calls = <String>[];
      when(() => remote.pushSales(any())).thenAnswer((_) async {
        calls.add('sales');
        return const SalesSyncBatchResponseDto(
          processed: 1,
          results: [SaleSyncResultDto(id: 's1', status: 'created')],
        );
      });
      when(() => remote.pushActivity(any())).thenAnswer((inv) async {
        calls.add('activity');
        final batch =
            inv.positionalArguments.first as ActivitySyncBatchRequestDto;
        return ActivitySyncBatchResponseDto(
          results: [
            ActivitySyncResultDto(
              id: batch.events.single['id'] as String,
              status: 'created',
            ),
          ],
        );
      });

      await push.pushPendingOperations();

      expect(calls, ['sales', 'activity']);
      expect((await activityEntries()).single.status, 'synced');
    });

    test('lots de 50 au plus, envoyés tels qu’en file', () async {
      for (var i = 0; i < 51; i++) {
        await log.pinLocked('m-cashier');
      }
      final batches = answerAll('created');

      await push.pushPendingOperations();

      expect(batches.map((b) => b.length), [50, 1]);
      final entries = await activityEntries();
      expect(batches.first.first, payloadOf(entries.first));
      expect(entries.every((e) => e.status == 'synced'), isTrue);
    });

    test('déjà reçu : retiré de la file', () async {
      await log.pinLocked('m-cashier');
      answerAll('already_exists');
      await push.pushPendingOperations();
      expect((await activityEntries()).single.status, 'synced');
    });

    test('refusé : rangé dans « Opérations refusées »', () async {
      await log.handoverSkipped(
        fromMemberId: 'm-owner',
        toMemberId: 'm-cashier',
        cashSessionId: 'cs1',
      );
      answerAll('rejected', errorCode: 'cash_session_not_found');

      await push.pushPendingOperations();

      final rejected = await queue.watchRejectedOperations().first;
      expect(rejected.single.typeLabel, 'Passation de caisse ignorée');
      expect(rejected.single.reasonLabel, 'Caisse inconnue du serveur');
    });

    test('échec ou réseau : réessayé', () async {
      await log.pinLocked('m-cashier');
      answerAll('failed');
      await push.pushPendingOperations();
      final entry = (await activityEntries()).single;
      expect(entry.status, 'pending');
      expect(entry.retryCount, 1);

      when(() => remote.pushActivity(any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/api/v1/sync/activity'),
          type: DioExceptionType.connectionError,
        ),
      );
      await expectLater(
        push.pushPendingOperations(),
        throwsA(isA<ConnectionException>()),
      );
      expect((await activityEntries()).single.retryCount, 2);
    });

    test('lot refusé en 422 : refus définitif', () async {
      await log.pinLocked('m-cashier');
      final options = RequestOptions(path: '/api/v1/sync/activity');
      when(() => remote.pushActivity(any())).thenThrow(
        DioException(
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 422),
          type: DioExceptionType.badResponse,
        ),
      );
      await push.pushPendingOperations();
      expect((await activityEntries()).single.status, 'rejected');
    });

    test('session dont l’ouverture est en file : l’événement attend', () async {
      // Ouverture en file, que le serveur ne reçoit pas encore.
      await db
          .into(db.syncQueue)
          .insert(
            SyncQueueCompanion.insert(
              entityType: 'cash_session_open',
              entityId: 'cs1',
              payload: jsonEncode({'session_id': 'cs1'}),
              createdAt: DateTime.now(),
              status: const drift.Value('pending'),
            ),
          );
      await log.handoverSkipped(
        fromMemberId: 'm-owner',
        toMemberId: 'm-cashier',
        cashSessionId: 'cs1',
      );
      await log.pinLocked('m-cashier');
      final batches = answerAll('created');

      await push.pushPendingOperations();

      // Seul `pin_locked` part ; la passation attend, sans essai compté.
      expect(batches.single.single['event_type'], 'pin_locked');
      final waiting = (await activityEntries()).first;
      expect(waiting.status, 'pending');
      expect(waiting.retryCount, 0);
    });
  });

  test('libellés des refus d’événements', () {
    RejectedOperation rejected(String eventType) => RejectedOperation(
      entityType: SyncQueueRepository.activityEventType,
      entityId: 'e1',
      code: 'member_not_in_store',
      createdAt: DateTime(2026, 12, 7),
      eventType: eventType,
    );
    expect(rejected('operator_switched').typeLabel, 'Changement d’utilisateur');
    expect(rejected('pin_locked').typeLabel, 'PIN bloqué');
    expect(
      rejected('operator_switched').reasonLabel,
      'Membre inconnu de la boutique',
    );
  });
}
