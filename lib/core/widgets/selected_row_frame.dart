import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Cadre d'une ligne de liste dont le contenu s'affiche à côté (tablette) : or
/// pâle cerclé de cacao, qui déborde un peu de la colonne. Sans choix, la ligne
/// garde exactement la même place.
class SelectedRowFrame extends StatelessWidget {
  /// Crée le cadre autour de [child].
  const SelectedRowFrame({
    required this.margin,
    required this.child,
    this.isSelected = false,
    super.key,
  });

  /// Marge à gauche et à droite de la liste.
  final double margin;

  /// Contenu affiché à côté.
  final bool isSelected;

  /// La ligne.
  final Widget child;

  /// Débord du cadre, de chaque côté.
  static const double _overhang = 10;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpacing.radiusKey);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin - _overhang),
      child: Semantics(
        selected: isSelected ? true : null,
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? colors.actionSubtle : null,
            borderRadius: radius,
          ),
          // Par-dessus la ligne : son séparateur ne mange pas le trait du bas.
          foregroundDecoration: isSelected
              ? BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: colors.selectedBorder, width: 2),
                )
              : null,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _overhang),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
