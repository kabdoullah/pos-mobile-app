import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Icône cacao dans un carré gris, en tête d'une ligne. Décorative : le texte
/// de la ligne dit déjà tout.
class IconTile extends StatelessWidget {
  /// Crée la tuile.
  const IconTile(this.icon, {super.key});

  /// Icône.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colors.surfaceSunken,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        child: Icon(icon, size: 22, color: colors.selectedBorder),
      ),
    );
  }
}
