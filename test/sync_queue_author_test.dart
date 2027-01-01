import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/session/operation_author.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/database/app_database.dart';

void main() {
  late AppDatabase db;
  Operator? operator;
  String? deviceId;
  late SyncQueueRepository queue;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    operator = (memberId: 'm-owner', level: AuthLevel.server);
    deviceId = 'dev-1';
    queue = SyncQueueRepository(
      db: db,
      currentOperator: () => operator,
      deviceId: () async => deviceId,
    );
  });
  tearDown(() => db.close());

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

  Future<SyncQueueData> entryOf(String id) => (db.select(
    db.syncQueue,
  )..where((t) => t.entityId.equals(id))).getSingle();

  Map<String, dynamic> payloadOf(SyncQueueData entry) =>
      jsonDecode(entry.payload) as Map<String, dynamic>;

  test('auteur figé à la création, séquence et membre local notés', () async {
    await insertSale('s1');
    await queue.enqueueSale(saleId: 's1', salePayload: {'id': 's1'});

    final entry = await entryOf('s1');
    expect(entry.deviceSeq, 1);
    expect(payloadOf(entry)['author'], {
      'member_id': 'm-owner',
      'device_id': 'dev-1',
      'device_seq': 1,
      'auth_level': 'server',
    });
    final sale = await db.select(db.sales).getSingle();
    expect(sale.performedByMemberId, 'm-owner');
  });

  test('un autre opérateur ensuite ne change pas l’ancienne entrée', () async {
    await insertSale('s1');
    await queue.enqueueSale(saleId: 's1', salePayload: {'id': 's1'});
    operator = (memberId: 'm-cashier', level: AuthLevel.device);
    await insertSale('s2');
    await queue.enqueueSale(saleId: 's2', salePayload: {'id': 's2'});

    final first = payloadOf(await entryOf('s1'))['author'] as Map;
    final second = payloadOf(await entryOf('s2'))['author'] as Map;
    expect(first['member_id'], 'm-owner');
    expect(second['member_id'], 'm-cashier');
    expect(second['device_seq'], 2);
    expect(second['auth_level'], 'device');
  });

  test(
    'sans opérateur ou sans appareil enregistré : pas d’enveloppe',
    () async {
      operator = null;
      await insertSale('s1');
      await queue.enqueueSale(saleId: 's1', salePayload: {'id': 's1'});
      operator = (memberId: 'm-owner', level: AuthLevel.server);
      deviceId = null;
      await insertSale('s2');
      await queue.enqueueSale(saleId: 's2', salePayload: {'id': 's2'});

      for (final id in ['s1', 's2']) {
        final entry = await entryOf(id);
        expect(entry.deviceSeq, isNull);
        expect(payloadOf(entry).containsKey('author'), isFalse);
      }
      final sales = await db.select(db.sales).get();
      expect(sales.map((s) => s.performedByMemberId), everyElement(isNull));
    },
  );

  test('ouverture et clôture de caisse : colonnes de la session', () async {
    await db
        .into(db.cashSessions)
        .insert(
          CashSessionsCompanion.insert(
            id: 'cs1',
            deviceId: 'cash-dev',
            status: 'open',
            openingAmount: '0',
            openedAt: DateTime.utc(2026, 12, 1),
          ),
        );
    await queue.enqueueCashSessionOpen(
      sessionId: 'cs1',
      payload: {'id': 'cs1'},
    );
    operator = (memberId: 'm-cashier', level: AuthLevel.server);
    await queue.enqueueCashSessionClose(sessionId: 'cs1', payload: {});

    final session = await db.select(db.cashSessions).getSingle();
    expect(session.openedByMemberId, 'm-owner');
    expect(session.closedByMemberId, 'm-cashier');
    final seqs = (await db.select(db.syncQueue).get()).map((e) => e.deviceSeq);
    expect(seqs, [1, 2]);
  });

  test('en attente par type : même total que le compteur, refusées et '
      'envoyées exclues', () async {
    await insertSale('s1');
    await insertSale('s2');
    await insertSale('s3');
    for (final id in ['s1', 's2', 's3']) {
      await queue.enqueueSale(saleId: id, salePayload: {'id': id});
    }
    await (db.update(db.syncQueue)..where((t) => t.entityId.equals('s3')))
        .write(const SyncQueueCompanion(status: Value('rejected')));

    final byType = await queue.watchPendingByType().first;
    expect(byType, {'sale': 2});
    expect(await queue.pendingCount(), 2);
  });
}
