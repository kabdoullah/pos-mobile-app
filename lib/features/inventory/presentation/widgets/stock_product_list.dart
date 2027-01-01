import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/providers/category_providers.dart';
import '../providers/inventory_providers.dart';
import 'stock_adjustment_sheet.dart';
import 'stock_product_tile.dart';
import 'stock_summary_header.dart';

/// Valeur du filtre « Catégorie » (ouvre le choix, n'est jamais actif).
const _categoryFilter = 'category';

/// Contenu de l'onglet Stock : valeur du stock, recherche, filtres et
/// produits.
class StockProductList extends ConsumerWidget {
  /// Crée la liste.
  const StockProductList({
    required this.products,
    required this.filter,
    required this.query,
    required this.categoryId,
    required this.selectedId,
    required this.hasPanel,
    required this.isCompact,
    required this.margin,
    required this.searchController,
    required this.searchFocus,
    required this.onQueryChanged,
    required this.onFilterChanged,
    required this.onPickCategory,
    required this.onScan,
    required this.onOpen,
    super.key,
  });

  /// Tous les produits de la boutique.
  final List<Product> products;

  /// Filtre actif.
  final StockFilter filter;

  /// Recherche en cours.
  final String query;

  /// Catégorie filtrée ; `null` = toutes.
  final String? categoryId;

  /// Produit dont la fiche est affichée à côté ; `null` = aucun.
  final String? selectedId;

  /// Une fiche est affichée à côté : elle porte « Ajuster le stock ».
  final bool hasPanel;

  /// Téléphone en paysage : les filtres d'abord, sans la valeur du stock.
  final bool isCompact;

  /// Marge à gauche et à droite.
  final double margin;

  /// Contrôleur de la recherche.
  final TextEditingController searchController;

  /// Focus de la recherche.
  final FocusNode searchFocus;

  /// Appelé à chaque modification de la recherche.
  final ValueChanged<String> onQueryChanged;

  /// Change le filtre.
  final ValueChanged<StockFilter> onFilterChanged;

  /// Ouvre le choix d'une catégorie.
  final VoidCallback onPickCategory;

  /// Ouvre le scanner.
  final VoidCallback onScan;

  /// Ouvre un produit.
  final ValueChanged<Product> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(stockSummaryProvider).value;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final categoryNames = {for (final c in categories) c.id: c.name};
    final canAdjust =
        !hasPanel &&
        ref.watch(permissionsProvider).can(AppPermission.stockAdjust);
    // Catégorie supprimée entre-temps : le filtre retombe sur « Toutes ».
    final activeCategory = categoryNames[categoryId];
    final visible = filterStockProducts(
      products,
      filter: filter,
      query: query,
      categoryId: activeCategory == null ? null : categoryId,
      alertsFirst: true,
    );
    // Un produit sans suivi de stock n'a pas de touche « Ajuster ».
    final firstTracked = visible.indexWhere((p) => p.currentStock != null);
    String counted(String label, int? count) =>
        count == null ? label : '$label $count';

    final search = Padding(
      padding: EdgeInsets.symmetric(horizontal: margin),
      child: ProductSearchBar(
        controller: searchController,
        focusNode: searchFocus,
        onChanged: onQueryChanged,
        onScan: onScan,
        isCompact: isCompact,
      ),
    );
    final filters = FilterKeys<String>(
      margin: margin,
      filters: [
        (value: StockFilter.all.name, label: 'Tous'),
        (
          value: StockFilter.lowStock.name,
          label: counted('Stock bas', summary?.lowStockCount),
        ),
        (
          value: StockFilter.outOfStock.name,
          label: counted('Ruptures', summary?.outOfStockCount),
        ),
        if (categories.isNotEmpty)
          (
            value: _categoryFilter,
            label: activeCategory == null
                ? 'Catégorie'
                : 'Catégorie : $activeCategory',
          ),
      ],
      selected: filter.name,
      onSelected: (value) => value == _categoryFilter
          ? onPickCategory()
          : onFilterChanged(StockFilter.values.byName(value)),
    );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverList.list(
          children: [
            if (isCompact) ...[
              filters,
              const SizedBox(height: AppSpacing.xs),
              search,
            ] else ...[
              if (summary != null && (visible.isNotEmpty || query.isNotEmpty))
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: margin),
                  child: StockSummaryHeader(summary: summary),
                ),
              const SizedBox(height: AppSpacing.sm),
              search,
              const SizedBox(height: AppSpacing.xs),
              filters,
            ],
            const SizedBox(height: AppSpacing.xs),
          ],
        ),
        if (visible.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: query.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'Aucun produit ne correspond à « $query ».',
                      textAlign: TextAlign.center,
                      style: AppTypography.body.copyWith(
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                  )
                : _EmptyFilter(
                    filter: filter,
                    // La catégorie seule vide la liste : c'est elle qu'on
                    // change.
                    onShowAll: filter == StockFilter.all
                        ? onPickCategory
                        : () => onFilterChanged(StockFilter.all),
                  ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: margin - StockProductTile.overhang,
            ),
            sliver: SliverList.builder(
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final product = visible[index];
                return StockProductTile(
                  isTourTarget: index == firstTracked,
                  key: ValueKey(product.id),
                  product: product,
                  categoryName: categoryNames[product.categoryId],
                  isSelected: product.id == selectedId,
                  onTap: () => onOpen(product),
                  onAdjust: canAdjust && product.currentStock != null
                      ? () => showStockAdjustmentSheet(context, product.id)
                      : null,
                );
              },
            ),
          ),
        // Sans touche fixée en bas, la dernière ligne s'arrête au-dessus de la
        // barre d'onglets de l'iPhone.
        SliverToBoxAdapter(
          child: SizedBox(
            height: AppSpacing.md + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}

/// Filtre sans résultat : une bonne nouvelle, dite comme telle.
class _EmptyFilter extends StatelessWidget {
  const _EmptyFilter({required this.filter, required this.onShowAll});

  final StockFilter filter;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final (title, message, action) = switch (filter) {
      StockFilter.outOfStock => (
        'Aucun produit en rupture',
        'Tous vos produits sont disponibles à la vente.',
        'Voir tous les produits',
      ),
      StockFilter.lowStock => (
        'Aucun stock bas',
        'Les produits en rupture sont dans « Ruptures ».',
        'Voir tous les produits',
      ),
      StockFilter.all => (
        'Aucun produit ici',
        'Cette catégorie est vide pour l’instant.',
        'Changer de catégorie',
      ),
    };
    return EmptyState(
      icon: filter == StockFilter.all ? AppIcons.tag : AppIcons.check,
      title: title,
      message: message,
      moreActions: [SecondaryButton(label: action, onPressed: onShowAll)],
    );
  }
}
