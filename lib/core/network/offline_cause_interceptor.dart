import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Précise la cause d'une connexion impossible quand l'appareil n'a aucun
/// réseau : Dio renvoie alors la même erreur que pour un DNS en panne (nom du
/// serveur introuvable), et l'utilisateur doit savoir laquelle il a.
///
/// L'erreur continue son chemin : l'appelant la gère comme avant.
class OfflineCauseInterceptor extends Interceptor {
  /// Crée l'intercepteur.
  OfflineCauseInterceptor({required this.isOnline});

  /// Vrai si un réseau est actif (ou si son état est encore inconnu).
  final bool Function() isOnline;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final noConnection = err.type == DioExceptionType.connectionError;
    handler.next(
      noConnection && !isOnline()
          ? err.copyWith(error: ConnectionException())
          : err,
    );
  }
}
