import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/config.dart';
import '../../../../core/sync/offline_duration_guard.dart';
import '../../../../core/time/monotonic_clock.dart';
import 'auth_providers.dart';

part 'session_lock_provider.g.dart';

/// Verrouille la session après `AppConfig.sessionLockMinutes` minutes sans
/// interaction : repasse en `AuthPinRequired` via [Auth.lock], le routeur
/// ouvre alors l'écran PIN.
///
/// L'activité est signalée par [recordActivity] (chaque toucher, voir
/// `PosMobileApp`). Le temps passé en arrière-plan compte : au retour, l'écart
/// à la dernière activité est comparé à l'horloge, les timers n'étant pas
/// fiables quand l'app est suspendue.
///
/// Met aussi fin à la session d'opérateur 12 h après le déverrouillage
/// ([Auth.endOperatorSession]), mesuré avec l'horloge monotone (veille
/// comprise, insensible à l'heure du téléphone) : vérifié au retour au
/// premier plan et par une minuterie.
@Riverpod(keepAlive: true)
class SessionLock extends _$SessionLock with WidgetsBindingObserver {
  static const _timeout = Duration(minutes: AppConfig.sessionLockMinutes);

  /// Durée maximale d'une session d'opérateur (ADR-0020 du backend).
  static const operatorSessionLimit = Duration(hours: 12);

  DateTime _lastActivity = clock.now();
  Timer? _timer;

  /// Horloge monotone au déverrouillage, ou null hors session.
  Duration? _sessionStart;
  Timer? _sessionTimer;

  /// Sauvegarde régulière du temps hors ligne (TD-9).
  Timer? _offlineCheckpoint;

  @override
  void build() {
    WidgetsBinding.instance.addObserver(this);
    _offlineCheckpoint = Timer.periodic(
      const Duration(minutes: AppConfig.offlineCheckpointMinutes),
      (_) => _saveOfflineTime(),
    );
    ref.listen<AsyncValue<AuthStatus>>(authProvider, (previous, next) {
      if (next.value is AuthAuthenticated) {
        // Déjà armé (ex. AsyncLoading qui conserve la valeur) : on garde
        // l'échéance en cours.
        if (_timer == null) recordActivity();
        if (_sessionTimer == null) _startOperatorSession();
      } else {
        _cancel();
        _endOperatorSessionWatch();
      }
    }, fireImmediately: true);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _offlineCheckpoint?.cancel();
      _cancel();
      _endOperatorSessionWatch();
    });
  }

  MonotonicClock get _monotonic => ref.read(monotonicClockProvider);

  void _startOperatorSession() {
    _sessionTimer = Timer(
      operatorSessionLimit,
      () => unawaited(_checkOperatorSession()),
    );
    unawaited(
      _monotonic.elapsed().then((now) {
        // Session terminée pendant la lecture : rien à mémoriser.
        if (_sessionTimer != null) _sessionStart = now;
      }),
    );
  }

  void _endOperatorSessionWatch() {
    _sessionStart = null;
    _sessionTimer?.cancel();
    _sessionTimer = null;
  }

  /// Plus de 12 h depuis le déverrouillage : fin de la session. Une horloge
  /// monotone plus petite que le départ signale un redémarrage : la limite
  /// est alors atteinte par prudence.
  Future<void> _checkOperatorSession() async {
    final start = _sessionStart;
    if (start == null || !_isAuthenticated) return;
    final now = await _monotonic.elapsed();
    if (now < start || now - start >= operatorSessionLimit) {
      _endOperatorSessionWatch();
      await ref.read(authProvider.notifier).endOperatorSession();
    }
  }

  bool get _isAuthenticated =>
      ref.read(authProvider).value is AuthAuthenticated;

  /// Signale une interaction de l'utilisateur : repousse le verrouillage.
  /// Sans effet hors de `Authenticated`.
  void recordActivity() {
    if (!_isAuthenticated) return;
    _lastActivity = clock.now();
    _arm(_timeout);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _saveOfflineTime();
    if (state != AppLifecycleState.resumed || !_isAuthenticated) return;
    unawaited(_checkOperatorSession());
    final remaining = _timeout - clock.now().difference(_lastActivity);
    if (remaining <= Duration.zero) {
      _lock();
    } else {
      _arm(remaining);
    }
  }

  /// Sauvegarde le temps hors ligne cumulé ; un échec n'est pas bloquant
  /// (seul le temps depuis la dernière sauvegarde serait perdu).
  void _saveOfflineTime() {
    unawaited(
      Future(
        () => ref.read(offlineDurationGuardProvider).checkpoint(),
      ).catchError((Object _) {}),
    );
  }

  void _arm(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, _lock);
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void _lock() {
    _cancel();
    ref.read(authProvider.notifier).lock();
  }
}
