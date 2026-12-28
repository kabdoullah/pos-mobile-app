import 'dart:async';
import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/widgets/index.dart';
import '../../../cash_register/domain/repositories/cash_register_repository.dart';
import '../../../cash_register/presentation/pages/open_cash_session_page.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';
import '../providers/cart_provider.dart';
import '../providers/checkout_provider.dart';
import '../providers/sales_providers.dart';
import 'cart_actions.dart';
import 'cart_item_tile.dart';
import 'checkout_header.dart';
import 'checkout_summary.dart';
import 'discount_sheet.dart';
import 'late_tap_guard.dart';
import 'payment_method_selector.dart';
import 'quantity_sheet.dart';
import 'sale_payment_section.dart';
import 'sale_step_layout.dart';

/// Étape « Encaisser » : total, remise, paiement et « Valider la vente ».
///
/// Les articles tiennent sur une ligne ; « Modifier » les déplie sur place.
/// S'adapte à la place reçue, jamais à la taille de l'écran. Un seul [State]
/// pour les trois formes : passer de l'une à l'autre garde la saisie.
class SaleCheckoutView extends ConsumerStatefulWidget {
  /// Crée l'étape.
  const SaleCheckoutView({
    required this.layout,
    required this.onBack,
    required this.onCompleted,
    super.key,
  });

  /// Place disponible.
  final SaleStepLayout layout;

  /// Retour au catalogue, ou au panier dans un panneau.
  final VoidCallback onBack;

  /// Vente enregistrée ; appelé une seule fois.
  final ValueChanged<CompletedSale> onCompleted;

  @override
  ConsumerState<SaleCheckoutView> createState() => _SaleCheckoutViewState();
}

class _SaleCheckoutViewState extends ConsumerState<SaleCheckoutView> {
  /// Le champ de montant change de colonne à la rotation sans perdre sa
  /// saisie, ni le clavier.
  final _paymentKey = GlobalKey();

  /// Barre fixe de « Valider la vente », que les messages ne doivent pas
  /// couvrir. Une clé par forme : la barre est recréée, jamais déplacée.
  final _footerKeys = {
    for (final layout in SaleStepLayout.values) layout: GlobalKey(),
  };

  /// Le détail du paiement vient de changer de colonne. Sur iPhone, un élément
  /// déplacé garde une position fausse pour VoiceOver : il est retiré de
  /// l'arbre d'accessibilité le temps d'une image, puis annoncé de nouveau.
  bool _hasMoved = false;

  /// Liste des articles dépliée.
  bool _isEditing = false;

  /// Change quand la vente est validée ou le panier vidé : un « Annuler » plus
  /// ancien remettrait l'article dans le panier du client suivant.
  int _undoPeriod = 0;

  @override
  void initState() {
    super.initState();
    // Le panier a pu changer pendant que l'étape n'était pas affichée.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshMixed(ref.read(cartProvider).total);
    });
  }

  @override
  void didUpdateWidget(SaleCheckoutView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout == widget.layout) return;
    _hasMoved = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _hasMoved = false);
    });
  }

  // ---------------------------------------------------------------------------
  // Articles
  // ---------------------------------------------------------------------------

  void _setQuantity(CartItem item, int quantity) {
    if (quantity <= 0) {
      _remove(item);
      return;
    }
    ref.read(cartProvider.notifier).updateQuantity(item.productId, quantity);
  }

  /// Retire une ligne sans confirmation et propose de l'annuler.
  void _remove(CartItem item) {
    final items = ref.read(cartProvider).items;
    final index = items.indexWhere((i) => i.productId == item.productId);
    if (index < 0) return;
    // Lu ici : l'étape peut être fermée quand « Annuler » est touché.
    final cart = ref.read(cartProvider.notifier)..removeItem(item.productId);
    final period = _undoPeriod;
    _showMessage(
      '${item.productName} retiré du panier',
      action: SnackBarAction(
        label: 'Annuler',
        onPressed: () {
          if (period == _undoPeriod) cart.restoreItem(items[index], index);
        },
      ),
    );
  }

  /// Ferme aussitôt « … retiré du panier » : le retrait ne s'annule plus.
  void _endUndo() {
    _undoPeriod++;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..removeCurrentSnackBar();
  }

  Future<void> _editQuantity(CartItem item) async {
    final result = await showQuantitySheet(
      context,
      productName: item.productName,
      unitPrice: item.unitPrice,
      stock: item.availableStock,
      initialQuantity: item.quantity,
      maxQuantity: item.availableStock,
      confirmLabel: 'Mettre à jour le panier',
      discount: item.discount,
      thumbnail: ProductThumbnailById(
        productId: item.productId,
        size: quantitySheetThumbnailSize,
      ),
    );
    if (result case QuantityChosen(:final quantity) when mounted) {
      _setQuantity(item, quantity);
    }
  }

  Future<void> _editItemDiscount(CartItem item) async {
    final result = await showDiscountSheet(
      context,
      title: 'Remise · ${item.productName}',
      gross: item.grossTotal,
      initial: item.discount,
    );
    if (result == null || !mounted) return;
    ref
        .read(cartProvider.notifier)
        .setItemDiscount(item.productId, result.discount);
  }

  Future<void> _clearCart() async {
    final cleared = await confirmClearCart(context, ref);
    if (!cleared || !mounted) return;
    _endUndo();
    widget.onBack();
  }

  // ---------------------------------------------------------------------------
  // Paiement
  // ---------------------------------------------------------------------------

  void _selectMode(PaymentMode mode) {
    final notifier = ref.read(checkoutProvider.notifier);
    switch (mode) {
      case PaymentMode.cash:
        notifier.selectMethod(PaymentMethod.cash);
      case PaymentMode.mobileMoney:
        notifier.pickOperator();
      case PaymentMode.mixed:
        notifier.selectMethod(PaymentMethod.mixed);
    }
  }

  /// Paiement mixte : la part mobile money suit le [total] quand le panier
  /// change (ligne modifiée, remise).
  void _refreshMixed(Decimal total) {
    final draft = ref.read(checkoutProvider);
    if (draft.method != PaymentMethod.mixed || draft.cashReceived == null) {
      return;
    }
    ref.read(checkoutProvider.notifier).splitMixed(draft.cashReceived, total);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    _endUndo();
    try {
      final completed = await ref
          .read(saleSubmissionProvider.notifier)
          .submit();
      if (completed == null || !mounted) return;
      unawaited(HapticFeedback.heavyImpact());
      widget.onCompleted(completed);
    } catch (e) {
      if (!mounted) return;
      if (e is CashRegisterException &&
          e.code == CashRegisterException.noOpenSession) {
        await _openCashSession();
        return;
      }
      _showMessage(errorToFrench(e));
    }
  }

  /// Caisse fermée à la validation : rien n'a été enregistré, panier et
  /// paiement sont gardés. Le commerçant ouvre la caisse puis valide de
  /// nouveau lui-même.
  Future<void> _openCashSession() async {
    final wantsToOpen = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: 'Ouvrez la caisse pour encaisser',
        message:
            'La vente n’a pas été enregistrée. Votre panier est gardé. '
            'Comptez le tiroir, ouvrez la caisse, puis validez de nouveau.',
        actions: [
          PrimaryButton(
            label: 'Ouvrir la caisse',
            onPressed: () => Navigator.of(context).pop(true),
          ),
          SecondaryButton(
            label: 'Plus tard',
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    if (wantsToOpen != true || !mounted) return;
    final opened = await showOpenCashSession(
      context,
      message:
          'Votre panier est gardé : comptez le tiroir, ouvrez la caisse, puis '
          'validez de nouveau.',
    );
    if (opened && mounted) {
      _showMessage('Caisse ouverte. Validez de nouveau la vente.');
    }
  }

  /// Message temporisé, au-dessus de « Valider la vente ».
  void _showMessage(String text, {SnackBarAction? action}) {
    // `null` quand la barre défile, faute de hauteur : rien à éviter.
    final footer = _footerKeys[widget.layout]?.currentContext?.size?.height;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: action,
          margin: footer == null
              ? null
              : EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  footer + AppSpacing.sm,
                ),
        ),
      );
  }

  // ---------------------------------------------------------------------------
  // Affichage
  // ---------------------------------------------------------------------------

  bool get _isCompact => widget.layout == SaleStepLayout.compact;

  double get _margin =>
      widget.layout == SaleStepLayout.panel ? AppSpacing.s20 : AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    ref.listen(
      cartProvider.select((cart) => cart.total),
      (_, total) => _refreshMixed(total),
    );
    final cart = ref.watch(cartProvider);
    final checkout = ref.watch(checkoutProvider);
    final isSubmitting = ref.watch(saleSubmissionProvider);

    return ColoredBox(
      color: AppColors.of(context).canvas,
      // Dans un panneau, la gauche touche le catalogue, pas le bord de l'écran.
      child: SafeArea(
        left: widget.layout != SaleStepLayout.panel,
        // Pendant l'enregistrement, ni le panier ni le paiement ne changent :
        // ni au doigt, ni au clavier.
        child: ExcludeFocus(
          excluding: isSubmitting,
          child: AbsorbPointer(
            absorbing: isSubmitting,
            child: cart.isEmpty
                ? _emptyCart()
                : _isCompact
                ? _twoColumns(cart, checkout, isSubmitting)
                : _StepColumn(
                    header: _header(cart),
                    margin: _margin,
                    gap: AppSpacing.s12,
                    footerKey: _footerKeys[widget.layout],
                    footer: _footer(cart, checkout, isSubmitting),
                    children: [
                      ..._summary(cart),
                      _paymentTitle(),
                      _modeSelector(checkout),
                      _payment(cart, checkout),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// Téléphone en paysage : la vente à gauche, le montant à droite.
  Widget _twoColumns(CartState cart, CheckoutState checkout, bool isBusy) =>
      LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _StepColumn(
                header: _header(cart),
                margin: _margin,
                gap: AppSpacing.sm,
                children: [
                  ..._summary(cart),
                  _paymentTitle(),
                  _modeSelector(checkout),
                ],
              ),
            ),
            VerticalDivider(width: 1, color: AppColors.of(context).border),
            SizedBox(
              width: math.min(370, constraints.maxWidth * 0.49),
              child: _StepColumn(
                header: const SizedBox(height: 14),
                margin: _margin,
                gap: AppSpacing.s12,
                footerKey: _footerKeys[widget.layout],
                footer: _footer(cart, checkout, isBusy),
                children: [_payment(cart, checkout)],
              ),
            ),
          ],
        ),
      );

  Widget _emptyCart() {
    final isPanel = widget.layout == SaleStepLayout.panel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckoutHeader(
          layout: widget.layout,
          onBack: widget.onBack,
          onClear: null,
        ),
        Expanded(
          child: EmptyState(
            icon: AppIcons.receipt,
            title: 'Panier vide',
            message: 'Touchez un produit ou scannez-le pour commencer.',
            actionLabel: isPanel ? 'Retour au panier' : 'Retour au catalogue',
            onAction: widget.onBack,
          ),
        ),
      ],
    );
  }

  Widget _header(CartState cart) => CheckoutHeader(
    layout: widget.layout,
    onBack: widget.onBack,
    onClear: _clearCart,
  );

  /// Articles, total et remise. La remise posée se lit avant le total qu'elle
  /// change ; en paysage, le total reste en tête.
  List<Widget> _summary(CartState cart) {
    final total = CheckoutTotal(cart: cart);
    final discount = CheckoutDiscount(
      cart: cart,
      onEdit: () => editCartDiscount(context, ref),
    );
    final articles = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckoutArticlesRow(
          cart: cart,
          isEditing: _isEditing,
          isCompact: _isCompact,
          onToggle: () => setState(() => _isEditing = !_isEditing),
        ),
        if (_isEditing)
          for (final item in cart.items)
            CartItemTile(
              key: ValueKey(item.productId),
              item: item,
              onQuantityChanged: (quantity) => _setQuantity(item, quantity),
              onEditQuantity: () => _editQuantity(item),
              onEditDiscount: () => _editItemDiscount(item),
              onRemove: () => _remove(item),
            ),
      ],
    );
    if (_isCompact) return [total, articles, discount];
    return cart.discount == null
        ? [articles, total, discount]
        : [articles, discount, total];
  }

  Widget _paymentTitle() => Container(
    constraints: BoxConstraints(
      minHeight: _isCompact ? 0 : AppSpacing.minTapTarget,
    ),
    alignment: Alignment.centerLeft,
    child: Semantics(
      header: true,
      child: Text(
        'Paiement',
        style:
            (_isCompact
                    ? AppTypography.price.copyWith(height: 1.4)
                    : AppTypography.sectionTitle)
                .copyWith(color: AppColors.of(context).textPrimary),
      ),
    ),
  );

  Widget _modeSelector(CheckoutState checkout) => PaymentModeSelector(
    selected: PaymentMode.ofDraft(checkout),
    onSelected: _selectMode,
  );

  Widget _payment(CartState cart, CheckoutState checkout) {
    final notifier = ref.read(checkoutProvider.notifier);
    return ExcludeSemantics(
      excluding: _hasMoved,
      child: SalePaymentSection(
        key: _paymentKey,
        total: cart.total,
        checkout: checkout,
        mode: PaymentMode.ofDraft(checkout),
        onOperatorSelected: notifier.selectMethod,
        onCashChanged: notifier.setCashReceived,
        onMixedCashChanged: (cash) => notifier.splitMixed(cash, cart.total),
      ),
    );
  }

  Widget _footer(CartState cart, CheckoutState checkout, bool isSubmitting) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: switch (widget.layout) {
          SaleStepLayout.page => const EdgeInsets.fromLTRB(16, 10, 16, 10),
          SaleStepLayout.compact => const EdgeInsets.fromLTRB(16, 8, 16, 14),
          SaleStepLayout.panel => const EdgeInsets.fromLTRB(20, 14, 20, 18),
        },
        child: LateTapGuard(
          child: PrimaryButton(
            label: 'Valider la vente',
            height: _isCompact ? 58 : AppSpacing.buttonHeight,
            isLoading: isSubmitting,
            onPressed: checkout.canSubmitFor(cart.total) ? _submit : null,
          ),
        ),
      ),
    );
  }
}

/// Colonne de l'étape : en-tête et bas fixes, contenu qui défile entre les
/// deux.
///
/// Quand il ne reste presque plus de hauteur (clavier ouvert en paysage), tout
/// défile ensemble : le champ et le bouton restent atteignables.
class _StepColumn extends StatelessWidget {
  const _StepColumn({
    required this.header,
    required this.margin,
    required this.gap,
    required this.children,
    this.footer,
    this.footerKey,
  });

  final Widget header;
  final double margin;
  final double gap;
  final List<Widget> children;
  final Widget? footer;

  /// Repère du bas quand il est fixe.
  final Key? footerKey;

  /// En dessous, l'en-tête et le bas ne laissent plus voir le champ.
  static const double minFixedHeight = 250;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isFixed = constraints.maxHeight >= minFixedHeight;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isFixed) header,
          Expanded(
            // Garde la position quand le clavier s'ouvre.
            key: const ValueKey('contenu'),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isFixed) header,
                  Padding(
                    key: const ValueKey('champs'),
                    padding: EdgeInsets.fromLTRB(margin, 0, margin, gap),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: gap,
                      children: children,
                    ),
                  ),
                  if (!isFixed) ?footer,
                ],
              ),
            ),
          ),
          if (isFixed && footer != null)
            KeyedSubtree(key: footerKey, child: footer!),
        ],
      );
    },
  );
}
