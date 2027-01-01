import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'amount_display.dart';
import 'key_surface.dart';
import 'loading_indicator.dart';

/// Contenu et comportement communs à `PrimaryButton` et `SecondaryButton` :
/// touche pleine largeur, icône et libellé, état en cours, vibration légère.
///
/// Inactif et en cours partagent la même apparence, sans relief : la touche ne
/// répond plus. En cours, le rond est toujours accompagné d'un mot.
class ButtonFrame extends StatelessWidget {
  /// Crée le cadre d'un bouton.
  const ButtonFrame({
    required this.label,
    required this.onPressed,
    required this.isLoading,
    required this.tone,
    this.loadingLabel,
    this.icon,
    this.trailingIcon,
    this.height = AppSpacing.buttonHeightSm,
    this.isProminent = false,
    super.key,
  });

  /// Hauteur minimale : elle grandit si le libellé passe sur deux lignes.
  final double height;

  /// Libellé principal en grand (19) même sous [AppSpacing.buttonHeight].
  final bool isProminent;

  /// Libellé.
  final String label;

  /// Action ; `null` = inactif.
  final VoidCallback? onPressed;

  /// Action en cours : la touche ne répond plus.
  final bool isLoading;

  /// Rôle : fixe la face et la couleur du texte.
  final KeyTone tone;

  /// Libellé pendant l'action ; par défaut, [label].
  final String? loadingLabel;

  /// Icône avant le libellé.
  final IconData? icon;

  /// Icône après le libellé.
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final onPressed = isLoading ? null : this.onPressed;
    final foreground = onPressed == null
        ? colors.textSecondary
        : switch (tone) {
            KeyTone.primary => colors.onAction,
            KeyTone.neutral => colors.textPrimary,
            KeyTone.danger => colors.error,
          };
    final isTall = height >= AppSpacing.buttonHeight;
    final style = tone != KeyTone.primary
        ? AppTypography.label.copyWith(
            fontSize: isTall && tone == KeyTone.neutral ? 19 : null,
          )
        : isProminent || isTall
        ? AppTypography.actionLabel
        : AppTypography.actionLabel.copyWith(fontSize: 17);

    return SizedBox(
      width: double.infinity,
      child: KeySurface(
        tone: tone,
        minHeight: height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
        onTap: onPressed == null
            ? null
            : () {
                unawaited(HapticFeedback.lightImpact());
                onPressed();
              },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading) ...[
              AppLoadingIndicator.small(color: foreground),
              const SizedBox(width: AppSpacing.sm),
            ] else if (icon != null) ...[
              Icon(icon, color: foreground, size: 22),
              const SizedBox(width: AppSpacing.sm),
            ],
            // Libellé trop long : deux lignes plutôt qu'un mot coupé, et la
            // devise reste avec son montant.
            Flexible(
              child: Text(
                keepCurrencyWithAmount(
                  isLoading ? loadingLabel ?? label : label,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(color: foreground),
                textAlign: TextAlign.center,
              ),
            ),
            if (!isLoading && trailingIcon != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(trailingIcon, color: foreground, size: 22),
            ],
          ],
        ),
      ),
    );
  }
}
