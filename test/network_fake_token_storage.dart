import 'package:mobile/core/network/token_storage.dart';

/// [TokenStorage] en mémoire pour les tests réseau. [writes] garde l'ordre
/// des écritures (le secret d'appareil doit précéder le reste).
class FakeTokenStorage implements TokenStorage {
  /// Crée le stockage, avec une session éventuelle.
  FakeTokenStorage({
    this.accessToken,
    this.refreshToken,
    this.deviceRefresh,
    this.operatorToken,
  });

  /// Jeton de la session d'opérateur.
  String? operatorToken;

  /// Access token courant.
  String? accessToken;

  /// Ancien refresh token.
  String? refreshToken;

  /// Secret d'appareil.
  String? deviceRefresh;

  /// Identifiant serveur de l'appareil.
  String? deviceId;

  /// Écritures, dans l'ordre.
  final List<String> writes = [];

  @override
  Future<String?> getAccessToken() async => operatorToken ?? accessToken;

  @override
  Future<String?> getDeviceAccessToken() async => accessToken;

  @override
  Future<String?> getDeviceId() async => deviceId;

  @override
  Future<String?> getOperatorToken() async => operatorToken;

  @override
  Future<void> saveOperatorToken(String token) async {
    writes.add('operator');
    operatorToken = token;
  }

  @override
  Future<void> clearOperatorToken() async {
    writes.add('clear_operator');
    operatorToken = null;
  }

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getDeviceRefresh() async => deviceRefresh;

  @override
  Future<String?> getStoreId() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    writes.add('tokens');
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> saveDeviceSession({
    required String accessToken,
    required String deviceId,
    required String deviceRefresh,
  }) async {
    writes.add('device');
    this.deviceRefresh = deviceRefresh;
    this.deviceId = deviceId;
    this.accessToken = accessToken;
    refreshToken = null;
  }

  @override
  Future<void> clearTokens() async {
    writes.add('clear');
    accessToken = null;
    refreshToken = null;
    deviceRefresh = null;
    deviceId = null;
    operatorToken = null;
  }
}
