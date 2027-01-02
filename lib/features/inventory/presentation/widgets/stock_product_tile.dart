import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/utils/grouped_amount_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';

/// Ligne d'un produit dans l'onglet Stock : nom, catégorie ou alerte, quantité
/// et « Ajuster ».
///
/// Le prix, le prix d'achat et la marge sont dans la fiche : toute la ligne y
/// mène.
class StockProductTile extends StatelessWidget {
  /// Crée la ligne.
  const StockProductTile({
    required this.product,
    required this.onTap,
    required this.onAdjust,
    this.categoryName,
    this.isSelected = false,
    this.isTourTarget = false,
    super.key,
  });

  /// Produit affiché.
  final Product product;

  /// Nom de sa catégorie ; `null` = sans catégorie.
  final String? categoryName;

  /// Ligne choisie, dont la fiche est affichée à côté (tablette).
  final bool isSelected;

  /// La visite du stock montre la touche « Ajuster » de cette ligne.
  final bool isTourTarget;

  /// Ouvre la fiche du produit.
  final VoidCallback onTap;

  /// Ouvre l'ajustement de stock ; `null` sans touche « Ajuster ».
  final VoidCallback? onAdjust;

  /// Débord de la ligne choisie autour de son contenu : la liste retire
  /// autant de sa marge.
  static const double overhang = 10;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stock = product.currentStock;
    final onAdjust = this.onAdjust;
    final (state, stateColor) = switch (product.stockLevel) {
      StockLevel.outOfStock => ('Rupture', colors.error),
      StockLevel.low => ('Stock bas', colors.warning),
      _ => (
        categoryName ?? (stock == null ? 'Stock non suivi' : 'Sans catégorie'),
        null,
      ),
    };
    final Widget? adjustKey = onAdjust == null
        ? null
        : _asTourTarget(
            Semantics(
              label: 'Ajuster le stock de ${product.name}',
              button: true,
              excludeSemantics: true,
              onTap: onAdjust,
              child: KeySurface(
                onTap: onAdjust,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                child: Text(
                  'Ajuster',
                  style: AppTypography.weight(
                    AppTypography.meta,
                    700,
                  ).copyWith(color: colors.textPrimary),
                ),
              ),
            ),
          );
    // Texte agrandi : la touche passe sous la ligne, le nom garde sa place.
    final isStacked = context.hasLargeText;
    final row = Row(
      children: [
        ProductThumbnail(product: product, size: 46),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyStrong.copyWith(
                  color: colors.textPrimary,
                  height: 1.25,
                ),
              ),
              Text(
                state,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.weight(
                  AppTypography.meta,
                  600,
                ).copyWith(color: stateColor ?? colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 30),
          child: Text(
            stock == null
                ? '—'
                : stock < 0
                ? '−${stock.abs()}'
                : groupAmount('$stock'),
            textAlign: TextAlign.end,
            semanticsLabel: stock == null
                ? 'Stock non suivi'
                : '$stock en stock',
            style: AppTypography.figureLarge.copyWith(
              color: stock != null && stock < 0
                  ? colors.error
                  : stateColor ??
                        (stock == null
                            ? colors.textSecondary
                            : colors.textPrimary),
            ),
          ),
        ),
        if (adjustKey != null && !isStacked) ...[
          const SizedBox(width: AppSpacing.s12),
          adjustKey,
        ],
      ],
    );

    return Semantics(
      button: true,
      selected: isSelected ? true : null,
      child: Container(
        decoration: isSelected
            ? BoxDecoration(
                color: colors.actionSubtle,
                borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
                border: Border.all(color: colors.selectedBorder, width: 2),
              )
            : null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: isSelected
                ? BorderRadius.circular(AppSpacing.radiusKey)
                : null,
            child: Container(
              constraints: BoxConstraints(minHeight: isSelected ? 62 : 66),
              margin: EdgeInsets.symmetric(
                horizontal: isSelected ? overhang - 2 : overhang,
              ),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: isSelected
                  ? null
                  : BoxDecoration(
                      border: Border(bottom: BorderSide(color: colors.border)),
                    ),
              child: adjustKey != null && isStacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: AppSpacing.sm,
                      children: [row, adjustKey],
                    )
                  : row,
            ),
          ),
        ),
      ),
    );
  }

  Widget _asTourTarget(Widget key) =>
      isTourTarget ? TourTarget(stop: TourStop.adjustStock, child: key) : key;
}
