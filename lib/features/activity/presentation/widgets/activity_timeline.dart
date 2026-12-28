import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/activity_item.dart';
import '../activity_labels.dart';

/// En-tête d'un jour de la frise : « Aujourd'hui · sam. 12 déc. » et le
/// nombre d'opérations.
class ActivityDayHeader extends StatelessWidget {
  /// Crée l'en-tête.
  const ActivityDayHeader({required this.day, super.key});

  /// Jour affiché.
  final ActivityDay day;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final date = day.date;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text.rich(
                TextSpan(
                  text: day.label,
                  children: [
                    if (date != null)
                      TextSpan(
                        text: ' · $date',
                        style: AppTypography.body.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
                style: AppTypography.bodyStrong.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
          Text(
            operationCount(day.items.length),
            style: AppTypography.metaRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne de la frise : heure, pastille reliée à la suivante, titre,
/// montant, auteur et marques (hors ligne, sécurité, à vérifier).
class ActivityTimelineRow extends StatelessWidget {
  /// Crée la ligne.
  const ActivityTimelineRow({
    required this.item,
    required this.people,
    this.onTap,
    super.key,
  });

  /// Ligne d'activité.
  final ActivityItem item;

  /// « Par Koffi », « Abou → Koffi ».
  final String people;

  /// Ouvre le détail (vente, session de caisse), null si aucun.
  final VoidCallback? onTap;

  static final _hour = DateFormat('H:mm', 'fr_FR');

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final secondary = AppTypography.metaRegular.copyWith(
      color: colors.textSecondary,
    );
    final detail = activityDetail(item);
    final amount = signedAmount(item);
    final offline = offlineAt(item);
    final security = isSecurityEvent(item);
    const tabular = AppTypography.tabularFigures;
    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                _hour.format(item.at.toLocal()),
                textAlign: TextAlign.right,
                style: secondary.copyWith(fontFeatures: tabular),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 32,
            child: Column(
              children: [
                ActivityNode(item: item),
                Expanded(
                  child: Container(
                    width: 2,
                    constraints: const BoxConstraints(minHeight: 12),
                    color: colors.border,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5, bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (security)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        'SÉCURITÉ',
                        style: AppTypography.weight(AppTypography.caption, 700)
                            .copyWith(
                              color: colors.textSecondary,
                              letterSpacing: 0.5,
                            ),
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          activityTitle(item),
                          style: AppTypography.bodyStrong.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      if (amount != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          _amount(amount),
                          style: AppTypography.bodyStrong.copyWith(
                            color: colors.textPrimary,
                            fontFeatures: tabular,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    people,
                    style: AppTypography.meta.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 3),
                    Text(detail, style: secondary),
                  ],
                  if (offline != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.cloud_off_outlined,
                            size: 14,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Faite hors ligne à '
                            '${_hour.format(offline.toLocal())}',
                            style: secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (item.toReview) ...[
                    const SizedBox(height: AppSpacing.xs),
                    const StatusIndicator(
                      label: 'À vérifier : changement d’utilisateur hors ligne',
                      tone: StatusTone.warning,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return MergeSemantics(
      child: _Appear(
        child: onTap == null ? row : InkWell(onTap: onTap, child: row),
      ),
    );
  }

  /// « 6 750 FCFA », « −2 000 FCFA ».
  static String _amount(Decimal amount) => amount < Decimal.zero
      ? '−${formatFcfa(amount.abs())}'
      : formatFcfa(amount);
}

/// Pastille d'une ligne : icône et teinte de sa nature, foncée pour un
/// événement de sécurité, cerclée d'ambre pour une opération à vérifier.
class ActivityNode extends StatelessWidget {
  /// Crée la pastille.
  const ActivityNode({required this.item, super.key});

  /// Ligne d'activité.
  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground) = isSecurityEvent(item)
        ? (colors.textPrimary, colors.surface)
        : switch (item.kind) {
            ActivityKind.sale => (colors.actionSubtle, colors.actionText),
            ActivityKind.saleReturn => (
              colors.compareMuted,
              colors.compareText,
            ),
            ActivityKind.cashMovement ||
            ActivityKind.cashOpen ||
            ActivityKind.cashClose => (
              colors.performanceSubtle,
              colors.performanceText,
            ),
            ActivityKind.stockAdjustment ||
            ActivityKind.event => (colors.surfaceSunken, colors.textPrimary),
          };
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: item.toReview
              ? Border.all(color: colors.warning, width: 2)
              : null,
        ),
        child: Icon(_icon, size: 16, color: foreground),
      ),
    );
  }

  IconData get _icon {
    if (isSecurityEvent(item)) return Icons.shield_outlined;
    return switch (item.kind) {
      ActivityKind.sale => Icons.receipt_long_outlined,
      ActivityKind.saleReturn => Icons.undo,
      ActivityKind.cashMovement ||
      ActivityKind.cashOpen ||
      ActivityKind.cashClose => Icons.payments_outlined,
      ActivityKind.stockAdjustment => Icons.inventory_2_outlined,
      ActivityKind.event => switch (item.eventType) {
        'operator_switched' || 'cash_handover_skipped' => Icons.swap_horiz,
        final type? when type.startsWith('product_') => Icons.sell_outlined,
        final type? when type.startsWith('category_') => Icons.sell_outlined,
        _ => Icons.circle_outlined,
      },
    };
  }
}

/// Apparition d'une ligne : fondu et montée de 4 px en 160 ms, sans
/// animation quand le téléphone les réduit.
class _Appear extends StatelessWidget {
  const _Appear({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 4 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
