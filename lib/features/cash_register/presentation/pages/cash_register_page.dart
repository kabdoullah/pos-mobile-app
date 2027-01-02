import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../../domain/entities/cash_movement.dart';
import '../../domain/entities/cash_session.dart';
import '../cash_register_messages.dart';
import '../cash_session_labels.dart';
import '../providers/cash_register_providers.dart';
import '../widgets/cash_calculation.dart';
import '../widgets/cash_movement_sheet.dart';
import '../widgets/cash_movement_tile.dart';
import '../widgets/cash_page.dart';
import '../widgets/cash_session_row.dart';
import 'open_cash_session_page.dart';

/// Nombre de mouvements affichés sur l'écran de la caisse active.
const _recentMovementCount = 10;

/// Clôtures rappelées à droite, sur tablette.
const _recentClosureCount = 3;

/// « Ma caisse » : ce qu'il y a dans le tiroir et comment on y arrive, les
/// entrées et sorties, la clôture ; ou l'invitation à ouvrir la caisse.
/// Une anomalie du serveur (clôture refusée, retour refusé) s'affiche en tête.
class CashRegisterPage extends ConsumerWidget {
  /// Crée l'écran de la caisse.
  const CashRegisterPage({this.backLabel, super.key});

  /// Écran d'où l'on vient, sur iPhone.
  final String? backLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeCashSessionProvider);
    final session = active.value;
    if (session != null) {
      return _OpenCash(session: session, backLabel: backLabel);
    }
    return CashPage.body(
      title: 'Ma caisse',
      backLabel: backLabel,
      hasPanelBack: false,
      actions: const [_HistoryLink()],
      body: active.when(
        loading: () => const CashPageSkeleton(),
        error: (_, _) => EmptyState(
          icon: AppIcons.warning,
          title: 'Caisse indisponible',
          message: 'Impossible de lire la caisse sur ce téléphone.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(activeCashSessionProvider),
        ),
        data: (_) =>
            const TourLauncher(tour: Tour.openRegister, child: _ClosedCash()),
      ),
    );
  }
}

Future<void> _openHistory(BuildContext context, WidgetRef ref) async {
  if (await requireFeature(context, ref, PlanFeature.cashMovements) &&
      context.mounted) {
    await context.push(Routes.cashHistory);
  }
}

class _HistoryLink extends ConsumerWidget {
  const _HistoryLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(permissionsProvider).can(AppPermission.cashView)
      ? TextButton(
          onPressed: () => _openHistory(context, ref),
          child: const Text('Historique'),
        )
      : const SizedBox.shrink();
}

/// Caisse fermée : ouvrir, et le dernier comptage pour mémoire.
class _ClosedCash extends ConsumerWidget {
  const _ClosedCash();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canOpen = ref.watch(permissionsProvider).can(AppPermission.cashOpen);
    final last = lastClosedSession(
      ref.watch(localCashSessionHistoryProvider).value,
    );
    final counted = last?.countedAmount;
    final gap = last?.discrepancyAmount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: _RejectedCloseAlert(),
        ),
        Expanded(
          child: EmptyState(
            icon: AppIcons.money,
            title: 'La caisse est fermée',
            message:
                'Comptez les espèces du tiroir puis ouvrez la caisse. Ma '
                'Caisse suivra le solde toute la journée.',
            moreActions: [
              if (canOpen)
                TourTarget(
                  stop: TourStop.openRegister,
                  child: PrimaryButton(
                    label: 'Ouvrir la caisse',
                    height: 60,
                    isProminent: true,
                    onPressed: () => showOpenCashSession(context),
                  ),
                ),
            ],
          ),
        ),
        if (last != null && counted != null)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                spacing: AppSpacing.s12,
                children: [
                  const IconTile(AppIcons.clock, size: 44),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dernier comptage : ${formatFcfa(counted)}',
                          style: AppTypography.bodyStrong.copyWith(
                            color: AppColors.of(context).textPrimary,
                          ),
                        ),
                        Text(
                          [
                            'Clôturée ${closureLabel(last.closedAt!)}',
                            if (gap != null)
                              switch (gap.sign) {
                                0 => 'équilibrée',
                                > 0 => '${formatFcfa(gap)} en trop',
                                _ => 'il manquait ${formatFcfa(gap.abs())}',
                              },
                          ].join(', '),
                          style: AppTypography.metaRegular.copyWith(
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Dernière clôture refusée par le serveur : bandeau en tête, avec l'action
/// qui règle le problème.
class _RejectedCloseAlert extends ConsumerWidget {
  const _RejectedCloseAlert();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = _latestClosed(ref);
    final rejectionCode = latest?.rejectionCode;
    if (latest == null || rejectionCode == null) {
      return const SizedBox.shrink();
    }
    return NoticeBanner(
      tone: StatusTone.error,
      title: 'Dernière clôture refusée par le serveur',
      message: cashRegisterMessage(rejectionCode),
      actionLabel: 'Voir la session',
      onAction: () =>
          context.push(Routes.cashSessionDetail.replaceFirst(':id', latest.id)),
    );
  }
}

CashSession? _latestClosed(WidgetRef ref) => ref
    .watch(localCashSessionHistoryProvider)
    .value
    ?.where((s) => s.status == CashSessionStatus.closed)
    .firstOrNull;

/// Caisse ouverte.
class _OpenCash extends ConsumerWidget {
  const _OpenCash({required this.session, required this.backLabel});

  final CashSession session;
  final String? backLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final summary = ref.watch(cashSummaryProvider(session.id));
    final data = summary.value;
    return CashPage(
      title: 'Ma caisse',
      backLabel: backLabel,
      hasPanelBack: false,
      // « Voir tout » mène déjà à l'historique.
      actions: [
        if (_previousClosures(context, ref).isEmpty) const _HistoryLink(),
      ],
      footer: permissions.can(AppPermission.cashClose)
          ? PrimaryButton(
              label: 'Clôturer la caisse',
              icon: AppIcons.lockSimple,
              height: AppSpacing.buttonHeight,
              onPressed: () => context.push(Routes.cashClose),
            )
          : null,
      side: [
        _Movements(sessionId: session.id),
        const _PreviousClosures(),
      ],
      children: [
        if (_latestClosed(ref)?.rejectionCode != null)
          const _RejectedCloseAlert(),
        if (data != null && data.rejectedCashRefunds > Decimal.zero)
          RejectedRefundsNotice(data.rejectedCashRefunds),
        if (data != null)
          _Drawer(session: session, expected: data.expectedAmount)
        else if (summary.hasError)
          NoticeBanner(
            tone: StatusTone.error,
            message: cashRegisterErrorMessage(summary.error!),
          )
        else
          const SkeletonBox(height: 110),
        if (permissions.can(AppPermission.cashMovement)) const _MovementKeys(),
        if (data != null) CashCalculation(CashFigures.fromSummary(data)),
      ],
    );
  }
}

/// « Vous devriez avoir dans le tiroir », en grand.
class _Drawer extends ConsumerWidget {
  const _Drawer({required this.session, required this.expected});

  final CashSession session;
  final Decimal expected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final opener = session.openedByMemberId;
    final name = opener == null
        ? null
        : ref.watch(memberDisplayNameProvider(opener)).value;
    final since = sessionOpenedSinceLabel(
      session.openedAt,
      ref.watch(todayProvider),
    );
    const label = 'Vous devriez avoir dans le tiroir';
    final isNegative = expected < Decimal.zero;
    final isLarge =
        MediaQuery.sizeOf(context).width >= ResponsiveBreakpoints.medium &&
        !isShortWindow(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          label: '$label : ${formatFcfa(expected)}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.weight(
                  AppTypography.body,
                  600,
                ).copyWith(color: colors.textSecondary),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  amountSpan(
                    expected,
                    AppTypography.figureDisplay.copyWith(
                      fontSize: isLarge ? 60 : 48,
                      color: isNegative ? colors.error : colors.textPrimary,
                    ),
                  ),
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ],
          ),
        ),
        if (isNegative)
          const StatusIndicator(
            label: 'Solde négatif : vérifiez les sorties et remboursements',
            tone: StatusTone.error,
          ),
        Text(
          name == null ? 'Ouverte $since' : 'Ouverte $since, par $name',
          style: AppTypography.metaRegular.copyWith(
            color: colors.textSecondary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
      ],
    );
  }
}

/// « Entrée » et « Sortie », côte à côte.
class _MovementKeys extends ConsumerStatefulWidget {
  const _MovementKeys();

  @override
  ConsumerState<_MovementKeys> createState() => _MovementKeysState();
}

class _MovementKeysState extends ConsumerState<_MovementKeys> {
  /// Une seule feuille à la fois, même sur un double appui.
  bool _isOpening = false;

  Future<void> _open(CashMovementType type) async {
    if (_isOpening) return;
    _isOpening = true;
    try {
      if (await requireFeature(context, ref, PlanFeature.cashMovements) &&
          mounted) {
        await showCashMovementSheet(context, type);
      }
    } finally {
      _isOpening = false;
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.sm,
    children: [
      for (final (label, icon, type) in const [
        ('Entrée', AppIcons.plus, CashMovementType.cashIn),
        ('Sortie', AppIcons.minus, CashMovementType.cashOut),
      ])
        Expanded(
          child: SecondaryButton(
            label: label,
            icon: icon,
            height: 56,
            onPressed: () => unawaited(_open(type)),
          ),
        ),
    ],
  );
}

class _Movements extends ConsumerWidget {
  const _Movements({required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(cashMovementsProvider(sessionId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Mouvements du jour'),
        ...movements.when(
          loading: () => const [SkeletonBox(height: 58)],
          error: (e, _) => [
            NoticeBanner(
              tone: StatusTone.error,
              message: cashRegisterErrorMessage(e),
            ),
          ],
          data: (movements) => movements.isEmpty
              ? [
                  Text(
                    'Aucune entrée ni sortie d’argent pour l’instant.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.of(context).textSecondary,
                    ),
                  ),
                ]
              : [
                  for (final movement in movements.take(_recentMovementCount))
                    CashMovementTile(movement: movement),
                ],
        ),
      ],
    );
  }
}

/// Clôtures rappelées sur « Ma caisse » ; vide sur téléphone, ou sans accès à
/// l'historique.
List<CashSession> _previousClosures(BuildContext context, WidgetRef ref) {
  final isTablet =
      MediaQuery.sizeOf(context).shortestSide >= ResponsiveBreakpoints.medium;
  final canView =
      ref.watch(permissionsProvider).can(AppPermission.cashView) &&
      ref.watch(entitlementsProvider).can(PlanFeature.cashMovements);
  if (!isTablet || !canView) return const [];
  return [
    ...?ref
        .watch(localCashSessionHistoryProvider)
        .value
        ?.where((s) => s.status == CashSessionStatus.closed)
        .take(_recentClosureCount),
  ];
}

/// « Clôtures précédentes » de cet appareil, là où il y a la place : sur
/// téléphone, elles sont derrière « Historique ».
class _PreviousClosures extends ConsumerWidget {
  const _PreviousClosures();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final closed = _previousClosures(context, ref);
    if (closed.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Clôtures précédentes',
          actionLabel: 'Voir tout',
          onAction: () => _openHistory(context, ref),
        ),
        for (final session in closed) ClosureRow(session: session),
      ],
    );
  }
}
