import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/token_storage.dart';

/// Clés de stockage des tokens JWT dans le secure storage.
abstract class _TokenStorageKeys {
  /// Access token (JWT de courte durée).
  static const String accessToken = 'access_token';

  /// Refresh token historique (JWT de longue durée), avant l'enregistrement
  /// de l'appareil.
  static const String refreshToken = 'refresh_token';

  /// Secret de renouvellement de l'appareil enregistré (rotatif).
  static const String deviceRefresh = 'device_refresh';

  /// Identifiant serveur de l'enregistrement de l'appareil.
  static const String deviceId = 'device_id';

  /// Jeton de la session d'opérateur (ADR-0020 du backend).
  static const String operatorToken = 'operator_token';

  /// Autorisation de créer le premier PIN (ADR-0022 du backend).
  static const String firstPinToken = 'first_pin_token';

  /// ID utilisateur extrait du payload JWT.
  static const String userId = 'user_id';

  /// ID de boutique extrait du payload JWT.
  static const String storeId = 'store_id';

  /// Numéro de téléphone enregistré à la connexion (identifiant principal).
  static const String phoneNumber = 'phone_number';

  /// ID du compte inscrit sur cet appareil dont la boutique reste à
  /// configurer. Volontairement conservé par [SecureTokenStorage.clearTokens] :
  /// lié à un compte, il ne vaut que pour lui s'il se reconnecte.
  static const String storeSetupPendingUserId = 'store_setup_pending_user_id';

  /// ID du compte qui vient d'être créé : accueil « boutique prête » et
  /// tutoriel à montrer après le PIN.
  static const String welcomePendingUserId = 'welcome_pending_user_id';
}

/// Implémentation concrète de TokenStorage avec flutter_secure_storage.
/// Extrait et enregistre aussi user_id et store_id depuis le payload JWT.
class SecureTokenStorage implements TokenStorage {
  /// Crée une instance SecureTokenStorage.
  SecureTokenStorage({
    FlutterSecureStorage? secureStorage,
    SharedPreferencesAsync? prefs,
    bool? isIOS,
  }) : _storage = secureStorage ?? const FlutterSecureStorage(iOptions: _ios),
       _prefs = prefs ?? SharedPreferencesAsync(),
       _isIOS = isIOS ?? Platform.isIOS;

  /// iOS : lisible en arrière-plan après le premier déverrouillage (le
  /// renouvellement doit pouvoir y tourner) et jamais copié dans une
  /// sauvegarde iCloud. Les éléments écrits avant avec l'accessibilité par
  /// défaut restent lisibles (le plugin les cherche à tous les niveaux).
  /// Android chiffre déjà en AES-GCM (clé du Keystore) par défaut.
  static const _ios = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  );

  /// Marqueur d'installation, dans les préférences (effacées à la
  /// désinstallation, contrairement au Keychain iOS).
  static const _installMarkerKey = 'installation_seen';

  /// Backend de stockage sécurisé sous-jacent.
  final FlutterSecureStorage _storage;

  final SharedPreferencesAsync _prefs;

  final bool _isIOS;

  /// Le Keychain iOS survit à la désinstallation : sur une installation
  /// neuve, efface les jetons et le secret d'appareil laissés par la
  /// précédente, pour ne jamais les réutiliser. À appeler au lancement,
  /// avant toute lecture de session.
  ///
  /// Une mise à jour depuis une version sans marqueur garde sa session : ses
  /// préférences ne sont pas vides (abonnement, profil, version minimale),
  /// alors que celles d'une installation neuve le sont.
  Future<void> forgetPreviousInstallSecrets() async {
    if (await _prefs.getBool(_installMarkerKey) ?? false) return;
    final isFreshInstall = (await _prefs.getKeys()).isEmpty;
    if (_isIOS && isFreshInstall) await clearTokens();
    await _prefs.setBool(_installMarkerKey, true);
  }

  @override
  Future<String?> getAccessToken() async =>
      await getOperatorToken() ??
      await _storage.read(key: _TokenStorageKeys.accessToken);

  @override
  Future<String?> getDeviceAccessToken() =>
      _storage.read(key: _TokenStorageKeys.accessToken);

  @override
  Future<String?> getDeviceId() =>
      _storage.read(key: _TokenStorageKeys.deviceId);

  @override
  Future<String?> getOperatorToken() =>
      _storage.read(key: _TokenStorageKeys.operatorToken);

  @override
  Future<void> saveOperatorToken(String token) =>
      _storage.write(key: _TokenStorageKeys.operatorToken, value: token);

  @override
  Future<void> clearOperatorToken() =>
      _storage.delete(key: _TokenStorageKeys.operatorToken);

  @override
  Future<String?> getRefreshToken() =>
      _storage.read(key: _TokenStorageKeys.refreshToken);

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    // Extrait user_id et store_id du payload de l'access token.
    final (userId: userId, storeId: storeId) = _extractClaimsFromJwt(
      accessToken,
    );

    await Future.wait([
      _storage.write(key: _TokenStorageKeys.accessToken, value: accessToken),
      _storage.write(key: _TokenStorageKeys.refreshToken, value: refreshToken),
      if (userId != null)
        _storage.write(key: _TokenStorageKeys.userId, value: userId),
      if (storeId != null)
        _storage.write(key: _TokenStorageKeys.storeId, value: storeId),
    ]);
  }

  @override
  Future<String?> getDeviceRefresh() =>
      _storage.read(key: _TokenStorageKeys.deviceRefresh);

  @override
  Future<void> saveDeviceSession({
    required String accessToken,
    required String deviceId,
    required String deviceRefresh,
  }) async {
    // Le secret d'abord : l'ancien expire dans 2 minutes, le perdre ferait
    // révoquer l'appareil au renouvellement suivant.
    await _storage.write(
      key: _TokenStorageKeys.deviceRefresh,
      value: deviceRefresh,
    );
    final (userId: userId, storeId: storeId) = _extractClaimsFromJwt(
      accessToken,
    );
    await Future.wait([
      _storage.write(key: _TokenStorageKeys.deviceId, value: deviceId),
      _storage.write(key: _TokenStorageKeys.accessToken, value: accessToken),
      // Refusé par le serveur dès qu'un appareil du compte est enregistré.
      _storage.delete(key: _TokenStorageKeys.refreshToken),
      if (userId != null)
        _storage.write(key: _TokenStorageKeys.userId, value: userId),
      if (storeId != null)
        _storage.write(key: _TokenStorageKeys.storeId, value: storeId),
    ]);
  }

  @override
  Future<void> clearTokens() => Future.wait([
    _storage.delete(key: _TokenStorageKeys.accessToken),
    _storage.delete(key: _TokenStorageKeys.refreshToken),
    _storage.delete(key: _TokenStorageKeys.deviceRefresh),
    _storage.delete(key: _TokenStorageKeys.deviceId),
    _storage.delete(key: _TokenStorageKeys.operatorToken),
    _storage.delete(key: _TokenStorageKeys.firstPinToken),
    _storage.delete(key: _TokenStorageKeys.userId),
    _storage.delete(key: _TokenStorageKeys.storeId),
    _storage.delete(key: _TokenStorageKeys.phoneNumber),
    // Nettoyage de l'ancienne clé pour les utilisateurs qui avaient un email
    // enregistré avant la migration vers le téléphone.
    _storage.delete(key: 'email'),
  ]);

  /// Récupère l'ID utilisateur enregistré.
  Future<String?> getUserId() => _storage.read(key: _TokenStorageKeys.userId);

  /// Récupère l'ID de boutique enregistré.
  @override
  Future<String?> getStoreId() => _storage.read(key: _TokenStorageKeys.storeId);

  /// Autorisation de créer le premier PIN sans retaper le mot de passe,
  /// donnée à la connexion (24 h, vérifiées par le serveur), ou null.
  Future<String?> getFirstPinToken() =>
      _storage.read(key: _TokenStorageKeys.firstPinToken);

  /// Enregistre l'autorisation de créer le premier PIN.
  Future<void> saveFirstPinToken(String token) =>
      _storage.write(key: _TokenStorageKeys.firstPinToken, value: token);

  /// Efface l'autorisation (PIN créé, ou refusée par le serveur).
  Future<void> clearFirstPinToken() =>
      _storage.delete(key: _TokenStorageKeys.firstPinToken);

  /// Enregistre le numéro de téléphone de l'utilisateur (appelé après une
  /// connexion/inscription réussie).
  Future<void> savePhone(String phoneNumber) =>
      _storage.write(key: _TokenStorageKeys.phoneNumber, value: phoneNumber);

  /// Récupère le numéro de téléphone enregistré de l'utilisateur.
  Future<String?> getPhone() =>
      _storage.read(key: _TokenStorageKeys.phoneNumber);

  /// Marque la configuration de la boutique comme en attente pour [userId].
  Future<void> saveStoreSetupPending(String userId) => _storage.write(
    key: _TokenStorageKeys.storeSetupPendingUserId,
    value: userId,
  );

  /// ID du compte dont la configuration de la boutique est en attente.
  Future<String?> getStoreSetupPendingUserId() =>
      _storage.read(key: _TokenStorageKeys.storeSetupPendingUserId);

  /// Efface l'indicateur de configuration de la boutique en attente.
  Future<void> clearStoreSetupPending() =>
      _storage.delete(key: _TokenStorageKeys.storeSetupPendingUserId);

  /// Marque l'accueil « boutique prête » comme à montrer pour [userId].
  Future<void> saveWelcomePending(String userId) => _storage.write(
    key: _TokenStorageKeys.welcomePendingUserId,
    value: userId,
  );

  /// ID du compte dont l'accueil « boutique prête » reste à montrer.
  Future<String?> getWelcomePendingUserId() =>
      _storage.read(key: _TokenStorageKeys.welcomePendingUserId);

  /// Efface l'indicateur d'accueil à montrer.
  Future<void> clearWelcomePending() =>
      _storage.delete(key: _TokenStorageKeys.welcomePendingUserId);

  /// Extrait user_id (sub) et store_id d'un access token JWT.
  /// Ne vérifie PAS la signature (responsabilité du serveur).
  ({String? userId, String? storeId}) _extractClaimsFromJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return (userId: null, storeId: null);

      // Décode le payload (partie centrale).
      final payload = parts[1];
      // Ajoute le padding si nécessaire (le base64url peut omettre les =
      // finaux).
      final padded = payload.padRight((payload.length + 3) ~/ 4 * 4, '=');

      final decoded = utf8.decode(base64Url.decode(padded));
      final json = jsonDecode(decoded) as Map<String, dynamic>;

      return (
        userId: json['sub'] as String?,
        storeId: json['store_id'] as String?,
      );
    } catch (_) {
      return (userId: null, storeId: null);
    }
  }
}
