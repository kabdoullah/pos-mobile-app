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
  ({String sessionId, String? outgoing})? _plannedSkip;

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
  /// [outgoingMemberId] (l'opérateur qui passe la main) est l'auteur de
  /// `cash_handover_skipped`.
  void planSkip(String sessionId, {required String? outgoingMemberId}) =>
      _plannedSkip = (sessionId: sessionId, outgoing: outgoingMemberId);

  /// Le membre reprend la caisse proposée sans la clôturer.
  Future<void> skip() async {
    final proposal = state;
    if (proposal == null) return;
    state = null;
    final session = proposal.session;
    await _recordSkip(
      session,
      proposal.memberId,
      from: session.openedByMemberId,
    );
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
    if (planned?.sessionId == session.id) {
      await _recordSkip(session, memberId, from: planned?.outgoing ?? opener);
      return;
    }
    state = (session: session, memberId: memberId);
  }

  /// `cash_handover_skipped` au nom du sortant [from] ; rien s'il est
  /// inconnu ou si c'est le même membre qui revient.
  Future<void> _recordSkip(
    CashSession session,
    String memberId, {
    required String? from,
  }) async {
    _decided.add(_key(session.id, memberId));
    if (from == null || from == memberId) return;
    try {
      await ref
          .read(activityLogProvider)
          .handoverSkipped(
            fromMemberId: from,
            toMemberId: memberId,
            cashSessionId: session.id,
          );
    } on Object catch (e) {
      _logger.w('[CashHandover] Activity not saved: $e');
    }
  }

  static String _key(String sessionId, String memberId) =>
      '$sessionId|$memberId';
}
