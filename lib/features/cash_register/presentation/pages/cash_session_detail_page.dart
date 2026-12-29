import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../domain/entities/cash_count.dart';
import '../../domain/entities/cash_movement.dart';
import '../../domain/entities/cash_session.dart';
import '../../domain/entities/cash_session_detail.dart';
import '../../domain/repositories/cash_register_repository.dart';
import '../cash_register_messages.dart';
import '../cash_session_labels.dart';
import '../providers/cash_register_providers.dart';
import '../widgets/cash_calculation.dart';
import '../widgets/cash_movement_tile.dart';
import '../widgets/cash_page.dart';
import '../widgets/cash_session_row.dart';
import '../widgets/discrepancy.dart';

/// Détail d'une session de caisse : chiffres, avertissements (recalcul
/// serveur, opérations après clôture, retour refusé, refus de clôture) et
/// mouvements.
///
/// Une session de ce téléphone s'affiche d'après l'appareil, enrichie en
/// ligne par le serveur une fois synchronisée. Une session d'un autre
/// téléphone ne se lit qu'en ligne.
class CashSessionDetailPage extends ConsumerWidget {
  /// Crée le détail de la session [sessionId].
  const CashSessionDetailPage({required this.sessionId, super.key});

  /// Identifiant de la session.
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(localCashSessionProvider(sessionId));
    final localSession = local.value;
    // Le serveur n'est interrogé que s'il peut compléter l'affichage : session
    // d'un autre téléphone, ou session locale entièrement synchronisée (en
    // attente ou refusée, il ne connaît pas encore la clôture).
    final needsServer =
        !(local.isLoading && !local.hasValue) &&
        (localSession == null ||
            localSession.syncStatus == CashSyncStatus.synced);
    final remote = needsServer
        ? ref.watch(remoteCashSessionDetailProvider(sessionId))
        : const AsyncValue<CashSessionDetail?>.data(null);
    void retry() {
      ref
        ..invalidate(localCashSessionProvider(sessionId))
        ..invalidate(remoteCashSessionDetailProvider(sessionId));
    }

    const title = 'Session de caisse';
    if (localSession != null) {
      return _LocalSession(session: localSession, serverDetail: remote.value);
    }
    final detail = remote.value;
    if (detail != null) {
      return _SessionPage(
        session: detail.session,
        figures: CashFigures.fromServer(detail.summary),
        notices: _serverNotices(detail),
        movements: detail.movements,
        openingCount: detail.openingCount,
        closingCount: detail.closingCount,
      );
    }
    if (local.isLoading || remote.isLoading) {
      return const CashPage.body(title: title, body: CashPageSkeleton());
    }
    return CashPage.body(
      title: title,
      body: remote.hasError
          ? EmptyState(
              icon: AppIcons.cloudSlash,
              title: 'Session indisponible',
              message: 'Vérifiez votre connexion puis réessayez.',
              actionLabel: 'Réessayer',
              onAction: retry,
            )
          : EmptyState(
              icon: AppIcons.cloudSlash,
              title: 'Session introuvable hors ligne',
              message:
                  'Cette session vient d’un autre téléphone. Connectez-vous '
                  'à Internet pour la consulter.',
              actionLabel: 'Réessayer',
              onAction: retry,
            ),
    );
  }
}

/// Avertissements tirés du serveur : recalcul et opérations arrivées après
/// la clôture.
List<Widget> _serverNotices(CashSessionDetail detail) {
  final session = detail.session;
  final summary = detail.summary;
  if (session.status != CashSessionStatus.closed) return const [];
  final lateImpact = summary.lateImpact;
  return [
    if (summary.serverRecalculated)
      _RecalculatedNotice(
        expected: session.expectedAmount ?? summary.expectedAmount,
        shown: session.clientExpectedAmount,
      ),
    if (lateImpact != Decimal.zero)
      NoticeBanner(
        tone: StatusTone.warning,
        message:
            'Opérations arrivées après clôture : '
            '${lateImpact > Decimal.zero ? '+' : ''}${formatFcfa(lateImpact)}',
      ),
  ];
}

class _RecalculatedNotice extends StatelessWidget {
  const _RecalculatedNotice({required this.expected, required this.shown});

  final Decimal expected;

  /// Montant affiché sur le téléphone à la clôture.
  final Decimal? shown;

  @override
  Widget build(BuildContext context) {
    final shown = this.shown;
    final message =
        'Montant recalculé par le serveur : ${formatFcfa(expected)}';
    return NoticeBanner(
      message: shown == null
          ? message
          : '$message (affiché : ${formatFcfa(shown)})',
    );
  }
}

/// Session de ce téléphone : chiffres locaux, ou du serveur s'il les a.
class _LocalSession extends ConsumerWidget {
  const _LocalSession({required this.session, this.serverDetail});

  final CashSession session;
  final CashSessionDetail? serverDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(cashSummaryProvider(session.id));
    final localMovements = ref.watch(cashMovementsProvider(session.id));
    final serverDetail = this.serverDetail;
    CashCount? localCount(CashCountOperation operation) =>
        ref.watch(localCashCountProvider(session.id, operation)).value;
    final figures = serverDetail != null
        ? CashFigures.fromServer(serverDetail.summary)
        : switch (summary.value) {
            final value? => CashFigures.fromSummary(value),
            null => null,
          };
    final expected = session.expectedAmount;
    final rejectedRefunds = summary.value?.rejectedCashRefunds;
    final rejectionCode = session.rejectionCode;
    final needsNote =
        rejectionCode == CashRegisterException.closingNoteRequired;

    return _SessionPage(
      session: session,
      figures: figures,
      needsNote: needsNote,
      movements: serverDetail?.movements ?? localMovements.value,
      openingCount:
          localCount(CashCountOperation.opening) ?? serverDetail?.openingCount,
      closingCount:
          localCount(CashCountOperation.closing) ?? serverDetail?.closingCount,
      notices: [
        if (rejectionCode != null && !needsNote)
          NoticeBanner(
            tone: StatusTone.error,
            title: 'Refusé par le serveur',
            message: cashRegisterMessage(rejectionCode),
          )
        else if (session.status == CashSessionStatus.closed &&
            session.syncStatus == CashSyncStatus.pending)
          const NoticeBanner(
            message:
                'Clôture pas encore envoyée au serveur. Ses chiffres '
                's’afficheront dès l’envoi.',
          ),
        if (serverDetail != null)
          ..._serverNotices(serverDetail)
        else if (session.serverRecalculated && expected != null)
          _RecalculatedNotice(
            expected: expected,
            shown: session.clientExpectedAmount,
          ),
        if (rejectedRefunds != null && rejectedRefunds > Decimal.zero)
          RejectedRefundsNotice(rejectedRefunds),
        if (figures == null && summary.hasError)
          NoticeBanner(
            tone: StatusTone.error,
            message: cashRegisterErrorMessage(summary.error!),
          ),
        if (serverDetail == null && localMovements.hasError)
          const NoticeBanner(
            tone: StatusTone.error,
            message: 'Impossible de lire les entrées et sorties.',
          ),
      ],
    );
  }
}

/// Page d'une session : résultat, heures, commentaire, comptage et calcul. Le
/// détail des coupures et des mouvements s'ouvre au toucher.
///
/// [needsNote] : clôture refusée faute de commentaire, à compléter ici.
class _SessionPage extends ConsumerStatefulWidget {
  const _SessionPage({
    required this.session,
    required this.figures,
    required this.notices,
    required this.movements,
    this.openingCount,
    this.closingCount,
    this.needsNote = false,
  });

  final CashSession session;

  /// Termes du calcul ; `null` pendant le chargement, ou illisibles.
  final CashFigures? figures;
  final List<Widget> notices;

  /// Billetterie d'ouverture et de clôture ; `null` en « Total seulement ».
  final CashCount? openingCount;
  final CashCount? closingCount;

  /// Mouvements ; `null` pendant le chargement.
  final List<CashMovement>? movements;
  final bool needsNote;

  @override
  ConsumerState<_SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends ConsumerState<_SessionPage> {
  final _noteController = TextEditingController();
  String? _noteError;
  bool _isSending = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _resubmit() async {
    if (_isSending) return;
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(() => _noteError = 'Expliquez l’écart avant de renvoyer.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _noteError = null;
      _isSending = true;
    });
    try {
      await ref
          .read(cashRegisterControllerProvider.notifier)
          .resubmitCloseWithNote(widget.session.id, note);
      messenger.showSnackBar(
        const SnackBar(content: Text('Clôture renvoyée avec le commentaire')),
      );
    } catch (e) {
      if (mounted) setState(() => _noteError = cashRegisterErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final figures = widget.figures;
    final closingCount = widget.closingCount;
    final counted = session.countedAmount;
    final expected =
        session.expectedAmount ??
        session.clientExpectedAmount ??
        figures?.expectedAmount;
    final note = session.closingNote;
    return CashPage(
      title: widget.needsNote
          ? 'Session de caisse'
          : sessionDayLabel(session.openedAt),
      gap: AppSpacing.md,
      footer: widget.needsNote
          ? PrimaryButton(
              label: 'Renvoyer la clôture',
              height: AppSpacing.buttonHeight,
              isLoading: _isSending,
              onPressed: _isSending ? null : _resubmit,
            )
          : null,
      children: [
        ...widget.notices,
        if (widget.needsNote)
          ..._completion(counted: counted, expected: expected)
        else if (counted != null && expected != null)
          CountResult(expected: expected, counted: counted)
        else if (expected != null)
          DefinitionRow(
            label: 'Vous devriez avoir dans le tiroir',
            value: formatFcfa(expected),
            emphasized: true,
          ),
        _SessionTimes(session: session),
        if (note != null && note.isNotEmpty)
          NoticeBanner(title: 'Commentaire', message: note),
        if (closingCount != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader('Comptage de clôture'),
              for (final (label, total, isBill) in [
                ('Billets', closingCount.billsTotal, true),
                ('Pièces', closingCount.coinsTotal, false),
              ])
                _CountLine(
                  label: label,
                  total: total,
                  count: closingCount,
                  isBill: isBill,
                ),
            ],
          ),
        if (figures != null)
          _Calculation(
            figures: figures,
            openingCount: widget.openingCount,
            movements: widget.movements,
          )
        else if (widget.notices.isEmpty)
          const SkeletonBox(height: 160),
      ],
    );
  }

  /// Ce qui manque pour terminer la clôture. Le montant recalculé par le
  /// serveur n'est pas gardé sur l'appareil : seul celui du téléphone est
  /// montré.
  List<Widget> _completion({
    required Decimal? counted,
    required Decimal? expected,
  }) => [
    const NoticeBanner(
      tone: StatusTone.warning,
      title: 'Il reste une étape',
      message:
          'Le montant recalculé par le serveur diffère de celui du '
          'téléphone. Expliquez l’écart pour terminer la clôture.',
    ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (counted != null)
          DefinitionRow(label: 'Compté', value: formatFcfa(counted)),
        if (expected != null)
          DefinitionRow(
            label: 'Montant du téléphone',
            value: formatFcfa(expected),
          ),
      ],
    ),
    AppTextField(
      label: 'Commentaire (obligatoire)',
      hint: 'Ex. : monnaie rendue en trop',
      controller: _noteController,
      errorText: _noteError,
      maxLines: 3,
      minLines: 1,
      maxLength: CashRegisterException.maxNoteLength,
      counterFrom: CashRegisterException.maxNoteLength - 100,
      onChanged: (_) {
        if (_noteError != null) setState(() => _noteError = null);
      },
    ),
  ];
}

/// Ouverture, clôture et synchronisation.
class _SessionTimes extends ConsumerWidget {
  const _SessionTimes({required this.session});

  final CashSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final opener = session.openedByMemberId;
    final name = opener == null
        ? null
        : ref.watch(memberDisplayNameProvider(opener)).value;
    final openedAt = session.openedAt.toLocal();
    final closedAt = session.closedAt?.toLocal();
    final time = DateFormat.Hm('fr_FR');
    final (sync, syncColor) = switch (session) {
      CashSession(rejectionCode: _?) => ('Refusée', colors.error),
      CashSession(syncStatus: CashSyncStatus.pending) => (
        'En attente de synchro',
        colors.warning,
      ),
      _ => ('Synchronisée', colors.success),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DefinitionRow(
          label: 'Ouverte',
          value: name == null
              ? time.format(openedAt)
              : '${time.format(openedAt)}, par $name',
        ),
        DefinitionRow(
          label: 'Clôturée',
          value: closedAt == null
              ? 'En cours'
              : DateUtils.isSameDay(openedAt, closedAt)
              ? time.format(closedAt)
              : '${DateFormat('d MMM', 'fr_FR').format(closedAt)} à '
                    '${time.format(closedAt)}',
        ),
        DefinitionRow(label: 'Synchro', value: sync, valueColor: syncColor),
      ],
    );
  }
}

class _Calculation extends StatelessWidget {
  const _Calculation({
    required this.figures,
    required this.openingCount,
    required this.movements,
  });

  final CashFigures figures;
  final CashCount? openingCount;
  final List<CashMovement>? movements;

  @override
  Widget build(BuildContext context) {
    final openingCount = this.openingCount;
    final movements = this.movements ?? const <CashMovement>[];
    final net = figures.cashIn - figures.cashOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Calcul'),
        if (openingCount == null)
          CashLine('Fond de caisse', figures.openingAmount)
        else
          ExpandableCashLine(
            label: 'Fond de caisse',
            value: formatAmount(figures.openingAmount),
            children: _denominations(openingCount),
          ),
        CashLine(figures.cashSalesLabel, figures.cashSales, isAdded: true),
        if (movements.isEmpty)
          DefinitionRow(
            label: 'Entrées et sorties',
            value: signedDiscrepancy(net),
          )
        else
          ExpandableCashLine(
            label: 'Entrées et sorties',
            value: signedDiscrepancy(net),
            // Un mouvement refusé ne compte pas : il ne reste pas caché.
            isInitiallyExpanded: movements.any(
              (m) => m.syncStatus == CashSyncStatus.rejected,
            ),
            children: [
              for (final movement in movements)
                CashMovementTile(movement: movement),
            ],
          ),
        if (figures.cashRefunds > Decimal.zero)
          CashLine('Remboursements', figures.cashRefunds, isAdded: false),
        MobileMoneyLine(figures.mobileMoneySales),
      ],
    );
  }
}

/// Total des billets ou des pièces, qui s'ouvre sur les coupures comptées.
class _CountLine extends StatelessWidget {
  const _CountLine({
    required this.label,
    required this.total,
    required this.count,
    required this.isBill,
  });

  final String label;
  final Decimal total;
  final CashCount count;
  final bool isBill;

  @override
  Widget build(BuildContext context) => total == Decimal.zero
      ? CashLine(label, total)
      : ExpandableCashLine(
          label: label,
          value: formatAmount(total),
          children: _denominations(count, isBill: isBill),
        );
}

/// « Billet 10 000 × 2 : 20 000 », pour chaque coupure comptée.
List<Widget> _denominations(CashCount count, {bool? isBill}) => [
  for (final MapEntry(key: d, value: quantity) in count.quantities.entries)
    if (quantity > 0 && (isBill == null || d.isBill == isBill))
      Padding(
        padding: const EdgeInsets.only(left: AppSpacing.md),
        child: CashLine(
          '${d.isBill ? 'Billet' : 'Pièce'} '
          '${formatAmount(Decimal.fromInt(d.value))} × $quantity',
          count.subtotalOf(d),
        ),
      ),
];
