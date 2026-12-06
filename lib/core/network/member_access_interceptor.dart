import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'refresh_interceptor.dart';

/// Réagit aux refus liés au membre (phases 5 et 7b du backend), d'où qu'ils
/// viennent :
///
/// - `403 PERMISSION_DENIED` : le rôle a pu changer, le profil est relu
///   ([SessionEndReason.permissionsChanged]) ; ni déconnexion ni
///   renouvellement du jeton ;
/// - `403 OPERATOR_SESSION_REQUIRED` : PIN redemandé
///   ([SessionEndReason.operatorEnded]), sauf pour la synchronisation, qui
///   garde ses éléments et réessaie à la prochaine session (pas d'écran PIN
///   au milieu d'une vente).
///
/// L'erreur continue son chemin : l'appelant affiche son message.
class MemberAccessInterceptor extends Interceptor {
  /// Crée l'intercepteur.
  MemberAccessInterceptor({required this.onSessionEnded});

  /// Signale la réaction à la couche auth.
  final void Function(SessionEndReason reason) onSessionEnded;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 403) {
      switch (parseException(err)) {
        case PermissionDeniedException():
          onSessionEnded(SessionEndReason.permissionsChanged);
        case OperatorSessionRequiredException()
            when !err.requestOptions.path.contains('/sync/'):
          onSessionEnded(SessionEndReason.operatorEnded);
        default:
          break;
      }
    }
    handler.next(err);
  }
}
