import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'session_refresher.dart';

/// Raison de la fin d'une session, signalée à la couche auth.
enum SessionEndReason {
  /// Session refusée par le serveur (secret inconnu, ancien refresh expiré,
  /// mot de passe réinitialisé) : reconnexion, PIN conservé.
  expired,

  /// Appareil retiré de la boutique (`401 DEVICE_REVOKED`) : jetons et
  /// secret effacés, base locale et file de synchronisation conservées.
  deviceRevoked,

  /// Fin de la session d'opérateur (12 h, PIN changé, membre désactivé) :
  /// jeton d'opérateur oublié, session de l'appareil gardée, PIN redemandé.
  operatorEnded,

  /// `403 PERMISSION_DENIED` : la session continue, mais le rôle du membre a
  /// pu changer ; son profil (et ses permissions) est relu.
  permissionsChanged,
}

/// Gère les réponses 401 : renouvelle la session (via [SessionRefresher],
/// un seul renouvellement à la fois) puis rejoue la requête.
///
/// `401 DEVICE_REVOKED` et `401 OPERATOR_SESSION_EXPIRED` ne déclenchent
/// aucun renouvellement. Sans réponse du
/// serveur pendant le renouvellement, la session est gardée : l'erreur est
/// transmise sans déconnecter.
class RefreshInterceptor extends Interceptor {
  /// Crée un RefreshInterceptor.
  RefreshInterceptor({
    required this.refresher,
    required this.onSessionEnded,
    required this.dio,
  });

  /// Renouvelle la session (secret d'appareil ou ancien refresh token).
  final SessionRefresher refresher;

  /// Appelée quand la session ne peut plus être renouvelée. Déclenche le
  /// retour à l'écran de connexion.
  final void Function(SessionEndReason reason) onSessionEnded;

  /// Instance Dio pour rejouer la requête d'origine après rafraîchissement du
  /// token.
  final Dio dio;

  static final _logger = Logger();

  /// Marque une requête rejouée après rafraîchissement (`RequestOptions.extra`).
  static const _replayedKey = 'refresh_replayed';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    switch (parseException(err)) {
      case DeviceRevokedException():
        onSessionEnded(SessionEndReason.deviceRevoked);
        handler.next(err);
        return;
      // Aucun renouvellement : la session d'opérateur est terminée.
      case OperatorSessionExpiredException():
        await refresher.endOperatorSession();
        handler.next(err);
        return;
      default:
        break;
    }

    // Endpoints publics, ou requête déjà rejouée après un rafraîchissement
    // (un second 401 ne relance pas de rafraîchissement : pas de boucle).
    if (publicApiPaths.contains(err.requestOptions.path) ||
        err.requestOptions.extra[_replayedKey] == true) {
      handler.next(err);
      return;
    }

    try {
      await refresher.refresh();
    } catch (e) {
      _logger.e('Session refresh failed: ${e.runtimeType}');
      switch (e) {
        case DeviceRevokedException():
          onSessionEnded(SessionEndReason.deviceRevoked);
        // Boutique suspendue : la session reste valable, l'écran de suspension
        // prend le relais (voir StoreSuspendedInterceptor).
        case StoreSuspendedException():
          break;
        // Le serveur a refusé la session.
        case ApiException():
          onSessionEnded(SessionEndReason.expired);
        // Pas de réponse : le secret reste valable, rien n'est effacé.
        default:
          break;
      }
      handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: e,
          type: DioExceptionType.unknown,
        ),
      );
      return;
    }
    // Rejoue la requête d'origine avec le nouveau token. La requête repasse
    // par onRequest(), qui ajoute le nouveau token aux en-têtes. Hors du try :
    // un échec du rejeu n'est pas un échec du rafraîchissement.
    await _replay(err.requestOptions, handler);
  }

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
