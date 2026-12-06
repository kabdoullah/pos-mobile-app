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
    required Future<DeviceSession> Function(String deviceRefresh) refreshDevice,
    required Future<LegacySession> Function(String refreshToken) refreshLegacy,
    required Future<DeviceSession> Function(String refreshToken) enrollLegacy,
  }) : _tokens = tokenStorage,
       _refreshDevice = refreshDevice,
       _refreshLegacy = refreshLegacy,
       _enrollLegacy = enrollLegacy;

  final TokenStorage _tokens;
  final Future<DeviceSession> Function(String) _refreshDevice;
  final Future<LegacySession> Function(String) _refreshLegacy;
  final Future<DeviceSession> Function(String) _enrollLegacy;

  /// Opération en cours (renouvellement ou transition).
  Future<void>? _busy;

  /// Renouvelle l'access token. Les appels concurrents attendent le même
  /// renouvellement, ou la transition en cours (qui fournit aussi un jeton
  /// neuf).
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

  Future<void> _exclusive(Future<void> Function() operation) =>
      operation().whenComplete(() => _busy = null);

  Future<void> _refresh() async {
    final secret = await _tokens.getDeviceRefresh();
    if (secret != null) {
      final DeviceSession session;
      try {
        session = await _refreshDevice(secret);
      } on ConnectionException {
        // Réponse perdue : le serveur accepte le même secret pendant 2
        // minutes et refait une rotation. Réessai immédiat, une fois.
        await _saveDevice(await _refreshDevice(secret));
        return;
      }
      await _saveDevice(session);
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
