import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../config.dart';
import '../network/network_providers.dart';
import '../time/monotonic_clock.dart';

part 'offline_duration_guard.g.dart';

/// Durée hors ligne de l'appareil (TD-9) : au-delà de
/// [AppConfig.maxOfflineDays] sans contact réussi avec le serveur, un
/// employé ne peut plus ouvrir de session hors ligne (le propriétaire, si).
///
/// La durée est le maximum de deux mesures, gardées dans [DeviceState] :
/// - l'horloge murale depuis le dernier contact (reculer l'heure la réduit) ;
/// - le temps monotone cumulé, sauvegardé régulièrement ([checkpoint]) :
///   changer l'heure ne le modifie pas, et un redémarrage ne fait perdre que
///   le temps écoulé depuis la dernière sauvegarde.
class OfflineDurationGuard {
  /// Crée le garde sur [db], avec l'horloge monotone [monotonic] ;
  /// [deviceId] renvoie l'enregistrement courant (null : appareil non
  /// enregistré, rien n'est mesuré).
  OfflineDurationGuard(this._db, this._monotonic, this._deviceId);

  final AppDatabase _db;
  final MonotonicClock _monotonic;
  final Future<String?> Function() _deviceId;

  /// Dernier contact écrit (horloge monotone), pour ne pas écrire en base à
  /// chaque réponse d'une rafale de requêtes.
  Duration? _lastWrittenContact;

  /// Intervalle minimal entre deux écritures du contact.
  static const _contactThrottle = Duration(minutes: 1);

  /// Le serveur a répondu (quel que soit le statut) : durée hors ligne
  /// remise à zéro.
  Future<void> recordContact() async {
    final deviceId = await _deviceId();
    if (deviceId == null) return;
    final mono = await _monotonic.elapsed();
    final last = _lastWrittenContact;
    if (last != null && mono >= last && mono - last < _contactThrottle) {
      return;
    }
    _lastWrittenContact = mono;
    final reset = DeviceStateCompanion(
      lastContactWall: Value(clock.now().toUtc()),
      offlineMonotonicMs: const Value(0),
      lastMonotonicMs: Value(mono.inMilliseconds),
    );
    await _db
        .into(_db.deviceState)
        .insert(
          reset.copyWith(deviceId: Value(deviceId)),
          onConflict: DoUpdate((_) => reset),
        );
  }

  /// Sauvegarde le temps monotone écoulé depuis la sauvegarde précédente
  /// (toutes les 5 minutes et à chaque mise en arrière-plan).
  Future<void> checkpoint() async {
    final deviceId = await _deviceId();
    if (deviceId == null) return;
    final row = await _row(deviceId);
    if (row == null || row.lastContactWall == null) return;
    final mono = await _monotonic.elapsed();
    await (_db.update(
      _db.deviceState,
    )..where((t) => t.deviceId.equals(deviceId))).write(
      DeviceStateCompanion(
        offlineMonotonicMs: Value(_monotonicTotal(row, mono).inMilliseconds),
        lastMonotonicMs: Value(mono.inMilliseconds),
      ),
    );
  }

  /// Durée hors ligne ; zéro avant le premier contact.
  Future<Duration> offlineDuration() async {
    final deviceId = await _deviceId();
    if (deviceId == null) return Duration.zero;
    final row = await _row(deviceId);
    final contact = row?.lastContactWall;
    if (row == null || contact == null) return Duration.zero;
    final wall = clock.now().toUtc().difference(contact.toUtc());
    final monotonic = _monotonicTotal(row, await _monotonic.elapsed());
    return Duration(
      milliseconds: math.max(wall.inMilliseconds, monotonic.inMilliseconds),
    );
  }

  /// True au-delà de [AppConfig.maxOfflineDays] sans contact.
  Future<bool> isBeyondLimit() async =>
      await offlineDuration() > const Duration(days: AppConfig.maxOfflineDays);

  /// Temps monotone cumulé à l'instant [mono] : le cumul sauvegardé plus le
  /// temps écoulé depuis la sauvegarde. Après un redémarrage (horloge plus
  /// petite que la valeur sauvegardée), seul le temps depuis le démarrage
  /// s'ajoute.
  static Duration _monotonicTotal(DeviceStateData row, Duration mono) {
    final last = row.lastMonotonicMs;
    final now = mono.inMilliseconds;
    final elapsed = last != null && now >= last ? now - last : now;
    return Duration(milliseconds: row.offlineMonotonicMs + elapsed);
  }

  Future<DeviceStateData?> _row(String deviceId) => (_db.select(
    _db.deviceState,
  )..where((t) => t.deviceId.equals(deviceId))).getSingleOrNull();
}

/// Garde de la durée hors ligne (TD-9), partagé par l'intercepteur de
/// contact, le verrouillage de session et l'ouverture hors ligne.
@Riverpod(keepAlive: true)
OfflineDurationGuard offlineDurationGuard(Ref ref) {
  final tokens = ref.watch(tokenStorageProvider);
  return OfflineDurationGuard(
    ref.watch(databaseProvider),
    ref.watch(monotonicClockProvider),
    tokens.getDeviceId,
  );
}
