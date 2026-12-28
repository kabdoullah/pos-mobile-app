import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/widgets/profile_strip.dart';

/// Carte de la caisse en jeu dans une passation : qui l'a ouverte, à quelle
/// heure, et son état.
class HandoverCashCard extends StatelessWidget {
  /// Crée la carte.
  const HandoverCashCard({
    required this.title,
    required this.openedAt,
    this.openerName,
    super.key,
  });

  /// « Caisse d'Abou » ou « Votre caisse ».
  final String title;

  /// Ouverture de la session.
  final DateTime openedAt;

  /// Nom de celui qui l'a ouverte (initiales), null s'il est inconnu.
  final String? openerName;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = openerName;
    final time = DateFormat('H:mm', 'fr_FR').format(openedAt.toLocal());
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSurface),
        ),
        child: Row(
          children: [
            if (name != null) ...[
              ProfileAvatar(name: name, size: 40, ring: false),
              const SizedBox(width: 12),
            ] else ...[
              Icon(Icons.point_of_sale_outlined, color: colors.textSecondary),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyStrong.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    'Ouverte à $time',
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const StatusIndicator(label: 'Ouverte', tone: StatusTone.success),
          ],
        ),
      ),
    );
  }
}

/// Choix d'une passation : un titre et ce qu'il entraîne. [emphasized] :
/// contour et titre cacao (choix conseillé), sinon neutre. Aucun n'est un
/// bouton plein : les deux choix sont légitimes.
class HandoverOption extends StatelessWidget {
  /// Crée l'option.
  const HandoverOption({
    required this.title,
    required this.detail,
    required this.onTap,
    this.emphasized = false,
    super.key,
  });

  /// Action (« Clôturer et changer d'utilisateur »).
  final String title;

  /// Conséquence, en une phrase.
  final String detail;

  /// Choix fait.
  final VoidCallback onTap;

  /// Choix conseillé.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final border = emphasized ? colors.selectedBorder : colors.borderStrong;
    return Semantics(
      button: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: border, width: emphasized ? 1.5 : 1),
          borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.bodyStrong.copyWith(
                          color: emphasized
                              ? colors.actionText
                              : colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.chevron_right,
                  color: emphasized ? colors.actionText : colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
