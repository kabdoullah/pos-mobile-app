import 'dart:async';

import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

import 'api_exception.dart';
import 'token_storage.dart';

/// Gère les réponses 401 en rafraîchissant le token puis en rejouant la
/// requête.
/// Empêche les rafraîchissements concurrents grâce à un verrou basé sur un
/// Completer.
class RefreshInterceptor extends Interceptor {
  /// Crée un RefreshInterceptor.
  RefreshInterceptor({
    required this.tokenStorage,
    required this.refreshCall,
    required this.onAuthExpired,
    required this.dio,
  });

  /// Gère la persistance sécurisée des tokens.
  final TokenStorage tokenStorage;

  /// Fonction appelant POST /api/v1/auth/refresh avec le refresh token.
  /// Retourne la nouvelle paire (accessToken, refreshToken).
  final Future<({String accessToken, String refreshToken})> Function(
    String refreshToken,
  )
  refreshCall;

  /// Appelée quand le rafraîchissement échoue (token expiré). Déclenche la
  /// redirection de déconnexion.
  final void Function() onAuthExpired;

  /// Instance Dio pour rejouer la requête d'origine après rafraîchissement du
  /// token.
  final Dio dio;

  static final _logger = Logger();

  /// Garantit une seule tentative de rafraîchissement à la fois.
  bool _isRefreshing = false;

  /// Completer pour ceux qui attendent la tentative de rafraîchissement en
  /// cours.
  Completer<bool>? _refreshCompleter;

  /// Marque une requête rejouée après rafraîchissement (`RequestOptions.extra`).
  static const _replayedKey = 'refresh_replayed';

  static const _publicPaths = {
    '/api/v1/auth/register',
    '/api/v1/auth/login',
    '/api/v1/auth/forgot-password',
    '/api/v1/auth/reset-password',
    '/health',
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    // Endpoints publics, ou requête déjà rejouée après un rafraîchissement
    // (un second 401 ne relance pas de rafraîchissement : pas de boucle).
    if (_isPublicPath(err.requestOptions.path) ||
        err.requestOptions.extra[_replayedKey] == true) {
      handler.next(err);
      return;
    }

    // Si un rafraîchissement est déjà en cours, attendre son résultat.
    if (_isRefreshing) {
      final success = await _refreshCompleter!.future;
      if (success) {
        await _replay(err.requestOptions, handler);
      } else {
        handler.next(err);
      }
      return;
    }

    // Début du rafraîchissement.
    _isRefreshing = true;
    _refreshCompleter = Completer<bool>();

    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null) {
        throw UnauthorizedException(
          code: 'NO_REFRESH_TOKEN',
          detail: 'Session expirée. Veuillez vous reconnecter.',
        );
      }

      final result = await refreshCall(refreshToken);

      await tokenStorage.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );

      _refreshCompleter!.complete(true);
    } catch (e) {
      _logger.e('Token refresh failed: $e');
      _refreshCompleter!.complete(false);
      // Boutique suspendue : la session reste valable, l'écran de suspension
      // prend le relais (voir StoreSuspendedInterceptor).
      if (e is! StoreSuspendedException) onAuthExpired();

      handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: e,
          type: DioExceptionType.unknown,
        ),
      );
      return;
    } finally {
      _isRefreshing = false;
      _refreshCompleter = null;
    }
    // Rejoue la requête d'origine avec le nouveau token. La requête repasse
    // par onRequest(), qui ajoute le nouveau token aux en-têtes. Hors du try :
    // un échec du rejeu n'est pas un échec du rafraîchissement.
    await _replay(err.requestOptions, handler);
  }

  bool _isPublicPath(String path) => _publicPaths.contains(path);

  /// Rejoue [options] et rend toujours la main à [handler] : une erreur du
  /// rejeu (refus du serveur, réseau) est transmise, sinon la requête
  /// resterait suspendue sans fin.
  ///
  /// Un `FormData` (envoi de photo) ne peut être envoyé qu'une fois : Dio le
  /// refuse au second envoi, il est donc cloné.
  Future<void> _replay(
    RequestOptions options,
    ErrorInterceptorHandler handler,
  ) async {
    final data = options.data;
    final replay = options.copyWith(
      data: data is FormData ? data.clone() : data,
      extra: {...options.extra, _replayedKey: true},
    );
    try {
      handler.resolve(await dio.fetch<dynamic>(replay));
    } on DioException catch (e) {
      handler.next(e);
    } catch (e) {
      handler.next(
        DioException(
          requestOptions: options,
          error: e,
          type: DioExceptionType.unknown,
        ),
      );
    }
  }
}
