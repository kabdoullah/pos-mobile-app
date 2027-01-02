import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';
import 'icon_tile.dart';
import 'loading_indicator.dart';

/// Ligne d'une liste : une tuile, un titre, une précision, et à droite un
/// chiffre ou un bouton. Filet dessous.
class IconRow extends StatelessWidget {
  /// Crée la ligne.
  const IconRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.subtitleSpan,
    this.subtitleMaxLines,
    this.trailing,
    this.titleColor,
    this.minHeight = AppSpacing.rowHeight,
    this.isStacked = false,
    this.hasDivider = true,
    this.onTap,
    super.key,
  });

  /// Tuile ou vignette, à gauche.
  final Widget leading;

  /// Titre.
  final String title;

  /// Précision sous le titre.
  final String? subtitle;

  /// Précision mise en forme (un mot en couleur), à la place de [subtitle].
  final InlineSpan? subtitleSpan;

  /// Coupe la précision au-delà de ce nombre de lignes ; `null` = entière.
  final int? subtitleMaxLines;

  /// Contenu à droite.
  final Widget? trailing;

  /// Couleur du titre (action destructive).
  final Color? titleColor;

  /// Hauteur minimale.
  final double minHeight;

  /// Place [trailing] sous le texte (texte agrandi).
  final bool isStacked;

  /// Trait sous la ligne ; faux pour une ligne seule.
  final bool hasDivider;

  /// Action de la ligne ; `null` = ligne à lire.
  final VoidCallback? onTap;

  static TextSpan? _span(String? text) =>
      text == null ? null : TextSpan(text: text);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final trailing = this.trailing;
    final onTap = this.onTap;
    final row = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: hasDivider
            ? Border(bottom: BorderSide(color: colors.border))
            : null,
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
                if (subtitleSpan ?? _span(subtitle) case final span?)
                  Text.rich(
                    span,
                    maxLines: subtitleMaxLines,
                    overflow: subtitleMaxLines == null
                        ? null
                        : TextOverflow.ellipsis,
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                if (isStacked) ?trailing,
              ],
            ),
          ),
          if (trailing != null && !isStacked) ...[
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

/// Ligne qui ouvre un écran : une icône, un titre et un chevron.
class LinkRow extends StatelessWidget {
  /// Crée la ligne.
  const LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isLoading = false,
    super.key,
  });

  /// Icône de la tuile.
  final IconData icon;

  /// Titre.
  final String title;

  /// Précision sous le titre.
  final String? subtitle;

  /// Remplace le chevron par un indicateur pendant une écriture.
  final bool isLoading;

  /// Ouvre l'écran.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconRow(
    leading: IconTile(icon),
    title: title,
    subtitle: subtitle,
    minHeight: 62,
    trailing: isLoading ? const AppLoadingIndicator.small() : const RowCaret(),
    onTap: onTap,
  );
}

/// Chevron à droite d'une ligne qui ouvre un écran.
class RowCaret extends StatelessWidget {
  /// Crée le chevron.
  const RowCaret({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Icon(
      AppIcons.caretRight,
      size: 18,
      color: AppColors.of(context).textSecondary,
    ),
  );
}
