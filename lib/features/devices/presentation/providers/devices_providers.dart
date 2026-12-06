import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/device.dart';
import '../../providers/devices_di_providers.dart';

part 'devices_providers.g.dart';

/// Appareils de la boutique, lus sur le serveur (écran « Appareils »).
@riverpod
Future<List<Device>> devices(Ref ref) =>
    ref.read(deviceRepositoryProvider).listDevices();

/// Jeton d'authentification renforcée, en mémoire seulement (jamais
/// stocké) : il permet d'enchaîner plusieurs révocations pendant ses 5
/// minutes. Oublié au changement de compte.
@Riverpod(keepAlive: true)
class StepUpSession extends _$StepUpSession {
  /// Marge avant l'expiration : un jeton presque expiré serait refusé en
  /// route.
  static const _margin = Duration(seconds: 15);

  @override
  StepUpToken? build() => null;

  /// Le jeton encore valable, ou null s'il faut redemander le mot de passe.
  String? get validToken {
    final token = state;
    if (token == null) return null;
    return clock.now().isBefore(token.expiresAt.subtract(_margin))
        ? token.value
        : null;
  }

  /// Revérifie le mot de passe et garde le jeton obtenu. Lève l'erreur du
  /// serveur (mot de passe faux, trop d'essais, réseau).
  Future<void> confirm(String password) async {
    state = await ref.read(deviceRepositoryProvider).stepUp(password);
  }

  /// Oublie le jeton (refusé par le serveur).
  void forget() => state = null;
}

/// Écritures de l'écran « Appareils ». `keepAlive` : la feuille ou le
/// dialogue qui déclenche l'appel peut disparaître pendant la requête.
@Riverpod(keepAlive: true)
class DeviceActions extends _$DeviceActions {
  @override
  void build() {}

  /// Révoque [deviceId] avec le jeton d'authentification renforcée en
  /// mémoire, puis recharge la liste.
  ///
  /// Lève [StepUpRequiredException] sans jeton valable (le jeton refusé est
  /// oublié) : l'écran redemande le mot de passe.
  Future<void> revoke(String deviceId) async {
    final stepUp = ref.read(stepUpSessionProvider.notifier);
    final token = stepUp.validToken;
    if (token == null) {
      throw StepUpRequiredException(detail: 'Step-up authentication required.');
    }
    try {
      await ref
          .read(deviceRepositoryProvider)
          .revoke(deviceId, stepUpToken: token);
    } on StepUpRequiredException {
      stepUp.forget();
      rethrow;
    }
    ref.invalidate(devicesProvider);
  }
}
