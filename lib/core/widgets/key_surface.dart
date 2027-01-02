import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/key_decoration.dart';

/// Rôle d'une touche.
enum KeyTone {
  /// Action principale de l'écran : cacao.
  primary,

  /// Action secondaire, choix, − et +.
  neutral,

  /// Action destructive : cerclée de rouge.
  danger,
}

/// Touche de l'app : la surface commune aux boutons, aux choix, aux filtres et
/// aux touches − et +.
///
/// Dessine le relief et ses états (repos, appui, choisie, inactive). À l'appui,
/// le contenu descend de la moitié du bord ; la taille de la touche ne change
/// pas. La hauteur suit le contenu au-delà de [minHeight], pour les textes
/// agrandis.
class KeySurface extends StatefulWidget {
  /// Crée une touche ; [onTap] nul = inactive.
  const KeySurface({
    required this.child,
    required this.onTap,
    this.tone = KeyTone.neutral,
    this.isSelected,
    this.edge = 4,
    this.radius = AppSpacing.radiusKey,
    this.minHeight = AppSpacing.minTapTarget,
    this.minWidth = 0,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// Contenu, centré.
  final Widget child;

  /// Action ; `null` = touche inactive.
  final VoidCallback? onTap;

  /// Rôle de la touche.
  final KeyTone tone;

  /// Choisie ou non ; `null` pour une touche qui n'est pas un choix.
  final bool? isSelected;

  /// Hauteur du bord inférieur : 4, 3 (− et +) ou 0 (filtre).
  final double edge;

  /// Rayon des coins.
  final double radius;

  /// Hauteur minimale, bord compris.
  final double minHeight;

  /// Largeur minimale.
  final double minWidth;

  /// Marge intérieure, sans le bord inférieur.
  final EdgeInsets padding;

  @override
  State<KeySurface> createState() => _KeySurfaceState();
}

class _KeySurfaceState extends State<KeySurface> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    final isEnabled = onTap != null;
    final isPressed = _isPressed && isEnabled;
    final isSelected = widget.isSelected ?? false;
    final half = widget.edge / 2;
    final duration = AppMotion.of(context, AppAnimations.press);
    final decoration = KeyDecoration.of(
      context,
      state: !isEnabled
          ? KeyState.disabled
          : isSelected
          ? KeyState.selected
          : isPressed
          ? KeyState.pressed
          : KeyState.rest,
      primary: widget.tone == KeyTone.primary,
      danger: widget.tone == KeyTone.danger,
      edge: isSelected && isPressed ? half : widget.edge,
      radius: widget.radius,
    );
    return Semantics(
      button: true,
      enabled: isEnabled,
      selected: widget.isSelected,
      child: AnimatedContainer(
        duration: duration,
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            onHighlightChanged: (value) => setState(() => _isPressed = value),
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            // Clavier et tablette : la touche visée reste repérable.
            focusColor: AppColors.of(
              context,
            ).textPrimary.withValues(alpha: 0.16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.minHeight,
                minWidth: widget.minWidth,
              ),
              child: AnimatedPadding(
                duration: duration,
                padding:
                    widget.padding +
                    (isPressed
                        ? EdgeInsets.symmetric(vertical: half)
                        : EdgeInsets.only(bottom: widget.edge)),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
