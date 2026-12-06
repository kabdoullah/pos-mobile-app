import 'package:drift/drift.dart';

import '../../database/app_database.dart';

/// Compteur `device_seq` d'un enregistrement d'appareil (phase 6a du
/// backend) : strictement croissant, indépendant de l'heure du téléphone,
/// jamais remis à zéro (table [DeviceState], gardée au changement de compte).
/// Garde aussi la `roster_version` des membres appliquée (phase 7a).
class DeviceSequence {
  /// Crée le compteur sur [db].
  const DeviceSequence(this._db);

  final AppDatabase _db;

  /// Borne du serveur (exclue).
  static const maxSeq = 9007199254740992; // 2^53

  /// Alloue la prochaine séquence de [deviceId]. À appeler **dans la même
  /// transaction** que l'écriture de l'opération et de son entrée de file :
  /// une transaction annulée ne consomme pas de séquence.
  Future<int> allocate(String deviceId) async {
    final row = await _row(deviceId);
    final seq = row?.nextSeq ?? 1;
    await _write(deviceId, row, nextSeq: seq + 1);
    return seq;
  }

  /// Dernière séquence allouée (`X-Device-Seq-Head`), 0 si aucune.
  Future<int> head(String deviceId) async =>
      ((await _row(deviceId))?.nextSeq ?? 1) - 1;

  /// `X-Min-Next-Seq` du serveur : `next_seq = max(next_seq, min)`. Protège
  /// d'un effacement local accidentel. Valeur hors bornes ignorée.
  Future<void> raiseTo(String deviceId, int minNextSeq) async {
    if (minNextSeq < 1 || minNextSeq >= maxSeq) return;
    await _db.transaction(() async {
      final row = await _row(deviceId);
      if ((row?.nextSeq ?? 1) >= minNextSeq) return;
      await _write(deviceId, row, nextSeq: minNextSeq);
    });
  }

  /// `roster_version` des membres appliquée (`X-Roster-Version`), ou null.
  Future<int?> rosterVersion(String deviceId) async =>
      (await _row(deviceId))?.rosterVersion;

  /// Enregistre la `roster_version` appliquée : **après** l'application du
  /// delta, jamais avant.
  Future<void> setRosterVersion(String deviceId, int version) =>
      _db.transaction(() async {
        await _write(deviceId, await _row(deviceId), rosterVersion: version);
      });

  /// Écrit la ligne entière : les colonnes non modifiées sont recopiées.
  Future<void> _write(
    String deviceId,
    DeviceStateData? row, {
    int? nextSeq,
    int? rosterVersion,
  }) => _db
      .into(_db.deviceState)
      .insertOnConflictUpdate(
        DeviceStateCompanion.insert(
          deviceId: deviceId,
          nextSeq: Value(nextSeq ?? row?.nextSeq ?? 1),
          rosterVersion: Value(rosterVersion ?? row?.rosterVersion),
        ),
      );

  Future<DeviceStateData?> _row(String deviceId) => (_db.select(
    _db.deviceState,
  )..where((t) => t.deviceId.equals(deviceId))).getSingleOrNull();
}
