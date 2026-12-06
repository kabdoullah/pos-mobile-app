import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config.dart';
import 'pin_hasher.dart';

/// Clés de stockage des données du PIN.
abstract class _PinStorageKeys {
  /// Hash du PIN (format `pbkdf2_sha256$<iterations>$<hex>`).
  static const String pinHash = 'pin_hash';

  /// Sel utilisé pour le hachage du PIN (hex).
  static const String pinSalt = 'pin_salt';

  /// Nombre de tentatives de PIN échouées.
  static const String pinAttempts = 'pin_attempts';

  /// Horodatage de fin du blocage du PIN (ISO 8601).
  static const String pinLockoutUntil = 'pin_lockout_until';
}

/// Enregistre et vérifie un PIN haché localement, avec protection par blocage.
class PinStorage {
  /// Crée une instance PinStorage.
  PinStorage({
    FlutterSecureStorage? secureStorage,
    Duration lockoutDuration = const Duration(minutes: 5),
  }) : _storage = secureStorage ?? const FlutterSecureStorage(),
       _lockoutDuration = lockoutDuration;

  /// Backend de stockage sécurisé sous-jacent.
  final FlutterSecureStorage _storage;

  /// Durée du blocage du PIN après le nombre maximal de tentatives.
  final Duration _lockoutDuration;

  /// Nombre maximal de tentatives de PIN avant blocage.
  static int get maxAttempts => AppConfig.maxPinAttempts;

  /// Enregistre le PIN sous forme de hash PBKDF2-HMAC-SHA256 salé.
  Future<void> savePinHash(String pin) async {
    final salt = PinHasher.newSalt();
    final hash = PinHasher.hash(pin, salt);

    await Future.wait([
      _storage.write(key: _PinStorageKeys.pinHash, value: hash),
      _storage.write(key: _PinStorageKeys.pinSalt, value: salt),
      _storage.write(key: _PinStorageKeys.pinAttempts, value: '0'),
      _storage.delete(key: _PinStorageKeys.pinLockoutUntil),
    ]);
  }

  /// Vérifie un PIN par rapport au hash enregistré.
  /// Retourne true s'il est correct (le compteur d'échecs repart alors de
  /// zéro). En cas d'échec, incrémente les tentatives et déclenche le blocage
  /// dès que [maxAttempts] échecs consécutifs sont atteints (le 5e échec bloque
  /// avec la valeur par défaut).
  /// Lève [PinLockedException] si le PIN est actuellement bloqué.
  Future<bool> verifyPin(String pin) async {
    // Vérifier d'abord le blocage.
    final until = await lockedUntil();
    if (until != null) {
      throw PinLockedException(lockedUntil: until);
    }

    final storedHash = await _storage.read(key: _PinStorageKeys.pinHash);
    final storedSalt = await _storage.read(key: _PinStorageKeys.pinSalt);

    if (storedHash == null || storedSalt == null) {
      return false;
    }

    // Hash à l'ancien format — rejeté sans compter de tentative ; l'utilisateur
    // doit recréer son PIN (géré par hasPinConfigured au moment du routage).
    if (!PinHasher.isCurrentFormat(storedHash)) {
      return false;
    }

    final isCorrect = PinHasher.matches(
      pin,
      salt: storedSalt,
      stored: storedHash,
    );

    if (isCorrect) {
      // Les échecs ne se cumulent pas d'une session à l'autre.
      if (await getPinAttempts() > 0) await resetAttempts();
    } else {
      // Incrémente les tentatives.
      final attempts = await getPinAttempts();
      final newAttempts = attempts + 1;

      if (newAttempts >= maxAttempts) {
        // Blocage.
        final lockoutUntil = DateTime.now()
            .add(_lockoutDuration)
            .toIso8601String();
        await _storage.write(
          key: _PinStorageKeys.pinLockoutUntil,
          value: lockoutUntil,
        );
      }

      await _storage.write(
        key: _PinStorageKeys.pinAttempts,
        value: newAttempts.toString(),
      );
    }

    return isCorrect;
  }

  /// Vérifie si un PIN a été configuré.
  ///
  /// Un hash à l'ancien format (non sécurisé) est considéré comme absent et
  /// effacé, ce qui oblige l'utilisateur à recréer son PIN.
  Future<bool> hasPinConfigured() async {
    final hash = await _storage.read(key: _PinStorageKeys.pinHash);
    if (hash == null) return false;
    if (!PinHasher.isCurrentFormat(hash)) {
      // Ancien hash SHA-256 — incompatible, on le supprime.
      await clearPin();
      return false;
    }
    return true;
  }

  /// Récupère le nombre actuel de tentatives de PIN échouées.
  Future<int> getPinAttempts() async {
    final attempts = await _storage.read(key: _PinStorageKeys.pinAttempts);
    if (attempts == null || attempts.isEmpty) return 0;
    return int.tryParse(attempts) ?? 0;
  }

  /// Remet à zéro le compteur de tentatives de PIN et lève le blocage.
  Future<void> resetAttempts() async {
    await Future.wait([
      _storage.write(key: _PinStorageKeys.pinAttempts, value: '0'),
      _storage.delete(key: _PinStorageKeys.pinLockoutUntil),
    ]);
  }

  /// Efface toutes les données liées au PIN.
  Future<void> clearPin() async {
    await Future.wait([
      _storage.delete(key: _PinStorageKeys.pinHash),
      _storage.delete(key: _PinStorageKeys.pinSalt),
      _storage.delete(key: _PinStorageKeys.pinAttempts),
      _storage.delete(key: _PinStorageKeys.pinLockoutUntil),
    ]);
  }

  /// Fin du blocage en cours, ou null si le PIN n'est pas bloqué.
  ///
  /// Un blocage expiré ou un horodatage mal formé est effacé au passage, avec
  /// le compteur d'échecs : l'utilisateur retrouve toutes ses tentatives.
  Future<DateTime?> lockedUntil() async {
    final lockoutStr = await _storage.read(
      key: _PinStorageKeys.pinLockoutUntil,
    );
    if (lockoutStr == null) return null;

    final until = DateTime.tryParse(lockoutStr);
    if (until == null || DateTime.now().isAfter(until)) {
      await resetAttempts();
      return null;
    }
    return until;
  }
}

/// Levée quand la vérification du PIN est bloquée après trop de tentatives
/// échouées.
class PinLockedException implements Exception {
  /// Crée une PinLockedException.
  PinLockedException({required this.lockedUntil});

  /// Fin du blocage.
  final DateTime lockedUntil;

  @override
  String toString() => 'PIN verrouillé jusqu\'à $lockedUntil.';
}
