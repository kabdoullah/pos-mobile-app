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
    this.largeHeight = 64,
    this.expand = false,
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

  /// Hauteur en [large] ; les touches sont un peu plus larges que hautes.
  final double largeHeight;

  /// Écarte − et + jusqu'aux bords de la place reçue (tuile produit).
  final bool expand;

  /// Champ de saisie affiché à la place de la valeur (quantité tapée au
  /// clavier) ; `null` = valeur en lecture seule.
  final Widget? field;

  /// Infobulle de « − » quand il retire la ligne, à 1 ; `null` = « Diminuer ».
  /// L'icône reste « − », comme sur les maquettes.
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
      mainAxisSize: large || expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _StepKey(
          icon: AppIcons.minus,
          tooltip: removes ? removeTooltip! : 'Diminuer',
          onPressed: onDecrease,
          largeHeight: large ? largeHeight : null,
        ),
        if (large) ...[
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: value),
          const SizedBox(width: AppSpacing.sm),
        ] else if (expand)
          Flexible(child: value)
        else
          value,
        _StepKey(
          icon: AppIcons.plus,
          tooltip: 'Augmenter',
          onPressed: onIncrease,
          largeHeight: large ? largeHeight : null,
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
        minHeight: large ? largeHeight : AppSpacing.minTapTarget,
        // Le chiffre rétrécit au lieu de grandir la ligne.
        maxHeight: large || field != null
            ? double.infinity
            : AppSpacing.minTapTarget,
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

class _StepKey extends StatelessWidget {
  const _StepKey({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.largeHeight,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Hauteur d'une touche agrandie ; `null` = touche de 44.
  final double? largeHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final largeHeight = this.largeHeight;
    final large = largeHeight != null;
    final onPressed = this.onPressed;
    return Tooltip(
      message: tooltip,
      child: KeySurface(
        edge: large ? 4 : 3,
        radius: large ? AppSpacing.radiusKey : AppSpacing.radiusFilter,
        minHeight: largeHeight ?? AppSpacing.minTapTarget,
        minWidth: large ? largeHeight + 12 : AppSpacing.minTapTarget,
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
