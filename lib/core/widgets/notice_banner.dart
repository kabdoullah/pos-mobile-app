import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';
import 'status_indicator.dart';

/// Bandeau de message dans une page : une icône, un titre et une suite.
///
/// La couleur n'est jamais seule : l'icône et les mots portent aussi le sens.
class NoticeBanner extends StatelessWidget {
  /// Crée un bandeau.
  const NoticeBanner({
    this.message,
    this.title,
    this.tone = StatusTone.neutral,
    this.icon,
    this.child,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    super.key,
  }) : assert(title != null || message != null, 'Titre ou message requis.');

  /// Titre court : ce qui se passe.
  final String? title;

  /// Suite : ce que cela change, ou quoi faire.
  final String? message;

  /// Ton : fixe le fond, la couleur du titre et l'icône par défaut.
  final StatusTone tone;

  /// Icône ; par défaut, celle du ton.
  final IconData? icon;

  /// Contenu sous le texte (bouton, champ de correction).
  final Widget? child;

  /// Lien sous le texte, aligné avec lui (« Réessayer »).
  final String? actionLabel;

  /// Icône du lien.
  final IconData? actionIcon;

  /// Action du lien.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, accent, defaultIcon) = switch (tone) {
      StatusTone.success => (
        colors.successSubtle,
        colors.success,
        AppIcons.check,
      ),
      StatusTone.warning => (
        colors.warningSubtle,
        colors.warning,
        AppIcons.warning,
      ),
      StatusTone.error => (
        colors.errorSubtle,
        colors.onErrorSubtle,
        AppIcons.warning,
      ),
      StatusTone.neutral => (
        colors.surfaceSunken,
        colors.textPrimary,
        AppIcons.info,
      ),
    };
    final title = this.title;
    final message = this.message;
    final child = this.child;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: AppSpacing.s12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(icon ?? defaultIcon, size: 22, color: accent),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Text(
                          title,
                          style: AppTypography.weight(
                            AppTypography.label,
                            800,
                          ).copyWith(color: accent),
                        ),
                      if (message != null)
                        Text(
                          message,
                          style: AppTypography.metaRegular.copyWith(
                            color: colors.textPrimary,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      if (actionLabel case final label?)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            alignment: Alignment.centerLeft,
                          ),
                          onPressed: onAction,
                          icon: actionIcon == null ? null : Icon(actionIcon),
                          label: Text(label),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (child != null) ...[
              const SizedBox(height: AppSpacing.s12),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
