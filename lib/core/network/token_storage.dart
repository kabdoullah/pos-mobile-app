/// Abstraction de la persistance sécurisée de la session : jetons JWT et,
/// pour un appareil enregistré, son secret de renouvellement (ADR-0019 du
/// backend, phase 3).
abstract interface class TokenStorage {
  /// Récupère l'access token depuis le secure storage, ou null s'il est absent.
  Future<String?> getAccessToken();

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

  /// Efface tous les jetons et le secret de l'appareil (déconnexion,
  /// appareil révoqué).
  Future<void> clearTokens();

  /// Récupère l'id de la boutique active, ou null s'il n'est pas défini.
  Future<String?> getStoreId();
}
