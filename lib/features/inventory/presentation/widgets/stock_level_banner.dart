import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/grouped_amount_formatter.dart';
import '../../../catalog/domain/entities/product.dart';

/// Bandeau de la fiche produit : l'état du stock à gauche, la quantité en
/// grand à droite. Seulement pour un produit au stock suivi.
class StockLevelBanner extends StatelessWidget {
  /// Crée le bandeau de [product].
  const StockLevelBanner({required this.product, super.key});

  /// Produit affiché.
  final Product product;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stock = product.currentStock ?? 0;
    final minStock = product.minStock;
    final (label, accent, background) = switch (product.stockLevel) {
      _ when stock < 0 => (
        'Stock négatif',
        colors.onErrorSubtle,
        colors.errorSubtle,
      ),
      StockLevel.outOfStock => (
        'Rupture',
        colors.onErrorSubtle,
        colors.errorSubtle,
      ),
      StockLevel.low => ('Stock bas', colors.warning, colors.warningSubtle),
      _ => ('Disponible', colors.textPrimary, colors.surfaceSunken),
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        // Texte agrandi : la quantité passe dessous, entière.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: AppTypography.label.copyWith(color: accent)),
                if (minStock != null)
                  Text(
                    'Alerte à $minStock',
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
              ],
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: stock < 0 ? '−${stock.abs()}' : groupAmount('$stock'),
                    semanticsLabel: '$stock',
                    style: AppTypography.figureHero,
                  ),
                  const TextSpan(text: ' en stock', style: AppTypography.label),
                ],
              ),
              style: TextStyle(color: colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
