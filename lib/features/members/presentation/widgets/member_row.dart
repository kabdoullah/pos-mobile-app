import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/widgets/profile_strip.dart';
import '../../domain/entities/store_member.dart';
import '../member_labels.dart';
import '../providers/members_providers.dart';

/// Ligne d'un membre dans « Équipe » : initiales, nom, « rôle · statut »,
/// ventes du jour sur ce téléphone ([showAmount]) et chevron.
///
/// Le propriétaire n'a ni montant ni chevron : il se modifie depuis son
/// compte (`OWNER_NOT_EDITABLE`). Un membre désactivé est estompé.
class MemberRow extends ConsumerWidget {
  /// Crée la ligne.
  const MemberRow({
    required this.member,
    required this.showAmount,
    this.onTap,
    this.selected = false,
    super.key,
  });

  /// Le membre.
  final StoreMember member;

  /// Affiche le montant du jour (permission `sales.view_all`).
  final bool showAmount;

  /// Ouvre la fiche ; ignoré pour le propriétaire.
  final VoidCallback? onTap;

  /// Ligne choisie (tablette, fiche affichée à côté).
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final (status, tone) = memberStatus(member);
    final tappable = !member.isOwner && onTap != null;
    final stats = showAmount && !member.isOwner
        ? ref.watch(memberTodayStatsProvider(member.id)).value
        : null;

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      child: Row(
        children: [
          ProfileAvatar(name: member.displayName, size: 40, ring: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyStrong.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (memberRoleLabel(member) case final role?)
                      Flexible(
                        child: Text(
                          '$role · ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.metaRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    Flexible(
                      child: StatusIndicator(label: status, tone: tone),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (stats != null && stats.saleCount > 0) ...[
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatAmount(stats.totalAmount),
                  style: AppTypography.bodyStrong.copyWith(
                    color: colors.textPrimary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                Text(
                  'FCFA auj.',
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
          if (tappable) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(Icons.chevron_right, color: colors.textSecondary),
          ],
        ],
      ),
    );

    final row = Opacity(
      opacity: member.isActive ? 1 : 0.7,
      child: ColoredBox(
        color: selected ? colors.surfaceSunken : Colors.transparent,
        child: content,
      ),
    );
    if (!tappable) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        hint: 'Ouvrir la fiche',
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}
