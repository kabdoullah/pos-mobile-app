import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/sync/device_sequence.dart';
import 'package:mobile/core/sync/offline_duration_guard.dart';
import 'package:mobile/core/time/monotonic_clock.dart';
import 'package:mobile/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Horloge monotone réglable : un redémarrage la remet à zéro.
class _FakeMonotonic implements MonotonicClock {
  Duration now = const Duration(hours: 1);

  @override
  Future<Duration> elapsed() async => now;
}

void main() {
  late AppDatabase db;
  late _FakeMonotonic monotonic;
  late DateTime wall;
  late OfflineDurationGuard guard;

  Future<T> at<T>(Future<T> Function() body) =>
      withClock(Clock.fixed(wall), body);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    monotonic = _FakeMonotonic();
    wall = DateTime.utc(2026, 12, 1, 8);
    guard = OfflineDurationGuard(db, monotonic, () async => 'd1');
  });
  tearDown(() => db.close());

  /// Avance les deux horloges de [d] (téléphone allumé, heure juste).
  void elapse(Duration d) {
    wall = wall.add(d);
    monotonic.now += d;
  }

  test('avant tout contact : zéro, jamais au-delà de la limite', () async {
    elapse(const Duration(days: 30));
    expect(await at(guard.offlineDuration), Duration.zero);
    expect(await at(guard.isBeyondLimit), isFalse);
  });

  test('au-delà de 7 jours sans contact : limite atteinte', () async {
    await at(guard.recordContact);
    elapse(const Duration(days: 7));
    expect(await at(guard.isBeyondLimit), isFalse);
    elapse(const Duration(minutes: 1));
    expect(await at(guard.isBeyondLimit), isTrue);
  });

  test('un contact remet la durée à zéro', () async {
    await at(guard.recordContact);
    elapse(const Duration(days: 8));
    expect(await at(guard.isBeyondLimit), isTrue);
    // Nouvelle instance : pas de limitation d'écriture en mémoire.
    guard = OfflineDurationGuard(db, monotonic, () async => 'd1');
    await at(guard.recordContact);
    expect(await at(guard.offlineDuration), Duration.zero);
  });

  test('heure reculée : le temps monotone l’emporte', () async {
    await at(guard.recordContact);
    monotonic.now += const Duration(days: 8);
    // L'heure du téléphone n'avance pas (reculée d'autant).
    expect(await at(guard.isBeyondLimit), isTrue);
  });

  test('redémarrage : seul le temps non sauvegardé est perdu', () async {
    await at(guard.recordContact);
    elapse(const Duration(days: 6));
    await at(guard.checkpoint);
    // Redémarrage 1 h plus tard, heure reculée de 10 jours.
    monotonic.now = const Duration(hours: 2);
    wall = wall.subtract(const Duration(days: 10));
    final duration = await at(guard.offlineDuration);
    expect(duration, const Duration(days: 6, hours: 2));
    monotonic.now += const Duration(days: 1);
    expect(await at(guard.isBeyondLimit), isTrue);
  });

  test('appareil non enregistré : rien n’est mesuré', () async {
    guard = OfflineDurationGuard(db, monotonic, () async => null);
    await at(guard.recordContact);
    expect(await db.select(db.deviceState).get(), isEmpty);
    expect(await at(guard.offlineDuration), Duration.zero);
  });

  test('le contact garde la séquence de l’appareil', () async {
    final sequence = DeviceSequence(db);
    expect(await sequence.allocate('d1'), 1);
    await at(guard.recordContact);
    await at(guard.checkpoint);
    expect(await sequence.allocate('d1'), 2);
  });

  test(
    'migration v12 → v13 : séquence gardée, colonnes et table ajoutées',
    () async {
      final file = File(
        '${Directory.systemTemp.createTempSync('pos_migration_v13').path}'
        '/db.sqlite',
      );
      final current = AppDatabase.forTesting(NativeDatabase(file));
      expect(await DeviceSequence(current).allocate('d1'), 1);
      await current.close();
      final raw = sqlite.sqlite3.open(file.path)
        ..execute('''
        DROP TABLE activity_events;
        ALTER TABLE device_state DROP COLUMN last_contact_wall;
        ALTER TABLE device_state DROP COLUMN offline_monotonic_ms;
        ALTER TABLE device_state DROP COLUMN last_monotonic_ms;
        PRAGMA user_version = 12;
      ''');
      raw.close();

      final migrated = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(migrated.close);
      expect(await DeviceSequence(migrated).allocate('d1'), 2);
      final row = await migrated.select(migrated.deviceState).getSingle();
      expect(row.lastContactWall, isNull);
      expect(row.offlineMonotonicMs, 0);
      expect(await migrated.select(migrated.activityEvents).get(), isEmpty);
    },
  );
}
