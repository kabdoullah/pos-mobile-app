import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'monotonic_clock.g.dart';

/// Horloge monotone : temps écoulé depuis le démarrage du téléphone, veille
/// comprise. Changer l'heure du téléphone ne la modifie pas ; elle repart de
/// zéro au redémarrage (un appelant qui lit une valeur plus petite que celle
/// qu'il a mémorisée sait que le téléphone a redémarré).
///
/// Sert au barème du PIN et à la limite de 12 h d'une session d'opérateur.
abstract interface class MonotonicClock {
  /// Temps écoulé depuis le démarrage.
  Future<Duration> elapsed();
}

/// [MonotonicClock] du système : `SystemClock.elapsedRealtime()` sur Android,
/// `CLOCK_MONOTONIC` sur iOS (canal `ci.pos.macaisse/monotonic`, voir
/// `MainActivity.kt` et `AppDelegate.swift`).
class SystemMonotonicClock implements MonotonicClock {
  /// Crée l'horloge.
  SystemMonotonicClock({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('ci.pos.macaisse/monotonic');

  final MethodChannel _channel;

  // Secours sans canal (tests, plateforme sans implémentation) : chronomètre
  // du processus. Un redémarrage de l'app ressemble alors à un redémarrage du
  // téléphone, ce qui réarme une attente en entier : le sens prudent.
  static final Stopwatch _fallback = Stopwatch()..start();

  @override
  Future<Duration> elapsed() async {
    try {
      final millis = await _channel.invokeMethod<int>('elapsedMillis');
      if (millis != null) return Duration(milliseconds: millis);
    } on MissingPluginException {
      // Pas d'implémentation native : secours ci-dessous.
    } on PlatformException {
      // Idem.
    }
    return _fallback.elapsed;
  }
}

/// Horloge monotone de l'app (surchargée dans les tests).
@Riverpod(keepAlive: true)
MonotonicClock monotonicClock(Ref ref) => SystemMonotonicClock();
