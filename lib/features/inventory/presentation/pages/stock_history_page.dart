import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../domain/entities/stock_movement.dart';
import '../providers/inventory_providers.dart';
import '../widgets/stock_adjustment_sheet.dart';
import '../widgets/stock_movement_tile.dart';

/// Historique paginé des mouvements de stock (journal d'audit), d'un produit
/// ou de tous les produits ([productId] `null`).
///
/// Données serveur uniquement : hors ligne, la page l'explique et propose de
/// réessayer (la règle online-only des mouvements est conservée).
class StockHistoryPage extends ConsumerWidget {
  /// Crée l'historique ; [productId] `null` = tous les produits.
  const StockHistoryPage({this.productId, super.key});

  /// Produit filtré, ou `null` pour tous les produits.
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productId = this.productId;
    final history = ref.watch(stockHistoryProvider(productId));
    final notifier = ref.read(stockHistoryProvider(productId).notifier);
    final canAdjust =
        productId != null &&
        ref.watch(permissionsProvider).can(AppPermission.stockAdjust);

    return Scaffold(
      appBar: PageAppBar(
        title: productId == null
            ? 'Mouvements de stock'
            : 'Historique du stock',
        actions: [
          if (canAdjust)
            TextButton(
              onPressed: () => showStockAdjustmentSheet(context, productId),
              child: const Text('Ajuster'),
            ),
        ],
      ),
      body: ContentWidth(
        child: RefreshIndicator(
          onRefresh: notifier.refresh,
          child: history.when(
            loading: () => ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [for (var i = 0; i < 6; i++) const _MovementSkeleton()],
            ),
            error: (_, _) => _FullHeight(
              child: EmptyState(
                icon: AppIcons.cloudSlash,
                title: 'Disponible en ligne uniquement',
                message:
                    'L’historique des mouvements et les ajustements de stock '
                    'demandent une connexion internet. Le stock affiché reste '
                    'disponible hors ligne.',
                moreActions: [
                  SecondaryButton(
                    label: 'Réessayer',
                    icon: AppIcons.arrowsClockwise,
                    onPressed: notifier.refresh,
                  ),
                ],
              ),
            ),
            data: (movements) => movements.isEmpty
                ? _FullHeight(
                    child: EmptyState(
                      icon: AppIcons.arrowsDownUp,
                      title: 'Aucun mouvement',
                      message: productId == null
                          ? 'Les ventes et ajustements apparaîtront ici.'
                          : 'Les ventes et ajustements de ce produit '
                                'apparaîtront ici.',
                      actionLabel: canAdjust ? 'Ajuster le stock' : null,
                      onAction: canAdjust
                          ? () => showStockAdjustmentSheet(context, productId)
                          : null,
                    ),
                  )
                : _MovementList(
                    movements: movements,
                    // Vue globale : les mouvements ne portent que l'id du
                    // produit, son nom vient du catalogue local.
                    names: productId == null
                        ? {
                            for (final p
                                in ref.watch(stockProductsProvider).value ??
                                    const <Product>[])
                              p.id: p.name,
                          }
                        : null,
                    hasMore: notifier.hasMore,
                    onLoadMore: notifier.loadMore,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Mouvements groupés par jour, du plus récent au plus ancien ; la suite se
/// charge en arrivant en bas.
class _MovementList extends StatelessWidget {
  const _MovementList({
    required this.movements,
    required this.names,
    required this.hasMore,
    required this.onLoadMore,
  });

  final List<StockMovement> movements;

  /// Noms des produits par id ; `null` dans l'historique d'un seul produit.
  final Map<String, String>? names;
  final bool hasMore;
  final Future<void> Function() onLoadMore;

  @override
  Widget build(BuildContext context) {
    final names = this.names;
    // Une ligne par entrée : le titre d'un jour, puis ses mouvements.
    final entries = <Object>[];
    String? currentDay;
    for (final movement in movements) {
      final day = movementDayLabel(movement.createdAt);
      if (day != currentDay) entries.add(currentDay = day);
      entries.add(movement);
    }
    return NotificationListener<ScrollEndNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.maxScrollExtent > 0 &&
            metrics.pixels >= metrics.maxScrollExtent - 300) {
          unawaited(onLoadMore());
        }
        return false;
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: entries.length + (hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == entries.length) {
            return const Padding(
              padding: EdgeInsets.only(top: AppSpacing.md),
              child: Center(child: AppLoadingIndicator.small()),
            );
          }
          return switch (entries[index]) {
            final StockMovement movement => StockMovementTile(
              key: ValueKey(movement.id),
              movement: movement,
              productName: names == null
                  ? null
                  : names[movement.productId] ?? 'Produit supprimé',
            ),
            final day => Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
              child: SectionHeader('$day'),
            ),
          };
        },
      ),
    );
  }
}

/// Garde un état vide défilant pour que « tirer pour rafraîchir » marche.
class _FullHeight extends StatelessWidget {
  const _FullHeight({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(height: constraints.maxHeight, child: child),
      ),
    );
  }
}

/// Ligne fantôme de [StockMovementTile] : tuile, deux lignes de texte,
/// quantité à droite.
class _MovementSkeleton extends StatelessWidget {
  const _MovementSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SkeletonBox(width: 40, height: 40),
          SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 14, radius: AppSpacing.xs),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(width: 190, height: 12, radius: AppSpacing.xs),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.md),
          SkeletonBox(width: 32, height: 14, radius: AppSpacing.xs),
        ],
      ),
    );
  }
}
