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

    final token = await tokenStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }
}
