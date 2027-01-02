import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/keyboard_builder.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../../core/widgets/tab_back_scope.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/providers/category_providers.dart';
import '../../../catalog/presentation/widgets/category_filter_sheet.dart';
import '../../../catalog/presentation/widgets/product_form.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../providers/inventory_providers.dart';
import '../widgets/product_detail_view.dart';
import '../widgets/stock_header.dart';
import '../widgets/stock_product_list.dart';

/// Onglet Stock : la liste des produits, les alertes d'abord, et ce qu'il
/// reste de chacun.
///
/// Sur tablette et sur un téléphone en paysage, la fiche du produit choisi
/// s'affiche à droite ; sur tablette, « Nouveau produit » aussi.
class StockOverviewPage extends ConsumerStatefulWidget {
  /// Crée l'onglet Stock.
  const StockOverviewPage({super.key});

  @override
  ConsumerState<StockOverviewPage> createState() => _StockOverviewPageState();
}

class _StockOverviewPageState extends ConsumerState<StockOverviewPage> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _formKey = GlobalKey<ProductFormState>();
  StockFilter _filter = StockFilter.all;
  String _query = '';
  String? _categoryId;

  /// Produit choisi dans la liste ; `null` = le premier de la liste.
  String? _selectedId;

  /// « Nouveau produit » est ouvert dans l'écran, pas dans une page.
  bool _isCreating = false;

  // Place mesurée à la dernière construction.
  bool _hasPanel = false;
  bool _hasRoomForForm = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _openProduct(Product product) async {
    if (!_hasPanel) {
      await context.push(
        Routes.productDetail.replaceFirst(':id', product.id),
        extra: 'Stock',
      );
      return;
    }
    if (_isCreating && !await _confirmLeaveForm()) return;
    if (!mounted) return;
    setState(() {
      _isCreating = false;
      _selectedId = product.id;
    });
  }

  void _createProduct() {
    if (_hasRoomForForm) {
      setState(() => _isCreating = true);
    } else {
      unawaited(context.push(Routes.productNew));
    }
  }

  /// Une saisie commencée n'est pas jetée sur un appui à côté.
  Future<bool> _confirmLeaveForm() async {
    if (!(_formKey.currentState?.hasInput ?? false)) return true;
    return showConfirmDialog(
      context,
      title: 'Abandonner ce produit ?',
      message: 'Ce que vous avez saisi sera perdu.',
      confirmLabel: 'Abandonner',
      cancelLabel: 'Continuer la saisie',
      isDangerous: true,
    );
  }

  Future<void> _closeForm() async {
    if (_formKey.currentState?.isSaving ?? false) return;
    if (await _confirmLeaveForm() && mounted) {
      setState(() => _isCreating = false);
    }
  }

  /// Produit enregistré : sa fiche prend la place du formulaire.
  void _onCreated(Product? product) => setState(() {
    _isCreating = false;
    _selectedId = product?.id ?? _selectedId;
  });

  /// Scanne un code-barres : ouvre directement le produit s'il est unique,
  /// sinon filtre la liste sur ce code.
  Future<void> _scan() async {
    final code = await context.push<String>(Routes.barcodeScanner);
    if (code == null || !mounted) return;
    final products = ref.read(stockProductsProvider).value ?? const [];
    final matches = products.where((p) => p.barcode == code).toList();
    if (matches.length == 1) {
      await _openProduct(matches.single);
      return;
    }
    _searchController.text = code;
    setState(() {
      _query = code;
      _filter = StockFilter.all;
    });
  }

  /// Choisit la catégorie filtrée ; « Toutes » la retire.
  Future<void> _pickCategory() async {
    final picked = await showCategoryFilterSheet(
      context,
      categories: ref.read(categoriesProvider).value ?? const [],
      selectedId: _categoryId,
    );
    if (picked != null && mounted) setState(() => _categoryId = picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(stockProductsProvider);
    final canEdit = ref
        .watch(permissionsProvider)
        .can(AppPermission.catalogEdit);
    final canAdjust = ref
        .watch(permissionsProvider)
        .can(AppPermission.stockAdjust);
    final branch = ActiveShellBranch.maybeOf(context);
    final hasProducts = products.value?.isNotEmpty ?? false;

    return TabBackScope(
      isActive:
          _isCreating && (branch == null || branch == ShellBranch.inventory),
      onBack: _closeForm,
      child: TourLauncher(
        tour: Tour.stock,
        branch: ShellBranch.inventory,
        isReady: hasProducts && !_isCreating,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            left: false,
            right: false,
            child: KeyboardBuilder(
              builder: (context, isKeyboardOpen) => LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final isWide = width >= ResponsiveBreakpoints.medium;
                  final isCompact =
                      isWide &&
                      MediaQuery.sizeOf(context).height < AppRail.compactHeight;
                  _hasPanel = isWide && hasProducts;
                  _hasRoomForForm = _hasPanel && !isCompact;
                  final form = _isCreating
                      ? ProductForm(
                          key: _formKey,
                          layout: ProductFormLayout.panel,
                          onClose: _closeForm,
                          onDone: _onCreated,
                        )
                      : null;
                  // Fenêtre rétrécie pendant la saisie : le formulaire occupe
                  // l'écran, la liste garde sa place dessous.
                  final isFormAlone = form != null && !_hasRoomForForm;
                  final margin = _hasRoomForForm
                      ? AppSpacing.s20
                      : AppSpacing.md;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Visibility(
                        visible: !isFormAlone,
                        maintainState: true,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Toujours le premier enfant : la recherche et le
                            // défilement survivent à une rotation.
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  StockHeader(
                                    canEdit: canEdit,
                                    canAdjust: canAdjust,
                                    isCompact: isCompact,
                                    isWide: _hasRoomForForm,
                                    // Boutique vide : rien à consulter, l'état
                                    // vide porte les actions.
                                    hasMenu:
                                        canEdit || (hasProducts && canAdjust),
                                    onCreate: hasProducts && isCompact
                                        ? _createProduct
                                        : null,
                                  ),
                                  Expanded(
                                    child: _content(
                                      context,
                                      products: products,
                                      canEdit: canEdit,
                                      isCompact: isCompact,
                                      margin: margin,
                                    ),
                                  ),
                                  // Pendant une saisie au clavier, les résultats
                                  // prennent la place.
                                  if (canEdit &&
                                      hasProducts &&
                                      !isCompact &&
                                      !isKeyboardOpen)
                                    BottomActionBar(
                                      margin: margin,
                                      child: _hasPanel
                                          ? SecondaryButton(
                                              label: 'Nouveau produit',
                                              icon: AppIcons.plus,
                                              height: 58,
                                              onPressed: _createProduct,
                                            )
                                          : PrimaryButton(
                                              label: 'Nouveau produit',
                                              icon: AppIcons.plus,
                                              height: 58,
                                              onPressed: _createProduct,
                                            ),
                                    ),
                                ],
                              ),
                            ),
                            if (_hasPanel) ...[
                              VerticalDivider(
                                width: 1,
                                color: AppColors.of(context).border,
                              ),
                              SizedBox(
                                width: _panelWidth(
                                  width,
                                  isCompact: isCompact,
                                  isForm: form != null,
                                ),
                                child:
                                    form ??
                                    _detail(
                                      products.requireValue,
                                      isCompact: isCompact,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (isFormAlone) form,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  static double _panelWidth(
    double width, {
    required bool isCompact,
    required bool isForm,
  }) => math.min(
    width / 2,
    isCompact
        ? 360
        : width < 900
        ? 370
        : isForm
        ? 500
        : 480,
  );

  /// Produit montré à droite : celui qu'on a choisi, sinon le premier de la
  /// liste (une rupture, s'il y en a).
  Product _shownProduct(List<Product> products) =>
      products.where((p) => p.id == _selectedId).firstOrNull ??
      filterStockProducts(
        products,
        filter: StockFilter.all,
        alertsFirst: true,
      ).first;

  Widget _detail(List<Product> products, {required bool isCompact}) {
    final product = _shownProduct(products);
    return ProductDetailView(
      // Un autre produit se lit depuis le début.
      key: ValueKey(product.id),
      product: product,
      layout: isCompact
          ? ProductDetailLayout.compact
          : ProductDetailLayout.panel,
    );
  }

  Widget _content(
    BuildContext context, {
    required AsyncValue<List<Product>> products,
    required bool canEdit,
    required bool isCompact,
    required double margin,
  }) => products.when(
    loading: () => const _LoadingList(),
    error: (_, _) => _AboveTabBar(
      child: EmptyState(
        icon: AppIcons.warning,
        title: 'Impossible de charger les produits',
        message: 'Réessayez dans un instant. Vos produits ne sont pas effacés.',
        actionLabel: 'Réessayer',
        actionIcon: AppIcons.arrowsClockwise,
        onAction: () => ref.invalidate(stockProductsProvider),
      ),
    ),
    data: (products) => products.isEmpty
        ? _AboveTabBar(child: _EmptyStock(canEdit: canEdit))
        : StockProductList(
            products: products,
            filter: _filter,
            query: _query,
            categoryId: _categoryId,
            selectedId: _hasPanel && !_isCreating
                ? _shownProduct(products).id
                : null,
            hasPanel: _hasPanel,
            isCompact: isCompact,
            margin: margin,
            searchController: _searchController,
            searchFocus: _searchFocus,
            onQueryChanged: (query) => setState(() => _query = query),
            onFilterChanged: (filter) => setState(() => _filter = filter),
            onPickCategory: _pickCategory,
            onScan: _scan,
            onOpen: _openProduct,
          ),
  );
}

/// Garde un état vide au-dessus de la barre d'onglets de l'iPhone.
class _AboveTabBar extends StatelessWidget {
  const _AboveTabBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    child: child,
  );
}

/// Boutique sans produit : de quoi commencer, ou un simple constat pour qui ne
/// gère pas le catalogue.
class _EmptyStock extends StatelessWidget {
  const _EmptyStock({required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) => canEdit
      ? EmptyState(
          goods: const [Goods.sack, Goods.milk, Goods.soap],
          title: 'Votre stock commence ici',
          message:
              'Ajoutez votre premier produit. Un nom et un prix suffisent. Le '
              'stock et le code-barres peuvent attendre.',
          actionLabel: 'Ajouter un produit',
          actionIcon: AppIcons.plus,
          onAction: () => context.push(Routes.productNew),
          moreActions: [
            SecondaryButton(
              label: 'Importer des produits',
              icon: AppIcons.fileText,
              onPressed: () => context.push(Routes.productImport),
            ),
          ],
        )
      : const EmptyState(
          goods: [Goods.sack, Goods.milk, Goods.soap],
          title: 'Aucun produit',
          message: 'Le catalogue de la boutique est vide.',
        );
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    physics: const NeverScrollableScrollPhysics(),
    children: [
      const SkeletonBox(height: 20),
      const SizedBox(height: AppSpacing.sm),
      const SkeletonBox(height: AppSpacing.searchHeight),
      for (var i = 0; i < 5; i++) ...[
        const SizedBox(height: AppSpacing.s12),
        const SkeletonBox(height: 58),
      ],
    ],
  );
}
