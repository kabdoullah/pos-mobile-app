import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../providers/sale_catalog_layout_provider.dart';

/// Grille ou liste : deux touches accolées, sans relief.
class SaleLayoutToggle extends StatelessWidget {
  /// Crée le choix.
  const SaleLayoutToggle({
    required this.layout,
    required this.onChanged,
    super.key,
  });

  /// Affichage actuel.
  final SaleCatalogLayout layout;

  /// Appelé avec l'affichage touché.
  final ValueChanged<SaleCatalogLayout> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _side(
        context,
        SaleCatalogLayout.grid,
        'Afficher en grille',
        AppIcons.squaresFour,
        const BorderRadius.horizontal(
          left: Radius.circular(AppSpacing.radiusKey),
        ),
      ),
      _side(
        context,
        SaleCatalogLayout.list,
        'Afficher en liste',
        AppIcons.listBullets,
        const BorderRadius.horizontal(
          right: Radius.circular(AppSpacing.radiusKey),
        ),
      ),
    ],
  );

  Widget _side(
    BuildContext context,
    SaleCatalogLayout value,
    String label,
    IconData icon,
    BorderRadius radius,
  ) {
    final colors = AppColors.of(context);
    final isSelected = value == layout;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? colors.actionSubtle : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: isSelected ? colors.selectedBorder : colors.keyBorder,
              width: isSelected ? 2 : 1.5,
            ),
          ),
          child: InkWell(
            onTap: () => onChanged(value),
            borderRadius: radius,
            child: SizedBox(
              width: 46,
              height: AppSpacing.minTapTarget,
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? colors.textPrimary : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
