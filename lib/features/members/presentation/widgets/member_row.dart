import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/widgets/profile_avatar.dart';
import '../../domain/entities/store_member.dart';
import '../member_labels.dart';
import '../providers/members_providers.dart';

/// Ligne d'un membre dans « Équipe » : initiale, nom, rôle (et statut s'il ne
/// peut pas vendre), ventes du jour sur ce téléphone.
class MemberRow extends ConsumerWidget {
  /// Crée la ligne.
  const MemberRow({
    required this.member,
    required this.showAmount,
    required this.margin,
    required this.onTap,
    this.isSelected = false,
    super.key,
  });

  /// Le membre.
  final StoreMember member;

  /// Affiche le montant du jour (permission `sales.view_all`).
  final bool showAmount;

  /// Marge à gauche et à droite de la liste.
  final double margin;

  /// Ouvre la fiche.
  final VoidCallback onTap;

  /// Fiche affichée à côté (tablette).
  final bool isSelected;

  /// Débord du cadre de la ligne choisie, de chaque côté.
  static const double _overhang = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final stats = showAmount
        ? ref.watch(memberTodayStatsProvider(member.id)).value
        : null;
    final total = stats != null && stats.saleCount > 0
        ? stats.totalAmount
        : null;
    // Texte agrandi : le montant passe sous le rôle, le nom garde sa place.
    final isStacked = context.hasLargeText;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin - _overhang),
      child: Semantics(
        selected: isSelected ? true : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isSelected ? colors.actionSubtle : null,
            borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
            border: isSelected
                ? Border.all(color: colors.selectedBorder, width: 2)
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _overhang),
              child: IconRow(
                leading: ExcludeSemantics(
                  child: ProfileAvatar(name: member.displayName, size: 44),
                ),
                title: member.displayName,
                subtitleSpan: _details(
                  context,
                  amount: isStacked && total != null ? formatFcfa(total) : null,
                ),
                minHeight: 68,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s12,
                  children: [
                    if (!isStacked && total != null)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 130),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatAmount(total),
                            semanticsLabel: formatFcfa(total),
                            style:
                                AppTypography.weight(
                                  AppTypography.label,
                                  800,
                                ).copyWith(
                                  color: colors.textPrimary,
                                  fontFeatures: AppTypography.tabularFigures,
                                ),
                          ),
                        ),
                      ),
                    const RowCaret(),
                  ],
                ),
                onTap: onTap,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// « Gérant, en attente d'activation » : le statut en couleur.
  InlineSpan? _details(BuildContext context, {required String? amount}) {
    final role = memberRoleLabel(member);
    final status = memberStatus(member);
    if (role == null && status == null && amount == null) return null;
    return TextSpan(
      children: [
        if (role != null) TextSpan(text: status == null ? role : '$role, '),
        if (status case (final label, final tone))
          TextSpan(
            text: role == null ? capitalized(label) : label,
            style: AppTypography.strong.copyWith(color: tone.colorIn(context)),
          ),
        if (amount != null)
          TextSpan(text: role == null && status == null ? amount : '\n$amount'),
      ],
    );
  }
}
