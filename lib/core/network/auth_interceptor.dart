import 'package:dio/dio.dart';

import 'token_storage.dart';

/// Routes appelées sans jeton : aucun en-tête `Authorization` n'y est ajouté
/// et un 401 n'y déclenche pas de renouvellement.
const publicApiPaths = {
  '/api/v1/auth/register',
  '/api/v1/auth/login',
  '/api/v1/auth/forgot-password',
  '/api/v1/auth/reset-password',
  // Transition d'une session historique : l'ancien refresh est dans le corps.
  '/api/v1/devices/enroll',
  '/health',
};

/// Clé de `RequestOptions.extra` (`@Extra(deviceTokenExtra)` côté Retrofit) :
/// la requête part avec le jeton de l'appareil, même pendant une session
/// d'opérateur. C'est le cas de la file de synchronisation (phase 6a du
/// backend) : chaque opération porte son propre auteur, l'expéditeur n'est
/// pas l'opérateur connecté.
const deviceTokenExtra = {'device_token': true};

/// Injecte le token Bearer dans les en-têtes des requêtes vers les endpoints
/// authentifiés.
class AuthInterceptor extends Interceptor {
  /// Crée un AuthInterceptor.
  AuthInterceptor({required this.tokenStorage});

  /// Gère la récupération sécurisée du token.
  final TokenStorage tokenStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (publicApiPaths.contains(options.path)) {
      handler.next(options);
      return;
    }

    final token = options.extra['device_token'] == true
        ? await tokenStorage.getDeviceAccessToken()
        : await tokenStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }
}
