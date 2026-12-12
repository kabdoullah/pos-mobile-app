/// Abstraction de la persistance sécurisée de la session : jetons JWT et,
/// pour un appareil enregistré, son secret de renouvellement (ADR-0019 du
/// backend, phase 3) et le jeton de la session d'opérateur (ADR-0020,
/// phase 4).
abstract interface class TokenStorage {
  /// Jeton à présenter au serveur : celui de l'opérateur pendant sa session,
  /// sinon celui de l'appareil. Null sans session.
  Future<String?> getAccessToken();

  /// Jeton de l'appareil seul (sans session d'opérateur) : celui qui envoie
  /// la file de synchronisation (phase 6a du backend). Null sans session.
  Future<String?> getDeviceAccessToken();

  /// `store_devices.id` de l'enregistrement courant, ou null si cette
  /// installation n'est pas enregistrée.
  Future<String?> getDeviceId();

  /// Jeton de la session d'opérateur en cours (même expiré), ou null.
  Future<String?> getOperatorToken();

  /// Enregistre le jeton d'opérateur (PIN vérifié par le serveur, ou
  /// renouvelé avec le jeton d'appareil).
  Future<void> saveOperatorToken(String token);

  /// Oublie le jeton d'opérateur (fin de session : 12 h, PIN changé,
  /// membre désactivé). Le jeton d'appareil reste.
  Future<void> clearOperatorToken();

  /// Récupère l'ancien refresh token (session non enregistrée comme appareil),
  /// ou null s'il est absent.
  Future<String?> getRefreshToken();

  /// Enregistre une session historique : access token et refresh token.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });

  /// Secret de renouvellement de l'appareil enregistré, ou null si cette
  /// installation n'est pas (ou plus) enregistrée.
  Future<String?> getDeviceRefresh();

  /// Enregistre la session d'un appareil enregistré. Le nouveau secret est
  /// écrit **avant** tout le reste : l'ancien n'est plus valable que 2
  /// minutes côté serveur. L'ancien refresh token est supprimé.
  Future<void> saveDeviceSession({
    required String accessToken,
    required String deviceId,
    required String deviceRefresh,
  });

  /// Efface tous les jetons, celui de l'opérateur compris, et le secret de
  /// l'appareil (déconnexion, appareil révoqué).
  Future<void> clearTokens();

  /// Récupère l'id de la boutique active, ou null s'il n'est pas défini.
  Future<String?> getStoreId();
}
