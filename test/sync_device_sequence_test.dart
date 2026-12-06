import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/sync/device_sequence.dart';
import 'package:mobile/core/sync/local_data_reset_service.dart';
import 'package:mobile/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late AppDatabase db;
  late DeviceSequence sequence;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    sequence = DeviceSequence(db);
  });
  tearDown(() => db.close());

  test('alloue 1, 2, 3 par appareil ; head = dernière allouée', () async {
    expect(await sequence.head('d1'), 0);
    expect(await sequence.allocate('d1'), 1);
    expect(await sequence.allocate('d1'), 2);
    expect(await sequence.allocate('d2'), 1);
    expect(await sequence.allocate('d1'), 3);
    expect(await sequence.head('d1'), 3);
  });

  test('transaction annulée : séquence non consommée', () async {
    await expectLater(
      db.transaction(() async {
        await sequence.allocate('d1');
        throw StateError('échec de l’écriture');
      }),
      throwsStateError,
    );
    expect(await sequence.allocate('d1'), 1);
  });

  test('raiseTo ne fait que monter, borne ignorée', () async {
    await sequence.allocate('d1');
    await sequence.raiseTo('d1', 40);
    expect(await sequence.allocate('d1'), 40);
    await sequence.raiseTo('d1', 5);
    expect(await sequence.allocate('d1'), 41);
    await sequence.raiseTo('d1', DeviceSequence.maxSeq);
    await sequence.raiseTo('d1', 0);
    expect(await sequence.head('d1'), 41);
  });

  test('roster_version gardée avec la séquence', () async {
    expect(await sequence.rosterVersion('d1'), isNull);
    await sequence.allocate('d1');
    await sequence.setRosterVersion('d1', 7);
    expect(await sequence.rosterVersion('d1'), 7);
    expect(await sequence.allocate('d1'), 2);
    await sequence.raiseTo('d1', 10);
    expect(await sequence.rosterVersion('d1'), 7);
  });

  test('changement de compte : membres effacés, séquence gardée', () async {
    await sequence.allocate('d1');
    await db
        .into(db.members)
        .insert(
          MembersCompanion.insert(
            id: 'm1',
            displayName: 'Awa',
            role: 'cashier',
            isActive: true,
            credentialVersion: 1,
            pinSet: true,
          ),
        );

    await LocalDataResetService(db).wipeBusinessData();

    expect(await db.select(db.members).get(), isEmpty);
    expect(await sequence.allocate('d1'), 2);
  });

  test('migration v11 → v12 : données gardées, colonnes ajoutées', () async {
    final file = File(
      '${Directory.systemTemp.createTempSync('pos_migration_v12').path}'
      '/db.sqlite',
    );
    // Base au schéma courant, ramenée à v11 : nouvelles tables et colonnes
    // retirées.
    final current = AppDatabase.forTesting(NativeDatabase(file));
    await current
        .into(current.sales)
        .insert(
          SalesCompanion.insert(
            id: 'sale-1',
            receiptNumber: 12,
            totalAmount: '2500',
            vatAmount: '0',
            paymentMethod: 'cash',
            createdAt: DateTime.utc(2026, 11, 2),
          ),
        );
    await current
        .into(current.syncQueue)
        .insert(
          SyncQueueCompanion.insert(
            entityType: 'sale',
            entityId: 'sale-1',
            payload: '{}',
            createdAt: DateTime.utc(2026, 11, 2),
          ),
        );
    await current.close();
    final raw = sqlite.sqlite3.open(file.path)
      ..execute('''
        DROP TABLE device_state;
        DROP TABLE members;
        ALTER TABLE sales DROP COLUMN performed_by_member_id;
        ALTER TABLE sale_returns DROP COLUMN performed_by_member_id;
        ALTER TABLE cash_movements DROP COLUMN performed_by_member_id;
        ALTER TABLE cash_sessions DROP COLUMN opened_by_member_id;
        ALTER TABLE cash_sessions DROP COLUMN closed_by_member_id;
        ALTER TABLE sync_queue DROP COLUMN device_seq;
        PRAGMA user_version = 11;
      ''');
    raw.close();

    final migrated = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(migrated.close);

    final sale = await migrated.select(migrated.sales).getSingle();
    expect(sale.receiptNumber, 12);
    expect(sale.performedByMemberId, isNull);
    final entry = await migrated.select(migrated.syncQueue).getSingle();
    expect(entry.deviceSeq, isNull);
    expect(await migrated.select(migrated.deviceState).get(), isEmpty);
    expect(await DeviceSequence(migrated).allocate('d1'), 1);
  });
}
