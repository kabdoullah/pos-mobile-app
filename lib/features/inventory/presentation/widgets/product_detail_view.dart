import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/providers/category_providers.dart';
import '../../../catalog/presentation/providers/product_image_providers.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../providers/inventory_providers.dart';
import 'stock_adjustment_sheet.dart';
import 'stock_level_banner.dart';
import 'stock_movement_tile.dart';

/// Nombre de mouvements affichés en aperçu sur la fiche produit.
const _movementPreviewCount = 3;

/// Place donnée à la fiche d'un produit.
enum ProductDetailLayout {
  /// Page entière ; l'en-tête est celui de la page.
  page,

  /// Panneau d'un téléphone en paysage : en-tête et photo réduits.
  compact,

  /// Panneau à droite de la liste, sur tablette.
  panel,
}

/// Fiche d'un produit : photo, stock, prix, code-barres et derniers
/// mouvements ; « Ajuster le stock » reste fixé en bas.
///
/// Le prix d'achat et la marge ne se montrent qu'à qui gère le catalogue
/// (B-01) : c'est une donnée interne au commerçant (ADR-0009).
class ProductDetailView extends ConsumerStatefulWidget {
  /// Crée la fiche de [product].
  const ProductDetailView({
    required this.product,
    this.layout = ProductDetailLayout.page,
    super.key,
  });

  /// Produit affiché.
  final Product product;

  /// Place disponible.
  final ProductDetailLayout layout;

  @override
  ConsumerState<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends ConsumerState<ProductDetailView> {
  bool _isSavingPhoto = false;

  Product get _product => widget.product;

  bool get _isCompact => widget.layout == ProductDetailLayout.compact;

  Future<void> _editPhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await ensureOnline(context, ref, action: 'L’ajout de photo') ||
        !mounted) {
      return;
    }
    final productId = _product.id;
    final choice = await showImageSourceSheet(
      context,
      title: 'Photo du produit',
      canRemove: _product.imageVersion != null,
    );
    if (choice == null || !mounted) return;

    setState(() => _isSavingPhoto = true);
    final editor = ref.read(productImageEditorProvider.notifier);
    try {
      if (choice is File) {
        await editor.upload(productId, choice);
      } else if (choice == ImageSourceChoice.remove) {
        await editor.remove(productId);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Photo non enregistrée : ${errorToFrench(e)}')),
      );
    } finally {
      if (mounted) setState(() => _isSavingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(permissionsProvider);
    final canEdit = permissions.can(AppPermission.catalogEdit);
    final canAdjust = permissions.can(AppPermission.stockAdjust);
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final isTracked = _product.currentStock != null;
    final margin = widget.layout == ProductDetailLayout.panel
        ? AppSpacing.s20
        : AppSpacing.md;
    final gap = SizedBox(
      height: switch (widget.layout) {
        ProductDetailLayout.page => 14,
        ProductDetailLayout.compact => 10,
        ProductDetailLayout.panel => AppSpacing.s12,
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.layout != ProductDetailLayout.page)
          _PanelHeader(
            isCompact: _isCompact,
            onEdit: canEdit
                ? () => openProductEdit(context, _product.id)
                : null,
            onEditPhoto: canEdit && _isCompact && !_isSavingPhoto
                ? _editPhoto
                : null,
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
            children: [
              _Identity(
                product: _product,
                isCompact: _isCompact,
                isBusy: _isSavingPhoto,
                onEditPhoto: canEdit ? _editPhoto : null,
              ),
              gap,
              if (isTracked)
                StockLevelBanner(product: _product)
              else
                NoticeBanner(
                  title: 'Stock non suivi',
                  message: canEdit
                      ? 'Indiquez un stock initial dans « Modifier » pour le '
                            'suivre.'
                      : 'Le stock de ce produit n’est pas compté.',
                ),
              gap,
              ..._facts(context, showMargin: canEdit),
              if (isTracked) ...[
                gap,
                if (isOnline)
                  _RecentMovements(productId: _product.id)
                else
                  NoticeBanner(
                    icon: AppIcons.cloudSlash,
                    title: canAdjust
                        ? 'L’ajustement demande Internet'
                        : 'L’historique demande Internet',
                    message: canAdjust
                        ? 'L’historique des mouvements et l’ajustement '
                              'reviendront avec la connexion. Vous pouvez '
                              'continuer à vendre ce produit.'
                        : 'L’historique des mouvements reviendra avec la '
                              'connexion. Vous pouvez continuer à vendre ce '
                              'produit.',
                  ),
              ],
            ],
          ),
        ),
        if (isTracked && canAdjust)
          BottomActionBar(
            margin: margin,
            child: TourTarget(
              stop: TourStop.adjustStock,
              child: PrimaryButton(
                label: 'Ajuster le stock',
                height: _isCompact ? 54 : AppSpacing.buttonHeight,
                isProminent: true,
                onPressed: isOnline
                    ? () => showStockAdjustmentSheet(context, _product.id)
                    : null,
              ),
            ),
          )
        else
          // Rien ne reste caché sous la barre d'onglets de l'iPhone.
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
      ],
    );
  }

  List<Widget> _facts(BuildContext context, {required bool showMargin}) {
    final colors = AppColors.of(context);
    final purchase = _product.purchasePrice;
    final margin = _product.unitMargin;
    return [
      DefinitionRow(
        label: 'Prix de vente',
        value: formatFcfa(_product.sellingPrice),
      ),
      if (showMargin) ...[
        DefinitionRow(
          label: 'Prix d’achat',
          value: purchase == null ? 'Non renseigné' : formatFcfa(purchase),
        ),
        if (margin != null)
          DefinitionRow(
            label: 'Marge par unité',
            value: margin > Decimal.zero
                ? '+ ${formatFcfa(margin)}'
                : margin < Decimal.zero
                ? '− ${formatFcfa(margin.abs())}'
                : formatFcfa(margin),
            valueColor: margin < Decimal.zero ? colors.error : colors.success,
          ),
      ],
      DefinitionRow(label: 'Code-barres', value: _product.barcode ?? 'Aucun'),
    ];
  }
}

/// Ouvre « Modifier le produit ».
void openProductEdit(BuildContext context, String productId) =>
    context.push(Routes.productEdit.replaceFirst(':id', productId));

/// Titre du panneau, avec ses actions à droite.
class _PanelHeader extends StatelessWidget {
  const _PanelHeader({
    required this.isCompact,
    required this.onEdit,
    required this.onEditPhoto,
  });

  final bool isCompact;
  final VoidCallback? onEdit;
  final VoidCallback? onEditPhoto;

  @override
  Widget build(BuildContext context) => PanelHeader(
    title: 'Produit',
    isCompact: isCompact,
    actions: [
      if (onEditPhoto != null)
        IconButton(
          tooltip: 'Changer la photo',
          onPressed: onEditPhoto,
          icon: const Icon(AppIcons.camera),
        ),
      if (onEdit != null)
        TextButton(
          onPressed: onEdit,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: const Text('Modifier'),
        ),
    ],
  );
}

/// Photo, nom et catégorie, et le lien pour changer la photo.
class _Identity extends ConsumerWidget {
  const _Identity({
    required this.product,
    required this.isCompact,
    required this.isBusy,
    required this.onEditPhoto,
  });

  final Product product;
  final bool isCompact;
  final bool isBusy;
  final VoidCallback? onEditPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final categoryName = (ref.watch(categoriesProvider).value ?? const [])
        .where((c) => c.id == product.categoryId)
        .firstOrNull
        ?.name;
    final onEditPhoto = this.onEditPhoto;
    final photo = Stack(
      alignment: Alignment.center,
      children: [
        ProductThumbnail(product: product, size: isCompact ? 48 : 96),
        if (isBusy) const AppLoadingIndicator.small(),
      ],
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          style: AppTypography.weight(
            isCompact ? AppTypography.sectionTitle : AppTypography.dialogTitle,
            850,
          ).copyWith(color: colors.textPrimary, height: 1.15),
        ),
        Text(
          categoryName ?? 'Sans catégorie',
          style: AppTypography.body.copyWith(color: colors.textSecondary),
        ),
        if (onEditPhoto != null && !isCompact)
          TextButton.icon(
            onPressed: isBusy ? null : onEditPhoto,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const Icon(AppIcons.camera, size: 20),
            label: Text(
              product.imageVersion == null
                  ? 'Ajouter une photo'
                  : 'Changer la photo',
            ),
          ),
      ],
    );
    // Texte agrandi : le nom prend toute la largeur, sans couper les mots.
    if (context.hasLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s12,
        children: [photo, text],
      );
    }
    return Row(
      children: [
        photo,
        SizedBox(width: isCompact ? AppSpacing.s12 : AppSpacing.md),
        Expanded(child: text),
      ],
    );
  }
}

/// Aperçu des derniers mouvements (données du serveur).
class _RecentMovements extends ConsumerWidget {
  const _RecentMovements({required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final history = ref.watch(stockHistoryProvider(productId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Derniers mouvements',
          actionLabel: 'Voir tout',
          onAction: () => context.push(
            Routes.productStockHistory.replaceFirst(':id', productId),
          ),
        ),
        history.when(
          loading: () => const SkeletonBox(height: 60),
          error: (_, _) => NoticeBanner(
            icon: AppIcons.cloudSlash,
            title: 'Mouvements indisponibles',
            message: 'Vérifiez la connexion internet, puis réessayez.',
            actionLabel: 'Réessayer',
            actionIcon: AppIcons.arrowsClockwise,
            onAction: () => ref.invalidate(stockHistoryProvider(productId)),
          ),
          data: (movements) => movements.isEmpty
              ? Text(
                  'Aucun mouvement pour ce produit.',
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                )
              : Column(
                  children: [
                    for (final movement in movements.take(
                      _movementPreviewCount,
                    ))
                      StockMovementTile(
                        movement: movement,
                        moment: MovementMoment.dayAndTime,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
