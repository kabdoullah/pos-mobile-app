import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/api_exception.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../activity/providers/activity_di_providers.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../sales/domain/repositories/sales_repository.dart';
import '../../../sales/providers/sales_di_providers.dart';
import '../../domain/entities/store_member.dart';
import '../../providers/members_di_providers.dart';

part 'members_providers.g.dart';

/// Membres de la boutique, lus sur le serveur (écran « Employés »).
@riverpod
Future<List<StoreMember>> storeMembers(Ref ref) =>
    ref.read(membersRepositoryProvider).listMembers();

/// Ventes du jour de [memberId] **enregistrées sur ce téléphone** (R1) :
/// le serveur seul connaît celles des autres appareils. Réémet à chaque
/// vente, se réabonne à minuit.
@riverpod
Stream<DailyStats> memberTodayStats(Ref ref, String memberId) {
  // watchTodayStats() fige « aujourd'hui » à l'abonnement.
  ref.watch(todayProvider);
  return ref
      .watch(salesRepositoryProvider)
      .watchTodayStats(performedBy: memberId);
}

/// Fenêtre où chercher la dernière vente d'un employé.
const lastSaleLookback = Duration(days: 30);

/// Dernière vente de [memberId] sur tous les appareils, lue dans
/// l'activité du serveur (R2 : une ligne, en ligne, formule Business) ;
/// null s'il n'en a pas fait depuis [lastSaleLookback].
@riverpod
Future<ActivityItem?> memberLastSale(Ref ref, String memberId) async {
  final now = clock.now();
  final page = await ref
      .read(activityRepositoryProvider)
      .activity(
        ActivityQuery(
          from: now.subtract(lastSaleLookback),
          to: now.add(const Duration(minutes: 1)),
          memberId: memberId,
          kinds: const {ActivityKind.sale},
        ),
        limit: 1,
      );
  return page.items.firstOrNull;
}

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
