import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../providers/home_providers.dart';

/// Nombre de produits en alerte affichés sur l'accueil.
const _previewCount = 3;

/// « Alertes de stock » : les produits les plus urgents (ruptures d'abord),
/// chacun ouvre sa fiche. Sans alerte, la section n'apparaît pas.
class LowStockSection extends ConsumerWidget {
  /// Crée la section ; [onSeeStock] ouvre l'onglet Stock.
  const LowStockSection({required this.onSeeStock, super.key});

  /// Ouvre l'onglet Stock.
  final VoidCallback onSeeStock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Alerte secondaire : rien pendant le chargement ni en cas d'erreur.
    final products = ref.watch(homeLowStockProvider).value;
    if (products == null || products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Alertes de stock',
          actionLabel: 'Voir tout',
          onAction: onSeeStock,
        ),
        for (final (index, product)
            in products.take(_previewCount).indexed) ...[
          if (index > 0) const Divider(height: 1),
          _LowStockRow(product: product),
        ],
      ],
    );
  }
}

/// Vignette et nom ; à droite, « Rupture » ou ce qu'il reste.
class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final out = product.stockLevel == StockLevel.outOfStock;
    final stock = product.currentStock ?? 0;
    final level = Text(
      out
          ? 'Rupture'
          : stock == 1
          ? '1 restant'
          : '$stock restants',
      style: AppTypography.weight(AppTypography.meta, 700).copyWith(
        color: out ? colors.error : colors.warning,
        fontFeatures: AppTypography.tabularFigures,
      ),
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.push(
          Routes.productDetail.replaceFirst(':id', product.id),
          extra: 'Accueil',
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                ProductThumbnail(product: product, size: 40),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyStrong,
                      ),
                      if (context.hasLargeText) level,
                    ],
                  ),
                ),
                if (!context.hasLargeText) ...[
                  const SizedBox(width: AppSpacing.sm),
                  level,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
