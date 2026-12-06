import 'api_exception.dart';
import 'token_storage.dart';

/// Session d'un appareil enregistré, telle que la renvoie le serveur.
typedef DeviceSession = ({
  String accessToken,
  String deviceId,
  String deviceRefresh,
});

/// Session historique (avant l'enregistrement de l'appareil).
typedef LegacySession = ({String accessToken, String refreshToken});

/// Réponse de `POST /auth/device/refresh` : la session de l'appareil et, si
/// un jeton d'opérateur a été présenté, son renouvellement ([operatorToken])
/// ou la raison de la fin de session ([operatorSessionEndReason] : `expired`,
/// `credential_changed`, `member_disabled`, `invalid`).
typedef DeviceRefresh = ({
  DeviceSession device,
  String? operatorToken,
  String? operatorSessionEndReason,
});

/// Seul propriétaire du renouvellement de la session : l'intercepteur (sur
/// 401), le dépôt d'auth (après la création de la boutique, à la levée d'une
/// suspension) et la transition des sessions historiques passent tous par
/// lui.
///
/// Une seule opération à la fois : un secret d'appareil est rotatif, deux
/// renouvellements concurrents présenteraient le même secret, et un ancien
/// refresh présenté après l'enregistrement de l'appareil serait refusé (la
/// session finirait déconnectée).
class SessionRefresher {
  /// Crée le service. Les appels HTTP sont injectés (voir `dio_client.dart`).
  SessionRefresher({
    required TokenStorage tokenStorage,
    required Future<DeviceRefresh> Function(
      String deviceRefresh,
      String? operatorToken,
    )
    refreshDevice,
    required Future<LegacySession> Function(String refreshToken) refreshLegacy,
    required Future<DeviceSession> Function(String refreshToken) enrollLegacy,
    void Function()? onOperatorSessionEnded,
  }) : _tokens = tokenStorage,
       _refreshDevice = refreshDevice,
       _refreshLegacy = refreshLegacy,
       _enrollLegacy = enrollLegacy,
       _onOperatorSessionEnded = onOperatorSessionEnded;

  final TokenStorage _tokens;
  final Future<DeviceRefresh> Function(String, String?) _refreshDevice;
  final void Function()? _onOperatorSessionEnded;
  final Future<LegacySession> Function(String) _refreshLegacy;
  final Future<DeviceSession> Function(String) _enrollLegacy;

  /// Opération en cours (renouvellement ou transition).
  Future<void>? _busy;

  /// Renouvelle l'access token. Les appels concurrents attendent le même
  /// renouvellement, ou la transition en cours (qui fournit aussi un jeton
  /// neuf).
  ///
  /// Pendant une session d'opérateur, son jeton (même expiré) est présenté
  /// et renouvelé avec la session de l'appareil. Si le serveur y met fin
  /// (12 h, PIN changé, membre désactivé), le jeton d'opérateur est oublié,
  /// la session de l'appareil enregistrée comme d'habitude, et
  /// `onOperatorSessionEnded` prévenu (PIN redemandé).
  ///
  /// Lève [DeviceRevokedException] si l'appareil est révoqué,
  /// [UnauthorizedException] si la session n'est plus valable,
  /// [ConnectionException] sans réponse du serveur (la session est gardée).
  Future<void> refresh() => _busy ??= _exclusive(_refresh);

  /// Transition d'une session historique : enregistre cette installation
  /// comme appareil (`POST /devices/enroll`) avec l'ancien refresh token.
  ///
  /// Sans effet si l'appareil est déjà enregistré ou sans session. Un compte
  /// non propriétaire (403) garde son ancien refresh. Lève
  /// [UnauthorizedException] si l'ancien refresh est refusé (reconnexion
  /// demandée), [ConnectionException] hors ligne (à retenter plus tard).
  Future<void> upgradeLegacySession() async {
    for (var busy = _busy; busy != null; busy = _busy) {
      try {
        await busy;
      } on Object catch (_) {
        // L'échec de l'opération précédente appartient à son appelant.
      }
    }
    return _busy = _exclusive(_upgrade);
  }

  /// Fin de la session d'opérateur annoncée par le serveur
  /// (`401 OPERATOR_SESSION_EXPIRED`) : jeton d'opérateur oublié,
  /// `onOperatorSessionEnded` prévenu. La session de l'appareil reste.
  Future<void> endOperatorSession() async {
    if (await _tokens.getOperatorToken() == null) return;
    await _tokens.clearOperatorToken();
    _onOperatorSessionEnded?.call();
  }

  Future<void> _exclusive(Future<void> Function() operation) =>
      operation().whenComplete(() => _busy = null);

  Future<void> _refresh() async {
    final secret = await _tokens.getDeviceRefresh();
    if (secret != null) {
      final operator = await _tokens.getOperatorToken();
      DeviceRefresh result;
      try {
        result = await _refreshDevice(secret, operator);
      } on ConnectionException {
        // Réponse perdue : le serveur accepte le même secret pendant 2
        // minutes et refait une rotation. Réessai immédiat, une fois.
        result = await _refreshDevice(secret, operator);
      }
      await _saveDevice(result.device);
      if (operator == null) return;
      final renewed = result.operatorToken;
      if (renewed != null) {
        await _tokens.saveOperatorToken(renewed);
      } else {
        await _tokens.clearOperatorToken();
        _onOperatorSessionEnded?.call();
      }
      return;
    }
    final refreshToken = await _tokens.getRefreshToken();
    if (refreshToken == null) {
      throw UnauthorizedException(
        code: 'NO_REFRESH_TOKEN',
        detail: 'Session expirée. Veuillez vous reconnecter.',
      );
    }
    final session = await _refreshLegacy(refreshToken);
    await _tokens.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
  }

  Future<void> _upgrade() async {
    if (await _tokens.getDeviceRefresh() != null) return;
    final refreshToken = await _tokens.getRefreshToken();
    if (refreshToken == null) return;
    final DeviceSession session;
    try {
      session = await _enrollLegacy(refreshToken);
    } on ApiException catch (e) {
      // DEVICE_ENROLLMENT_FORBIDDEN : compte non propriétaire.
      if (e.statusCode == 403) return;
      rethrow;
    }
    await _saveDevice(session);
  }

  Future<void> _saveDevice(DeviceSession session) => _tokens.saveDeviceSession(
    accessToken: session.accessToken,
    deviceId: session.deviceId,
    deviceRefresh: session.deviceRefresh,
  );
}
