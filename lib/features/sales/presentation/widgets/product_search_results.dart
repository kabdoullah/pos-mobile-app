import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../providers/cart_provider.dart';
import '../providers/sale_catalog_layout_provider.dart';
import '../providers/sales_providers.dart';
import 'sale_catalog_view.dart';

/// Résultats de recherche de l'écran Vendre, affichés à la place du catalogue
/// pendant la saisie. Mêmes tuiles, ou mêmes lignes, que le catalogue.
class ProductSearchResults extends ConsumerWidget {
  /// Crée les résultats pour [query].
  const ProductSearchResults({
    required this.query,
    required this.onAdd,
    required this.onDecrease,
    required this.onEditQuantity,
    required this.onScan,
    required this.onClear,
    this.onCreate,
    this.layout = SaleCatalogLayout.grid,
    this.margin = AppSpacing.md,
    super.key,
  });

  /// Affichage choisi : tuiles ou lignes.
  final SaleCatalogLayout layout;

  /// Texte recherché (nom ou code-barres).
  final String query;

  /// Ajoute une unité du produit.
  final ValueChanged<Product> onAdd;

  /// Retire une unité du produit.
  final ValueChanged<Product> onDecrease;

  /// Ouvre la saisie détaillée de la quantité.
  final ValueChanged<Product> onEditQuantity;

  /// Ouvre le scanner quand aucun produit ne correspond.
  final VoidCallback onScan;

  /// Efface la recherche.
  final VoidCallback onClear;

  /// Crée un produit à partir de [query] ; `null` pour qui n'en a pas le
  /// droit.
  final VoidCallback? onCreate;

  /// Marge à gauche et à droite.
  final double margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inCart = {
      for (final item in ref.watch(cartProvider).items)
        item.productId: item.quantity,
    };

    return ref
        .watch(saleProductSearchProvider(query))
        .when(
          loading: () => const Center(child: AppLoadingIndicator()),
          error: (_, _) => const EmptyState(
            icon: AppIcons.warning,
            title: 'Recherche impossible',
            message: 'Réessayez dans un instant',
          ),
          data: (products) => products.isEmpty
              ? _nothingFound()
              : SaleCatalogView(
                  key: ValueKey(query),
                  products: products,
                  cartQuantities: inCart,
                  layout: layout,
                  margin: margin,
                  onAdd: onAdd,
                  onDecrease: onDecrease,
                  onEditQuantity: onEditQuantity,
                ),
        );
  }

  Widget _nothingFound() => onCreate == null
      ? EmptyState(
          icon: AppIcons.magnifyingGlass,
          title: 'Aucun produit trouvé',
          message:
              'Vérifiez le nom ou scannez le code-barres. Seul un gérant ou le '
              'propriétaire peut ajouter un produit.',
          moreActions: [
            SecondaryButton(label: 'Effacer la recherche', onPressed: onClear),
          ],
        )
      : EmptyState(
          icon: AppIcons.magnifyingGlass,
          title: 'Aucun produit trouvé',
          message: 'Essayez un autre nom ou un autre code-barres.',
          moreActions: [
            SecondaryButton(
              height: 56,
              label: 'Créer « $query »',
              icon: AppIcons.plus,
              onPressed: onCreate,
            ),
            SecondaryButton(
              height: 56,
              label: 'Scanner un code-barres',
              icon: AppIcons.barcode,
              onPressed: onScan,
            ),
          ],
        );
}
