import '../entities/device.dart';

/// Appareils enregistrés de la boutique (en ligne uniquement). Implémenté
/// dans la couche `data`.
abstract interface class DeviceRepository {
  /// Appareils de la boutique, actifs d'abord.
  Future<List<Device>> listDevices();

  /// Authentification renforcée : le mot de passe du compte, revérifié par
  /// le serveur, donne un jeton valable 5 minutes.
  ///
  /// Lève une `ApiException` 403 si le mot de passe est faux, 429 après 5
  /// échecs en 15 minutes.
  Future<StepUpToken> stepUp(String password);

  /// Révoque l'appareil [deviceId] : il est bloqué dès sa requête suivante.
  /// Idempotent.
  ///
  /// Lève `StepUpRequiredException` si [stepUpToken] n'est plus valable.
  Future<Device> revoke(String deviceId, {required String stepUpToken});

  /// Retire cet appareil de la boutique (déconnexion définitive). À appeler
  /// file de synchronisation vide.
  ///
  /// Lève une `ConflictException` (`CASH_SESSION_OPEN`) si une caisse est
  /// ouverte sur cet appareil.
  Future<void> unenrollThisDevice();
}
