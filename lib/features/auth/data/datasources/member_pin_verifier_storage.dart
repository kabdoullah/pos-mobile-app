import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/storage/pin_hasher.dart';
import '../../domain/usecases/pin_lockout_schedule.dart';

/// Résultat de [MemberPinVerifierStorage.check].
enum VerifierCheck {
  /// PIN reconnu.
  match,

  /// PIN faux.
  mismatch,

  /// Aucun vérificateur à jour pour ce membre : vérification en ligne
  /// requise (« Connexion internet requise pour ce profil »).
  unavailable,
}

/// Vérificateurs locaux des PIN des membres (ADR-0020 du backend), leur
/// barème hors ligne et le membre de l'appareil en cache.
///
/// Un vérificateur n'est créé qu'après une vérification en ligne réussie
/// (jamais avant) : `pin:<member_id>` → hash PBKDF2-HMAC-SHA256 salé et la
/// `credential_version` du PIN. Une version différente de celle connue le
/// rend inutilisable : le PIN a changé ailleurs. Le PIN n'est jamais stocké
/// en clair.
class MemberPinVerifierStorage {
  /// Crée le stockage.
  MemberPinVerifierStorage({FlutterSecureStorage? secureStorage})
    : _storage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _verifierPrefix = 'pin:';
  static const _lockoutPrefix = 'pin_lockout:';
  static const _deviceMemberKey = 'device_member';
  static const _profilePrefix = 'member_profile:';

  /// Crée ou remplace le vérificateur de [memberId] avec le PIN qui vient
  /// d'être accepté par le serveur.
  Future<void> save(
    String memberId,
    String pin, {
    required int credentialVersion,
  }) async {
    final salt = PinHasher.newSalt();
    await _storage.write(
      key: '$_verifierPrefix$memberId',
      value: jsonEncode({
        'hash': PinHasher.hash(pin, salt),
        'salt': salt,
        'cv': credentialVersion,
      }),
    );
  }

  /// True si [memberId] a un vérificateur valable pour [credentialVersion]
  /// (ouverture de session possible hors ligne).
  Future<bool> has(String memberId, {required int credentialVersion}) async {
    final raw = await _storage.read(key: '$_verifierPrefix$memberId');
    if (raw == null) return false;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return json['cv'] == credentialVersion;
    } on FormatException {
      return false;
    }
  }

  /// Compare [pin] au vérificateur de [memberId], valable seulement pour la
  /// [credentialVersion] connue.
  Future<VerifierCheck> check(
    String memberId,
    String pin, {
    required int credentialVersion,
  }) async {
    final raw = await _storage.read(key: '$_verifierPrefix$memberId');
    if (raw == null) return VerifierCheck.unavailable;
    final Map<String, Object?> json;
    try {
      json = jsonDecode(raw) as Map<String, Object?>;
    } on FormatException {
      return VerifierCheck.unavailable;
    }
    final hash = json['hash'];
    final salt = json['salt'];
    if (json['cv'] != credentialVersion || hash is! String || salt is! String) {
      return VerifierCheck.unavailable;
    }
    return PinHasher.matches(pin, salt: salt, stored: hash)
        ? VerifierCheck.match
        : VerifierCheck.mismatch;
  }

  /// Oublie le vérificateur de [memberId] (PIN changé, membre désactivé).
  Future<void> forget(String memberId) =>
      _storage.delete(key: '$_verifierPrefix$memberId');

  /// Barème hors ligne de [memberId].
  Future<PinLockoutState> readLockout(String memberId) async {
    final raw = await _storage.read(key: '$_lockoutPrefix$memberId');
    if (raw == null) return const PinLockoutState.initial();
    try {
      return PinLockoutState.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on FormatException {
      return const PinLockoutState.initial();
    }
  }

  /// Enregistre le barème hors ligne de [memberId].
  Future<void> writeLockout(String memberId, PinLockoutState state) =>
      state.failures == 0
      ? _storage.delete(key: '$_lockoutPrefix$memberId')
      : _storage.write(
          key: '$_lockoutPrefix$memberId',
          value: jsonEncode(state.toJson()),
        );

  /// Membre de l'appareil (`GET /members/me`) en JSON, ou null.
  Future<String?> readDeviceMember() => _storage.read(key: _deviceMemberKey);

  /// Met en cache le membre de l'appareil (JSON).
  Future<void> writeDeviceMember(String json) =>
      _storage.write(key: _deviceMemberKey, value: json);

  /// Profil (JSON de `MemberDto`, permissions comprises) de [memberId],
  /// gardé à chaque session ouverte en ligne : ses permissions restent
  /// connues hors ligne (le delta `roster` ne les porte pas).
  Future<String?> readProfile(String memberId) =>
      _storage.read(key: '$_profilePrefix$memberId');

  /// Garde le profil de [memberId].
  Future<void> writeProfile(String memberId, String json) =>
      _storage.write(key: '$_profilePrefix$memberId', value: json);

  /// Changement de compte : efface vérificateurs, barèmes, profils et
  /// membre en cache.
  Future<void> clearAll() async {
    final keys = (await _storage.readAll()).keys.where(
      (k) =>
          k.startsWith(_verifierPrefix) ||
          k.startsWith(_lockoutPrefix) ||
          k.startsWith(_profilePrefix) ||
          k == _deviceMemberKey,
    );
    await Future.wait([for (final key in keys) _storage.delete(key: key)]);
  }
}
