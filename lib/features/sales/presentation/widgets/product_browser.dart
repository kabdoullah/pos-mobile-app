import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../providers/sale_catalog_layout_provider.dart';
import 'sale_catalog_view.dart';

/// Catalogue de l'écran Vendre : chargement, catalogue vide, erreur, ou les
/// produits en grille ou en liste ([SaleCatalogView]).
///
/// Ne connaît ni le panier ni les règles de stock : les contrôles d'ajout
/// (stock restant, message « Stock insuffisant ») restent dans la page.
/// [cartQuantities] ne sert qu'à l'affichage.
class ProductBrowser extends StatelessWidget {
  /// Crée le catalogue de l'écran Vendre.
  const ProductBrowser({
    required this.products,
    required this.onAdd,
    required this.onDecrease,
    required this.onEditQuantity,
    required this.onRetry,
    this.onAddProduct,
    this.onScan,
    this.categoryId,
    this.cartQuantities = const {},
    this.layout = SaleCatalogLayout.grid,
    this.margin = AppSpacing.md,
    super.key,
  });

  /// Affichage choisi : tuiles ou lignes.
  final SaleCatalogLayout layout;

  /// Produits du catalogue local (flux drift).
  final AsyncValue<List<Product>> products;

  /// Ajoute une unité du produit (toucher le produit).
  final ValueChanged<Product> onAdd;

  /// Retire une unité du produit.
  final ValueChanged<Product> onDecrease;

  /// Ouvre la saisie détaillée de la quantité.
  final ValueChanged<Product> onEditQuantity;

  /// Relance le chargement après une erreur.
  final VoidCallback onRetry;

  /// Ouvre le formulaire de création de produit (catalogue vide) ; `null` pour
  /// qui n'en a pas le droit.
  final VoidCallback? onAddProduct;

  /// Ouvre le scanner (catalogue vide), pour créer un produit par son code.
  final VoidCallback? onScan;

  /// Catégorie filtrée ; `null` = tous les produits.
  final String? categoryId;

  /// Quantité déjà au panier, par id de produit.
  final Map<String, int> cartQuantities;

  /// Marge à gauche et à droite.
  final double margin;

  @override
  Widget build(BuildContext context) {
    // Des produits déjà chargés restent affichés malgré une erreur ultérieure :
    // la caisse ne se bloque pas.
    if (products.hasValue) {
      final all = products.requireValue;
      if (all.isEmpty) return _empty();
      final list = filterStockProducts(
        all,
        filter: StockFilter.all,
        categoryId: categoryId,
      );
      if (list.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            'Aucun produit dans cette catégorie.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        );
      }
      return SaleCatalogView(
        // Une autre catégorie se lit depuis le début.
        key: ValueKey(categoryId),
        products: list,
        cartQuantities: cartQuantities,
        layout: layout,
        margin: margin,
        onAdd: onAdd,
        onDecrease: onDecrease,
        onEditQuantity: onEditQuantity,
      );
    }
    if (products.hasError) {
      return EmptyState(
        icon: AppIcons.warning,
        title: 'Impossible de charger les produits',
        message: 'Vérifiez votre appareil puis réessayez.',
        actionLabel: 'Réessayer',
        onAction: onRetry,
      );
    }
    return _Skeleton(layout: layout, margin: margin);
  }

  Widget _empty() {
    final canAdd = onAddProduct != null;
    return EmptyState(
      goods: const [Goods.sack, Goods.bottle, Goods.soap],
      title: 'Aucun produit pour l’instant',
      message: canAdd
          ? 'Ajoutez vos produits une fois ; ensuite, un toucher suffit pour '
                'vendre.'
          : 'Le catalogue de la boutique est vide.',
      actionLabel: canAdd ? 'Créer un produit' : null,
      actionIcon: AppIcons.plus,
      onAction: onAddProduct,
      moreActions: [
        if (canAdd && onScan != null)
          SecondaryButton(
            label: 'Scanner un code-barres',
            icon: AppIcons.barcode,
            onPressed: onScan,
          ),
      ],
    );
  }
}

/// Place des produits pendant la lecture du catalogue.
class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.layout, required this.margin});

  final SaleCatalogLayout layout;
  final double margin;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isGrid = layout == SaleCatalogLayout.grid;
      final columns = isGrid ? (constraints.maxWidth / 166).floor() : 1;
      final height = isGrid ? 132.0 : 56.0;
      return GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(margin, 6, margin, 0),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns.clamp(isGrid ? 2 : 1, 6),
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisExtent: height,
        ),
        itemCount: 12,
        itemBuilder: (_, _) =>
            SkeletonBox(height: height, radius: AppSpacing.radiusKey),
      );
    },
  );
}
