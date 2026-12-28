import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/keyboard_builder.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../cash_register/presentation/providers/cash_register_providers.dart';
import '../../../cash_register/presentation/pages/open_cash_session_page.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/providers/category_providers.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../domain/entities/cart_item.dart';
import '../providers/cart_provider.dart';
import '../providers/checkout_provider.dart';
import '../providers/sale_catalog_layout_provider.dart';
import '../providers/sales_providers.dart';
import '../widgets/cart_actions.dart';
import '../widgets/product_browser.dart';
import '../widgets/product_search_results.dart';
import '../widgets/quantity_sheet.dart';
import '../widgets/sale_cart_bar.dart';
import '../widgets/sale_cart_panel.dart';
import '../widgets/sale_confirmation_sheet.dart';
import '../widgets/sale_layout_toggle.dart';
import '../widgets/sale_search_bar.dart';
import '../widgets/sale_toast.dart';
import 'sale_scanner_page.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';

/// Écran Vendre (onglet) : recherche et « Scanner » en haut, filtres par
/// catégorie, puis le catalogue où toucher un produit ajoute une unité. Le
/// panier est dans la barre du bas, ou à droite quand la place le permet, et
/// mène à l'écran Encaisser ; la confirmation de vente s'affiche ici au retour,
/// et l'écran est aussitôt prêt pour la vente suivante.
///
/// La page reste montée quand on change d'onglet : le panier est conservé.
class NewSalePage extends ConsumerStatefulWidget {
  /// Crée l'écran Vendre.
  const NewSalePage({super.key});

  @override
  ConsumerState<NewSalePage> createState() => _NewSalePageState();
}

class _NewSalePageState extends ConsumerState<NewSalePage> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  /// Le champ change de place entre portrait et paysage sans perdre sa saisie.
  final _searchKey = GlobalKey();
  Timer? _searchDebounce;
  String _query = '';
  String? _categoryId;

  SaleToastData? _toast;
  Timer? _toastTimer;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _toastTimer?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Retours visuels
  // ---------------------------------------------------------------------------

  void _showToast(SaleToastData toast, {required Duration duration}) {
    _toastTimer?.cancel();
    setState(() => _toast = toast);
    _toastTimer = Timer(duration, _dismissToast);
  }

  void _dismissToast() {
    _toastTimer?.cancel();
    if (mounted && _toast != null) setState(() => _toast = null);
  }

  void _showStockExceeded(int? stock) {
    unawaited(HapticFeedback.heavyImpact());
    _showToast(
      SaleToastData(message: stockExceededMessage(stock)),
      duration: const Duration(milliseconds: 2600),
    );
  }

  // ---------------------------------------------------------------------------
  // Recherche et panier
  // ---------------------------------------------------------------------------

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = text.trim());
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    _searchFocus.unfocus();
    setState(() => _query = '');
  }

  /// Ajoute [quantity] unités : la tuile choisie et sa quantité suffisent
  /// comme retour. Après un ajout depuis la recherche, retour
  /// immédiat au catalogue. Au-delà du stock, rien n'est ajouté et l'écran dit
  /// ce qui reste.
  void _addProduct(Product product, {int quantity = 1}) {
    final added = ref
        .read(cartProvider.notifier)
        .addItem(product, quantity: quantity);
    if (!added) {
      _showStockExceeded(product.currentStock);
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    if (_query.isNotEmpty) _clearSearch();
  }

  void _decrease(Product product) => _decreaseById(product.id);

  void _decreaseById(String productId) {
    final quantity = ref.read(cartProvider.notifier).quantityOf(productId);
    if (quantity <= 1) {
      _removeCartItem(productId);
    } else {
      ref.read(cartProvider.notifier).updateQuantity(productId, quantity - 1);
    }
  }

  /// Produit du catalogue, avec son stock à jour ; `null` s'il a été supprimé
  /// depuis son ajout au panier.
  Product? _productOf(CartItem item) => ref
      .read(stockProductsProvider)
      .value
      ?.where((product) => product.id == item.productId)
      .firstOrNull;

  /// « + » du panier affiché à côté du catalogue : mêmes règles qu'une tuile,
  /// sans fermer la recherche.
  void _increaseItem(CartItem item) {
    final product = _productOf(item);
    final stock = product?.currentStock ?? item.availableStock;
    if (stock != null && item.quantity >= stock) {
      _showStockExceeded(stock);
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    final cart = ref.read(cartProvider.notifier);
    if (product != null) {
      cart.addItem(product);
    } else {
      cart.updateQuantity(item.productId, item.quantity + 1);
    }
  }

  Future<void> _editItemQuantity(CartItem item) async {
    final product = _productOf(item);
    if (product != null) return _editQuantity(product);
    final result = await showQuantitySheet(
      context,
      productName: item.productName,
      unitPrice: item.unitPrice,
      stock: item.availableStock,
      initialQuantity: item.quantity,
      maxQuantity: item.availableStock,
      confirmLabel: 'Mettre à jour le panier',
      removeLabel: 'Retirer du panier',
      discount: item.discount,
    );
    if (!mounted) return;
    switch (result) {
      case QuantityChosen(:final quantity):
        ref
            .read(cartProvider.notifier)
            .updateQuantity(item.productId, quantity);
      case QuantityRemoved():
        _removeCartItem(item.productId);
      case null:
        break;
    }
  }

  /// Retire une ligne sans confirmation et propose de l'annuler : un geste
  /// involontaire ne coûte pas la ligne.
  void _removeCartItem(String productId) {
    final items = ref.read(cartProvider).items;
    final index = items.indexWhere((item) => item.productId == productId);
    if (index < 0) return;
    final item = items[index];
    ref.read(cartProvider.notifier).removeItem(productId);
    _showToast(
      SaleToastData(
        message: '${item.productName} retiré du panier',
        actionLabel: 'Annuler',
        showDismiss: false,
        onAction: () =>
            ref.read(cartProvider.notifier).restoreItem(item, index),
      ),
      duration: const Duration(seconds: 4),
    );
  }

  /// Saisie détaillée de la quantité (appui long, chiffre entre − et +). Pour
  /// un produit déjà au panier, la feuille propose aussi de le retirer.
  Future<void> _editQuantity(Product product) async {
    final stock = product.currentStock;
    final inCart = ref.read(cartProvider.notifier).quantityOf(product.id);
    if (inCart == 0 && stock != null && stock <= 0) {
      _showStockExceeded(stock);
      return;
    }
    final result = await showQuantitySheet(
      context,
      productName: product.name,
      unitPrice: product.sellingPrice,
      stock: stock,
      initialQuantity: inCart == 0 ? 1 : inCart,
      maxQuantity: stock,
      confirmLabel: inCart == 0
          ? 'Ajouter au panier'
          : 'Mettre à jour le panier',
      removeLabel: inCart == 0 ? null : 'Retirer du panier',
      thumbnail: ProductThumbnail(
        product: product,
        size: quantitySheetThumbnailSize,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case QuantityChosen(:final quantity) when inCart == 0:
        _addProduct(product, quantity: quantity);
      case QuantityChosen(:final quantity):
        ref.read(cartProvider.notifier).updateQuantity(product.id, quantity);
      case QuantityRemoved():
        _removeCartItem(product.id);
      case null:
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // Scanner, encaissement, caisse
  // ---------------------------------------------------------------------------

  Future<void> _openScanner() async {
    _clearSearch();
    final exit = await context.push<SaleScannerExit>(Routes.saleScanner);
    if (!mounted) return;
    switch (exit) {
      case SaleScannerExit.checkout:
        await _openCheckout();
      case SaleScannerExit.manualEntry:
        _searchFocus.requestFocus();
      case null:
        break;
    }
  }

  Future<void> _openCheckout() async {
    _searchFocus.unfocus();
    final completed = await context.push<CompletedSale>(Routes.saleCheckout);
    if (completed == null || !mounted) return;
    await showSaleConfirmationSheet(
      context,
      sale: completed.sale,
      items: completed.items,
      change: completed.change,
    );
  }

  Future<void> _openCashSession() async {
    final opened = await showOpenCashSession(context);
    if (opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caisse ouverte. Vous pouvez encaisser.')),
      );
    }
  }

  /// Recherche sans résultat : crée le produit cherché. Un code-barres remplit
  /// le code, tout autre texte le nom.
  Future<void> _createSearchedProduct() async {
    final query = _query;
    if (RegExp(r'^\d{6,}$').hasMatch(query)) {
      await context.push(Routes.productNew, extra: query);
    } else {
      await context.push(Routes.productNewNamed(query));
    }
    // Le produit vient peut-être d'être créé : la recherche est refaite.
    if (mounted) ref.invalidate(saleProductSearchProvider(query));
  }

  @override
  Widget build(BuildContext context) {
    // Garde le brouillon de paiement (auto-dispose) pendant tout le parcours
    // de vente : l'écran Encaisser s'empile au-dessus de celui-ci.
    ref.watch(checkoutProvider);
    final cart = ref.watch(cartProvider);
    final session = ref.watch(activeCashSessionProvider);
    // Tant que l'état est inconnu, la caisse est supposée ouverte : pas de
    // bandeau qui clignote au démarrage.
    final isRegisterClosed = session.hasValue && session.value == null;
    final products = ref.watch(stockProductsProvider);
    // Catalogue vide : rien à vendre, l'écran ne propose que « Créer un
    // produit » (ni recherche, ni encaissement, ni « Ouvrir la caisse »).
    final catalogEmpty = products.value?.isEmpty ?? false;
    // Catalogue en cours de lecture : pas encore de barre, sauf si un panier
    // est déjà là.
    final hasCart = !catalogEmpty && (products.hasValue || !cart.isEmpty);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        left: false,
        right: false,
        child: KeyboardBuilder(
          builder: (context, keyboardOpen) => LayoutBuilder(
            builder: (context, constraints) {
              // Téléphone en paysage : tout l'en-tête tient sur une ligne.
              final isCompact =
                  constraints.maxWidth >= ResponsiveBreakpoints.medium &&
                  MediaQuery.sizeOf(context).height < AppRail.compactHeight;
              final hasPanel =
                  hasCart &&
                  constraints.maxWidth >= ResponsiveBreakpoints.medium &&
                  // Avec le clavier, il ne reste que les résultats de recherche.
                  !(isCompact && keyboardOpen);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Toujours le premier enfant : la recherche et le défilement
                  // survivent à une rotation.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _catalog(
                            context,
                            products: products,
                            isRegisterClosed: isRegisterClosed && !catalogEmpty,
                            catalogEmpty: catalogEmpty,
                            isCompact: isCompact,
                            margin:
                                constraints.maxWidth >=
                                        ResponsiveBreakpoints.medium &&
                                    !isCompact
                                ? AppSpacing.s20
                                : AppSpacing.md,
                          ),
                        ),
                        // Pendant une saisie au clavier, les résultats prennent
                        // la place.
                        if (hasCart && !hasPanel && !keyboardOpen)
                          SaleCartBar(
                            units: cart.unitCount,
                            total: cart.total,
                            isRegisterClosed: isRegisterClosed,
                            onCheckout: _openCheckout,
                            onOpenRegister: _openCashSession,
                          )
                        else
                          // Rien ne reste caché sous la barre d'onglets de
                          // l'iPhone.
                          SizedBox(
                            height: MediaQuery.paddingOf(context).bottom,
                          ),
                      ],
                    ),
                  ),
                  if (hasPanel) ...[
                    VerticalDivider(
                      width: 1,
                      color: AppColors.of(context).border,
                    ),
                    SizedBox(
                      width: _panelWidth(
                        constraints.maxWidth,
                        isCompact: isCompact,
                      ),
                      child: SaleCartPanel(
                        cart: cart,
                        isRegisterClosed: isRegisterClosed,
                        isCompact: isCompact,
                        onIncrease: _increaseItem,
                        onDecrease: (item) => _decreaseById(item.productId),
                        onEditQuantity: _editItemQuantity,
                        onEditDiscount: () => editCartDiscount(context, ref),
                        onClear: () => confirmClearCart(context, ref),
                        onCheckout: _openCheckout,
                        onOpenRegister: _openCashSession,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Largeur du panier, d'après la place à droite de la navigation.
  static double _panelWidth(double width, {required bool isCompact}) {
    if (isCompact) return 300;
    return switch (width) {
      < 900 => 336,
      < 1120 => 372,
      _ => 392,
    };
  }

  Widget _catalog(
    BuildContext context, {
    required AsyncValue<List<Product>> products,
    required bool isRegisterClosed,
    required bool catalogEmpty,
    required bool isCompact,
    required double margin,
  }) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final hasFilters = categories.isNotEmpty && !isRegisterClosed;
    // Filtres masqués (caisse fermée) ou catégorie supprimée entre-temps :
    // tout le catalogue.
    final categoryId = hasFilters && categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;
    final isSearching = _query.isNotEmpty && !catalogEmpty;
    final layout =
        ref.watch(saleCatalogLayoutPreferenceProvider).value ??
        SaleCatalogLayout.grid;
    final canCreate = ref
        .watch(permissionsProvider)
        .can(AppPermission.catalogEdit);
    final inset = EdgeInsets.symmetric(horizontal: margin);
    final search = SaleSearchBar(
      key: _searchKey,
      controller: _searchController,
      focusNode: _searchFocus,
      onChanged: _onSearchChanged,
      onScan: _openScanner,
      isCompact: isCompact,
    );
    final toggle = SaleLayoutToggle(
      layout: layout,
      onChanged: ref.read(saleCatalogLayoutPreferenceProvider.notifier).set,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding:
              inset +
              EdgeInsets.only(
                top: isCompact
                    ? 10
                    : margin == AppSpacing.s20
                    ? AppSpacing.s20
                    : AppSpacing.sm,
              ),
          child: isCompact
              ? Row(
                  spacing: AppSpacing.sm,
                  children: [
                    const _Title(style: AppTypography.screenTitle),
                    const OfflineStatusIndicator(iconOnly: true),
                    if (catalogEmpty)
                      const Spacer()
                    else
                      Expanded(child: search),
                    toggle,
                  ],
                )
              : _Header(toggle: toggle),
        ),
        if (isRegisterClosed)
          Padding(
            padding: inset + const EdgeInsets.only(top: AppSpacing.sm),
            child: const NoticeBanner(
              tone: StatusTone.warning,
              title: 'Caisse fermée',
              message:
                  'Ouvrez-la pour pouvoir encaisser. Votre panier est gardé.',
            ),
          ),
        if (!isCompact && !catalogEmpty)
          Padding(
            padding: inset + const EdgeInsets.only(top: 10),
            child: search,
          ),
        if (!isSearching && hasFilters && !catalogEmpty)
          Padding(
            padding: EdgeInsets.only(top: isCompact ? 0 : 6),
            child: FilterKeys<String?>(
              margin: margin,
              filters: [
                (value: null, label: 'Tous'),
                for (final category in categories)
                  (value: category.id, label: category.name),
              ],
              selected: categoryId,
              onSelected: (id) => setState(() => _categoryId = id),
            ),
          ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: isSearching
                    ? ProductSearchResults(
                        query: _query,
                        layout: layout,
                        margin: margin,
                        onAdd: _addProduct,
                        onDecrease: _decrease,
                        onEditQuantity: _editQuantity,
                        onScan: _openScanner,
                        onClear: _clearSearch,
                        onCreate: canCreate ? _createSearchedProduct : null,
                      )
                    : ProductBrowser(
                        products: products,
                        categoryId: categoryId,
                        cartQuantities: {
                          for (final item in ref.watch(cartProvider).items)
                            item.productId: item.quantity,
                        },
                        layout: layout,
                        margin: margin,
                        onAdd: _addProduct,
                        onDecrease: _decrease,
                        onEditQuantity: _editQuantity,
                        onRetry: () => ref.invalidate(stockProductsProvider),
                        onScan: _openScanner,
                        onAddProduct: canCreate
                            ? () => context.push(Routes.productNew)
                            : null,
                      ),
              ),
              Positioned(
                left: margin,
                right: margin,
                bottom: AppSpacing.s12,
                child: SaleToast(data: _toast, onDismiss: _dismissToast),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// « Vendre », l'état d'envoi, l'imprimante et le choix grille ou liste.
class _Header extends StatelessWidget {
  const _Header({required this.toggle});

  final Widget toggle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            spacing: 10,
            children: [
              // Petit iPhone : le titre rétrécit, l'icône d'envoi garde sa
              // place.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(0, constraints.maxWidth - 10 - 24),
                ),
                child: const FittedBox(fit: BoxFit.scaleDown, child: _Title()),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width =
                        constraints.maxWidth /
                        MediaQuery.textScalerOf(context).scale(1);
                    return Align(
                      alignment: Alignment.centerRight,
                      child: OfflineStatusIndicator(
                        iconOnly: width < 78,
                        wrap: true,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      IconButton(
        tooltip: 'Imprimante',
        icon: const Icon(AppIcons.printer),
        onPressed: () => context.push(Routes.bluetoothSetup),
      ),
      const SizedBox(width: 6),
      toggle,
    ],
  );
}

/// Titre de l'onglet, à la taille de l'appareil.
class _Title extends StatelessWidget {
  const _Title({this.style});

  /// Style imposé ; `null` = celui d'un titre d'onglet.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style =
        this.style ??
        (MediaQuery.sizeOf(context).shortestSide >= ResponsiveBreakpoints.medium
            ? AppTypography.tabTitleWide
            : Theme.of(context).platform == TargetPlatform.iOS
            ? AppTypography.tabTitleIos
            : AppTypography.tabTitle);
    return Semantics(
      header: true,
      child: Text(
        'Vendre',
        maxLines: 1,
        // Le titre grandit moins que le reste : les touches à droite gardent
        // leur place.
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
        style: style.copyWith(color: AppColors.of(context).textPrimary),
      ),
    );
  }
}
