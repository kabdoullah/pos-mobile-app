import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Ligne d'une liste : une tuile, un titre, une précision, et à droite un
/// chiffre ou un bouton. Filet dessous.
class IconRow extends StatelessWidget {
  /// Crée la ligne.
  const IconRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.titleColor,
    this.minHeight = AppSpacing.rowHeight,
    this.onTap,
    super.key,
  });

  /// Tuile ou vignette, à gauche.
  final Widget leading;

  /// Titre.
  final String title;

  /// Précision sous le titre.
  final String? subtitle;

  /// Contenu à droite.
  final Widget? trailing;

  /// Couleur du titre (action destructive).
  final Color? titleColor;

  /// Hauteur minimale.
  final double minHeight;

  /// Action de la ligne ; `null` = ligne à lire.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final subtitle = this.subtitle;
    final trailing = this.trailing;
    final onTap = this.onTap;
    final row = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyStrong.copyWith(
                    color: titleColor ?? colors.textPrimary,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing,
          ],
        ],
      ),
    );
    return onTap == null
        ? row
        : Semantics(
            button: true,
            child: InkWell(onTap: onTap, child: row),
          );
  }
}
