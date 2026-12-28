import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Icône cacao dans un carré gris, en tête d'une ligne. Décorative : le texte
/// de la ligne dit déjà tout.
class IconTile extends StatelessWidget {
  /// Crée la tuile.
  const IconTile(
    this.icon, {
    this.size = 40,
    this.color,
    this.background,
    super.key,
  });

  /// Icône.
  final IconData icon;

  /// Côté du carré.
  final double size;

  /// Couleur de l'icône ; cacao par défaut.
  final Color? color;

  /// Fond ; gris par défaut.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background ?? colors.surfaceSunken,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        child: Icon(icon, size: 22, color: color ?? colors.selectedBorder),
      ),
    );
  }
}
