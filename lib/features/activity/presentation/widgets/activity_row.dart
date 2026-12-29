import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/activity_item.dart';
import '../activity_labels.dart';

/// Une ligne du journal : icône de sa nature, titre, heure et auteur, détail,
/// marques (sécurité, hors ligne, à vérifier) et montant.
class ActivityRow extends StatelessWidget {
  /// Crée la ligne.
  const ActivityRow({
    required this.item,
    required this.people,
    this.onTap,
    super.key,
  });

  /// Ligne d'activité.
  final ActivityItem item;

  /// « par Koffi », « Abou → Koffi ».
  final String people;

  /// Ouvre le détail (vente, session de caisse), null si aucun.
  final VoidCallback? onTap;

  static final _hour = DateFormat('HH:mm', 'fr_FR');

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final detail = activityDetail(item);
    final offline = offlineAt(item);
    final amount = signedAmount(item);
    final isOut = amount != null && amount.sign < 0;
    final absolute = amount?.abs();
    // Texte agrandi : le montant passe sous le titre, qui garde sa place.
    final isStacked = context.hasLargeText;
    return IconRow(
      leading: IconTile(activityIcon(item)),
      title: activityTitle(item),
      subtitleSpan: TextSpan(
        children: [
          TextSpan(text: '${_hour.format(item.at.toLocal())}, $people'),
          if (detail != null) TextSpan(text: '\n$detail'),
          if (isSecurityEvent(item))
            TextSpan(
              text: '\nSécurité',
              style: AppTypography.strong.copyWith(color: colors.textPrimary),
            ),
          if (offline != null)
            TextSpan(
              text: '\nFaite hors ligne à ${_hour.format(offline.toLocal())}',
            ),
          if (item.toReview)
            TextSpan(
              text: '\nÀ vérifier : changement d’utilisateur hors ligne',
              style: AppTypography.strong.copyWith(color: colors.warning),
            ),
          if (isStacked && absolute != null)
            TextSpan(
              text: '\n${isOut ? '−\u00A0' : ''}${formatFcfa(absolute)}',
              style: AppTypography.strong.copyWith(color: colors.textPrimary),
            ),
        ],
      ),
      minHeight: 62,
      trailing: isStacked || absolute == null
          ? null
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${isOut ? '−\u00A0' : ''}${formatAmount(absolute)}',
                  semanticsLabel:
                      '${isOut ? 'moins ' : ''}${formatFcfa(absolute)}',
                  style: AppTypography.weight(AppTypography.label, 800)
                      .copyWith(
                        color: colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                ),
              ),
            ),
      onTap: onTap,
    );
  }
}

/// Icône de la nature d'une ligne.
IconData activityIcon(ActivityItem item) {
  if (isSecurityEvent(item)) return AppIcons.shieldCheck;
  return switch (item.kind) {
    ActivityKind.sale => AppIcons.money,
    ActivityKind.saleReturn => AppIcons.arrowUUpLeft,
    ActivityKind.cashMovement => AppIcons.arrowsDownUp,
    ActivityKind.cashOpen || ActivityKind.cashClose => AppIcons.lockSimple,
    ActivityKind.stockAdjustment => AppIcons.package,
    ActivityKind.event => switch (item.eventType) {
      'operator_switched' || 'cash_handover_skipped' => AppIcons.users,
      final type? when type.startsWith('product_') => AppIcons.tag,
      final type? when type.startsWith('category_') => AppIcons.tag,
      _ => AppIcons.clock,
    },
  };
}
