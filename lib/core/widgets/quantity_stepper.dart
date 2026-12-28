import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';
import 'key_surface.dart';

/// Sélecteur de quantité : une touche −, la valeur, une touche +. La valeur
/// s'anime à chaque changement. Avec [onValueTap], toucher le chiffre ouvre la
/// saisie détaillée (feuille de quantité).
class QuantityStepper extends StatelessWidget {
  /// Crée un sélecteur de quantité. Un callback `null` désactive le bouton.
  const QuantityStepper({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
    this.large = false,
    this.field,
    this.removeTooltip,
    this.onValueTap,
    this.valueWidth,
    this.highlightColor,
    super.key,
  });

  /// Quantité affichée.
  final int quantity;

  /// Diminue la quantité.
  final VoidCallback? onDecrease;

  /// Augmente la quantité.
  final VoidCallback? onIncrease;

  /// Variante agrandie, sur toute la largeur (feuille de quantité).
  final bool large;

  /// Champ de saisie affiché à la place de la valeur (quantité tapée au
  /// clavier) ; `null` = valeur en lecture seule.
  final Widget? field;

  /// Infobulle de retrait : à 1, « − » devient une corbeille (ex. ligne de
  /// panier) ; `null` = « − » reste « Diminuer ».
  final String? removeTooltip;

  /// Toucher la valeur (saisie détaillée) ; `null` = valeur non interactive.
  final VoidCallback? onValueTap;

  /// Largeur de la valeur ; par défaut 34. Plus large pour un [field] qui
  /// accepte plusieurs chiffres (billetterie). Sans effet en [large].
  final double? valueWidth;

  /// Cadre de 2 de cette couleur autour de la valeur (saisie en cours,
  /// avertissement) ; `null` = contour habituel.
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final removes = removeTooltip != null && quantity <= 1;
    final value = _value(context);
    return Row(
      mainAxisSize: large ? MainAxisSize.max : MainAxisSize.min,
      children: [
        _StepKey(
          icon: removes ? AppIcons.trash : AppIcons.minus,
          tooltip: removes ? removeTooltip! : 'Diminuer',
          onPressed: onDecrease,
          large: large,
        ),
        if (large) ...[
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: value),
          const SizedBox(width: AppSpacing.sm),
        ] else
          value,
        _StepKey(
          icon: AppIcons.plus,
          tooltip: 'Augmenter',
          onPressed: onIncrease,
          large: large,
        ),
      ],
    );
  }

  Widget _value(BuildContext context) {
    final colors = AppColors.of(context);
    final field = this.field;
    final onTap = field == null ? onValueTap : null;
    final highlight = highlightColor;
    final content =
        field ??
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppAnimations.quick),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Text(
            '$quantity',
            key: ValueKey(quantity),
            maxLines: 1,
            textAlign: TextAlign.center,
            style:
                (large ? AppTypography.figureInput : AppTypography.figureSmall)
                    .copyWith(
                      color: colors.textPrimary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
          ),
        );
    // Une valeur saisissable garde un contour de champ.
    final isFramed = large || field != null || highlight != null;
    final box = Container(
      width: large ? null : valueWidth ?? 34,
      constraints: BoxConstraints(
        minHeight: large ? _largeHeight : AppSpacing.minTapTarget,
      ),
      margin: isFramed && !large
          ? const EdgeInsets.symmetric(horizontal: AppSpacing.xs)
          : null,
      alignment: large ? Alignment.center : null,
      decoration: isFramed
          ? BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(
                large ? AppSpacing.radiusKey : AppSpacing.radiusFilter,
              ),
              border: Border.all(
                color:
                    highlight ??
                    (large ? colors.textPrimary : colors.borderStrong),
                width: large || highlight != null ? 2 : 1.5,
              ),
            )
          : null,
      child: large
          ? content
          : Center(
              widthFactor: 1,
              heightFactor: 1,
              child: field == null
                  ? FittedBox(fit: BoxFit.scaleDown, child: content)
                  : content,
            ),
    );
    if (onTap == null) return box;
    return Semantics(
      button: true,
      label: 'Modifier la quantité',
      child: InkWell(onTap: onTap, child: box),
    );
  }
}

const double _largeHeight = 64;

class _StepKey extends StatelessWidget {
  const _StepKey({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.large,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final onPressed = this.onPressed;
    return Tooltip(
      message: tooltip,
      child: KeySurface(
        edge: large ? 4 : 3,
        radius: large ? AppSpacing.radiusKey : AppSpacing.radiusFilter,
        minHeight: large ? _largeHeight : AppSpacing.minTapTarget,
        minWidth: large ? 76 : AppSpacing.minTapTarget,
        onTap: onPressed == null
            ? null
            : () {
                unawaited(HapticFeedback.selectionClick());
                onPressed();
              },
        child: Icon(
          icon,
          size: large ? 24 : 20,
          color: onPressed == null ? colors.textSecondary : colors.textPrimary,
        ),
      ),
    );
  }
}
