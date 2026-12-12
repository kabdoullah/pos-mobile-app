import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'auth_providers.dart';

part 'operator_since_provider.g.dart';

/// Heure du dernier déverrouillage de la session en cours (« Caissier ·
/// depuis 13:40 » du menu utilisateur), null hors session. Un verrouillage
/// suivi d'un déverrouillage la remet à l'heure.
///
/// Gardé en vie dès le lancement (`app.dart`) pour voir chaque
/// déverrouillage, même quand l'accueil n'est pas affiché.
@Riverpod(keepAlive: true)
class OperatorSince extends _$OperatorSince {
  @override
  DateTime? build() {
    ref.listen<AsyncValue<AuthStatus>>(authProvider, (previous, next) {
      final unlocked = next.value is AuthAuthenticated;
      final wasUnlocked = previous?.value is AuthAuthenticated;
      if (unlocked && !wasUnlocked) {
        state = clock.now();
      } else if (!unlocked && next.hasValue) {
        state = null;
      }
    });
    return ref.read(authProvider).value is AuthAuthenticated
        ? clock.now()
        : null;
  }
}
