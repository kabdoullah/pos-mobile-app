import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

part 'activity_log.g.dart';

/// Types d'événements d'activité de l'appareil partagé.
enum ActivityEventType {
  /// Un autre membre a pris la main sur l'appareil.
  operatorSwitched('operator_switched'),

  /// Changement de caissier sans passation de caisse (TD-5) : la période
  /// n'est pas imputable individuellement.
  cashHandoverSkipped('cash_handover_skipped');

  const ActivityEventType(this.key);

  /// Valeur envoyée au serveur.
  final String key;
}

/// Journal local des événements d'activité, gardés dans [ActivityEvents]
/// jusqu'à la route `POST /sync/activity` (phase 9), dans l'ordre
/// d'insertion. Aucune `device_seq` n'est allouée : la séquence n'a pas de
/// trou, et ces événements ne sont pas encore envoyés.
class ActivityLog {
  /// Crée le journal.
  ActivityLog(this._db);

  final AppDatabase _db;

  /// Enregistre l'événement [type] avec son détail [payload].
  Future<void> record(
    ActivityEventType type,
    Map<String, Object?> payload,
  ) async {
    await _db
        .into(_db.activityEvents)
        .insert(
          ActivityEventsCompanion.insert(
            id: const Uuid().v4(),
            type: type.key,
            payload: jsonEncode(payload),
            createdAt: clock.now().toUtc(),
          ),
        );
  }
}

/// Journal d'activité de l'appareil.
@Riverpod(keepAlive: true)
ActivityLog activityLog(Ref ref) => ActivityLog(ref.watch(databaseProvider));
