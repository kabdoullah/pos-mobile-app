import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Action fixée en bas d'une page ou d'un panneau, sous un filet.
///
/// Le fond descend sous la barre du système, pas le contenu.
class BottomActionBar extends StatelessWidget {
  /// Crée la barre.
  const BottomActionBar({
    required this.child,
    this.margin = AppSpacing.md,
    super.key,
  });

  /// Bouton, ou rangée de boutons.
  final Widget child;

  /// Marge à gauche et à droite ; 20 dans un panneau de tablette, où la barre
  /// est aussi un peu plus haute.
  final double margin;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: margin,
            vertical: margin > AppSpacing.md ? 14 : 10,
          ),
          child: child,
        ),
      ),
    );
  }
}
