import 'dart:async';

import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/session/activity_log.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/cash_session.dart';
import '../../providers/cash_register_di_providers.dart';

part 'cash_handover_provider.g.dart';

/// Passation proposée : la caisse [session], ouverte par un autre membre,
/// est reprise par [memberId] qui vient de déverrouiller.
typedef HandoverProposal = ({CashSession session, String memberId});

/// Passation de caisse au changement d'opérateur (TD-5) : proposée, jamais
/// imposée. L'écart d'une session est imputé à celui qui l'a ouverte ; quand
/// un autre membre reprend une caisse ouverte sans la clôturer, l'événement
/// `cash_handover_skipped` le signale au propriétaire.
///
/// L'état est la passation à proposer au membre qui vient de déverrouiller
/// (feuille ouverte par le shell), null sinon. Les décisions sont gardées en
/// mémoire pour ne pas reposer la question au même membre pour la même
/// session.
@Riverpod(keepAlive: true)
class CashHandover extends _$CashHandover {
  static final _logger = Logger();

  /// Couples « session|membre » déjà tranchés.
  final _decided = <String>{};

  /// « Continuer sans passation » choisi avant de rendre la main : la
  /// session concernée. Appliqué au membre suivant, sans lui reposer la
  /// question.
  String? _plannedSkip;

  @override
  HandoverProposal? build() {
    ref.listen(authProvider, (previous, next) {
      final status = next.value;
      final memberId = switch (status) {
        AuthAuthenticated(:final member?) => member.id,
        _ => null,
      };
      if (memberId == null) {
        if (!next.isLoading) state = null;
        return;
      }
      final before = switch (previous?.value) {
        AuthAuthenticated(:final member?) => member.id,
        _ => null,
      };
      if (before != memberId) unawaited(_onUnlocked(memberId));
    });
    return null;
  }

  /// « Continuer sans passation » avant « Changer d'utilisateur » : le
  /// membre suivant reprend la caisse [sessionId] sans qu'on le lui demande.
  void planSkip(String sessionId) => _plannedSkip = sessionId;

  /// Le membre reprend la caisse proposée sans la clôturer.
  Future<void> skip() async {
    final proposal = state;
    if (proposal == null) return;
    state = null;
    await _recordSkip(proposal.session, proposal.memberId);
  }

  /// Le membre clôture la caisse proposée (puis ouvre la sienne).
  void closing() {
    final proposal = state;
    if (proposal == null) return;
    _decided.add(_key(proposal.session.id, proposal.memberId));
    state = null;
  }

  /// « Annuler » : la question sera reposée au prochain déverrouillage.
  void dismiss() => state = null;

  Future<void> _onUnlocked(String memberId) async {
    final planned = _plannedSkip;
    _plannedSkip = null;
    final CashSession? session;
    try {
      session = await ref
          .read(cashRegisterRepositoryProvider)
          .watchActiveSession()
          .first;
    } on Object catch (e) {
      _logger.w('[CashHandover] Active session unreadable: $e');
      return;
    }
    if (!ref.mounted) return;
    final opener = session?.openedByMemberId;
    // Pas de caisse, caisse sans auteur connu, ou caisse de ce membre.
    if (session == null || opener == null || opener == memberId) {
      state = null;
      return;
    }
    if (_decided.contains(_key(session.id, memberId))) return;
    if (planned == session.id) {
      await _recordSkip(session, memberId);
      return;
    }
    state = (session: session, memberId: memberId);
  }

  Future<void> _recordSkip(CashSession session, String memberId) async {
    _decided.add(_key(session.id, memberId));
    try {
      await ref
          .read(activityLogProvider)
          .record(ActivityEventType.cashHandoverSkipped, {
            'from_member_id': session.openedByMemberId,
            'to_member_id': memberId,
            'cash_session_id': session.id,
          });
    } on Object catch (e) {
      _logger.w('[CashHandover] Activity not saved: $e');
    }
  }

  static String _key(String sessionId, String memberId) =>
      '$sessionId|$memberId';
}
