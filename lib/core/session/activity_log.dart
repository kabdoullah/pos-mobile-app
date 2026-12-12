import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../sync/sync_providers.dart';
import '../sync/sync_queue_repository.dart';

part 'activity_log.g.dart';

/// Événements de l'appareil partagé (phase 9 du backend), mis dans la file
/// de synchro comme des opérations (séquence et auteur figés) et envoyés
/// par `POST /sync/activity` après les ventes, retours et caisse. Le champ
/// `details` n'accepte que les identifiants prévus par le serveur : jamais
/// de PIN, de nom ni de texte libre.
class ActivityLog {
  /// Crée le journal.
  ActivityLog(this._queue);

  final SyncQueueRepository _queue;

  /// [memberId] prend la main : `operator_switched` (auteur : l'entrant), si
  /// ce n'est pas déjà le dernier opérateur de l'appareil.
  Future<void> operatorUnlocked(String memberId) =>
      _queue.enqueueOperatorSwitch(memberId);

  /// [toMemberId] reprend la caisse [cashSessionId] sans passation (TD-5) :
  /// `cash_handover_skipped` au nom du sortant [fromMemberId].
  Future<void> handoverSkipped({
    required String fromMemberId,
    required String toMemberId,
    required String cashSessionId,
  }) => _queue.enqueueActivityEvent(
    eventType: 'cash_handover_skipped',
    details: {'to_member_id': toMemberId, 'cash_session_id': cashSessionId},
    authorMemberId: fromMemberId,
  );

  /// Le PIN de [memberId] vient d'être bloqué hors ligne (attente ou
  /// blocage) : `pin_locked` au nom de ce membre. En ligne, le serveur
  /// journalise lui-même ses blocages.
  Future<void> pinLocked(String memberId) => _queue.enqueueActivityEvent(
    eventType: 'pin_locked',
    authorMemberId: memberId,
  );
}

/// Journal d'activité de l'appareil. Objet sans état : lu puis utilisé
/// aussitôt, il survit à la libération du provider.
@riverpod
ActivityLog activityLog(Ref ref) =>
    ActivityLog(ref.watch(syncQueueRepositoryProvider));
