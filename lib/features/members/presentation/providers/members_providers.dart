import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/api_exception.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../domain/entities/store_member.dart';
import '../../providers/members_di_providers.dart';

part 'members_providers.g.dart';

/// Membres de la boutique, lus sur le serveur (écran « Employés »).
@riverpod
Future<List<StoreMember>> storeMembers(Ref ref) =>
    ref.read(membersRepositoryProvider).listMembers();

/// Écritures de l'écran « Employés ». `keepAlive` : la feuille qui
/// déclenche l'appel peut disparaître pendant la requête.
///
/// Chaque méthode lève [StepUpRequiredException] sans jeton valable (le
/// jeton refusé est oublié) : l'écran redemande le mot de passe.
@Riverpod(keepAlive: true)
class MemberActions extends _$MemberActions {
  @override
  void build() {}

  /// Ajoute un employé ; renvoie son code d'activation (montré une fois).
  Future<ActivationCode> create(String displayName, MemberRole role) async {
    final (_, code) = await _withToken(
      (token) => ref
          .read(membersRepositoryProvider)
          .createMember(
            displayName: displayName,
            role: role,
            stepUpToken: token,
          ),
    );
    return code;
  }

  /// Nouveau code d'activation pour [memberId].
  Future<ActivationCode> resetPin(String memberId) => _withToken(
    (token) => ref
        .read(membersRepositoryProvider)
        .resetPin(memberId, stepUpToken: token),
  );

  /// Renomme, change le rôle, désactive ou réactive [memberId].
  Future<void> update(
    String memberId, {
    String? displayName,
    MemberRole? role,
    bool? isActive,
  }) => _withToken(
    (token) => ref
        .read(membersRepositoryProvider)
        .updateMember(
          memberId,
          stepUpToken: token,
          displayName: displayName,
          role: role,
          isActive: isActive,
        ),
  );

  Future<T> _withToken<T>(Future<T> Function(String token) call) async {
    final stepUp = ref.read(stepUpSessionProvider.notifier);
    final token = stepUp.validToken;
    if (token == null) {
      throw StepUpRequiredException(detail: 'Step-up authentication required.');
    }
    final T result;
    try {
      result = await call(token);
    } on StepUpRequiredException {
      stepUp.forget();
      rethrow;
    }
    ref.invalidate(storeMembersProvider);
    return result;
  }
}
