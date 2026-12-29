import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Titre d'une section dans une page (« Alertes de stock »), avec un lien ou
/// une indication à droite.
class SectionHeader extends StatelessWidget {
  /// Crée le titre.
  const SectionHeader(
    this.title, {
    this.actionLabel,
    this.onAction,
    this.trailing,
    super.key,
  });

  /// Titre.
  final String title;

  /// Lien à droite (« Voir tout »), avec [onAction].
  final String? actionLabel;

  /// Action du lien.
  final VoidCallback? onAction;

  /// Indication à droite (« 1 sur 3 »), sans action.
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
      // Grande police : le lien passe sous le titre au lieu de le couper.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        // Une seule ligne : centrée dans la hauteur, comme sur les maquettes.
        runAlignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTypography.groupTitle.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          if (actionLabel case final label?)
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(
                  AppSpacing.minTapTarget,
                  AppSpacing.minTapTarget,
                ),
              ),
              onPressed: onAction,
              child: Text(label),
            )
          else if (trailing case final trailing?)
            Text(
              trailing,
              style: AppTypography.label.copyWith(color: colors.textPrimary),
            ),
        ],
      ),
    );
  }
}
