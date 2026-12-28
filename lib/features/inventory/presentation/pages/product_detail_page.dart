import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../providers/inventory_providers.dart';
import '../widgets/product_detail_view.dart';

/// Page d'un produit : sa fiche en plein écran.
class ProductDetailPage extends ConsumerWidget {
  /// Crée la page du produit [productId].
  const ProductDetailPage({required this.productId, this.backLabel, super.key});

  /// Produit affiché.
  final String productId;

  /// Écran d'où l'on vient, dit sur iPhone ; `null` = chevron seul.
  final String? backLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(stockProductProvider(productId));
    final canEdit = ref
        .watch(permissionsProvider)
        .can(AppPermission.catalogEdit);
    return Scaffold(
      appBar: PageAppBar(
        title: 'Produit',
        backLabel: backLabel,
        actions: [
          if (canEdit && product.value != null)
            TextButton(
              onPressed: () => openProductEdit(context, productId),
              child: const Text('Modifier'),
            ),
        ],
      ),
      body: product.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonBox(height: 200),
        ),
        error: (_, _) => EmptyState(
          icon: AppIcons.warning,
          title: 'Impossible de charger le produit',
          message: 'Réessayez dans un instant.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(stockProductProvider(productId)),
        ),
        data: (product) => product == null
            ? const EmptyState(
                icon: AppIcons.package,
                title: 'Produit introuvable',
                message: 'Il a peut-être été supprimé.',
              )
            : ContentWidth(child: ProductDetailView(product: product)),
      ),
    );
  }
}
