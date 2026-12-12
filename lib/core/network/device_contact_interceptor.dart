import 'package:dio/dio.dart';

/// État de contact de l'appareil : dernière séquence allouée et version des
/// membres appliquée.
typedef DeviceContact = ({int seqHead, int? rosterVersion});

/// En-têtes de contact (phases 6a et 6b du backend) : le serveur classe les
/// opérations hors ligne d'après ce que l'appareil savait, jamais d'après
/// l'horloge du téléphone. Envoyés à **chaque** contact concerné, refresh
/// compris (même s'il répond 401 `DEVICE_REVOKED`).
///
/// En réponse, `X-Min-Next-Seq` relève le compteur local (effacement local
/// accidentel), et toute réponse du serveur, quelle que soit la route ou le
/// statut, compte comme un contact (durée hors ligne remise à zéro, TD-9).
class DeviceContactInterceptor extends Interceptor {
  /// Crée l'intercepteur. [contact] renvoie null si l'appareil n'est pas
  /// enregistré (aucun en-tête).
  DeviceContactInterceptor({
    required this.contact,
    required this.onMinNextSeq,
    this.onContact,
  });

  /// Lit l'état de contact de l'appareil courant.
  final Future<DeviceContact?> Function() contact;

  /// Applique `X-Min-Next-Seq`.
  final Future<void> Function(int minNextSeq) onMinNextSeq;

  /// Le serveur a répondu (TD-9).
  final Future<void> Function()? onContact;

  /// Routes concernées.
  static bool concerns(RequestOptions options) {
    final path = options.path;
    return path.startsWith('/api/v1/sync/') ||
        path.startsWith('/api/v1/cash-sessions') ||
        path == '/api/v1/auth/device/refresh' ||
        (path == '/api/v1/sales' && options.method == 'POST');
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (concerns(options)) {
      final state = await contact();
      if (state != null) {
        options.headers['X-Device-Seq-Head'] = '${state.seqHead}';
        if (state.rosterVersion case final version?) {
          options.headers['X-Roster-Version'] = '$version';
        }
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    await _applyMinNextSeq(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response case final response?) await _applyMinNextSeq(response);
    handler.next(err);
  }

  Future<void> _applyMinNextSeq(Response<dynamic> response) async {
    // Le contact ne doit jamais faire échouer la requête.
    try {
      await onContact?.call();
    } on Object {
      // Base indisponible : le prochain contact rattrapera.
    }
    final value = int.tryParse(response.headers.value('x-min-next-seq') ?? '');
    if (value != null) await onMinNextSeq(value);
  }
}
