import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/error_mapper.dart';
import '../../../../core/utils/whole_number_input.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../domain/entities/stock_adjustment_reasons.dart';
import '../providers/inventory_providers.dart';

/// Ouvre la feuille d'ajustement de stock d'un produit.
Future<void> showStockAdjustmentSheet(BuildContext context, String productId) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => StockAdjustmentSheet(productId: productId),
  );
}

/// Feuille « Ajuster le stock » : sens (Entrée / Sortie), quantité, nouveau
/// stock visible avant de valider, motif (réception, casse, correction…).
class StockAdjustmentSheet extends ConsumerStatefulWidget {
  /// Crée une [StockAdjustmentSheet].
  const StockAdjustmentSheet({required this.productId, super.key});

  /// Produit concerné par cet ajustement.
  final String productId;

  @override
  ConsumerState<StockAdjustmentSheet> createState() =>
      _StockAdjustmentSheetState();
}

class _StockAdjustmentSheetState extends ConsumerState<StockAdjustmentSheet> {
  late TextEditingController _quantityController;
  late TextEditingController _noteController;
  bool _isEntry = true;

  /// Motif choisi parmi les motifs proposés ; `null` = aucun.
  String? _reason;

  /// « Autre » : le motif s'écrit à la main.
  bool _isOtherReason = false;
  String? _quantityError;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _quantityController.text.trim();
    final quantity = parseWholeQuantity(text);
    if (quantity == null || quantity <= 0) {
      setState(
        () => _quantityError = hasDecimalSeparator(text)
            ? wholeQuantityError
            : 'Entrez une quantité valide',
      );
      return;
    }
    if (!await ensureOnline(context, ref, action: 'L’ajustement du stock') ||
        !mounted) {
      return;
    }
    setState(() {
      _quantityError = null;
      _isLoading = true;
    });

    try {
      final note = _isOtherReason ? _noteController.text.trim() : _reason ?? '';
      await ref
          .read(stockAdjustmentProvider.notifier)
          .submit(
            productId: widget.productId,
            quantityDelta: _isEntry ? quantity : -quantity,
            note: note.isEmpty ? null : note,
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock ajusté avec succès')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorToFrench(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Quantité saisie, `null` si vide ou invalide.
  int? get _quantity {
    final value = parseWholeQuantity(_quantityController.text.trim());
    return value == null || value <= 0 ? null : value;
  }

  void _setQuantity(int quantity) {
    final text = '$quantity';
    _quantityController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _quantityError = null);
  }

  void _setDirection(bool isEntry) {
    if (isEntry == _isEntry) return;
    setState(() {
      _isEntry = isEntry;
      // Les motifs dépendent du sens.
      if (!_reasons.contains(_reason)) _reason = null;
    });
  }

  List<String> get _reasons =>
      _isEntry ? StockAdjustmentReasons.entry : StockAdjustmentReasons.exit;

  /// Choisit [reason], ou le retire s'il l'était déjà ; `null` = « Autre ».
  void _toggleReason(String? reason) => setState(() {
    if (reason == null) {
      _isOtherReason = !_isOtherReason;
      _reason = null;
    } else {
      _isOtherReason = false;
      _reason = _reason == reason ? null : reason;
    }
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final product = ref.watch(stockProductProvider(widget.productId)).value;
    final stock = product?.currentStock;
    final quantity = _quantity;
    final error = _quantityError;

    // Tout défile : clavier ouvert, en paysage ou en texte agrandi, chaque
    // commande reste atteignable.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: AppSpacing.s20,
          bottom: math.max(26, MediaQuery.paddingOf(context).bottom),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              // Moins de marge à droite : la croix s'aligne sur le contenu.
              padding: const EdgeInsets.only(left: AppSpacing.md, right: 6),
              child: AppSheetHeader(
                title: 'Ajuster le stock',
                onClose: _isLoading ? null : () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  if (product != null) _ProductRow(product: product),
                  SegmentedControl<bool>(
                    segments: const [
                      (value: true, label: 'Entrée'),
                      (value: false, label: 'Sortie'),
                    ],
                    selected: _isEntry,
                    onChanged: _setDirection,
                  ),
                  QuantityStepper(
                    quantity: quantity ?? 0,
                    large: true,
                    highlightColor: error == null ? null : colors.error,
                    onDecrease: quantity != null && quantity > 1
                        ? () => _setQuantity(quantity - 1)
                        : null,
                    onIncrease: () => _setQuantity((quantity ?? 0) + 1),
                    field: _quantityField(),
                  ),
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: AppTypography.meta.copyWith(color: colors.error),
                      ),
                    ),
                  Text(
                    'Motif',
                    style: AppTypography.bodyStrong.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final reason in _reasons)
                        QuickChoiceButton(
                          label: reason,
                          isSelected: _reason == reason,
                          onTap: () => _toggleReason(reason),
                        ),
                      QuickChoiceButton(
                        label: 'Autre',
                        isSelected: _isOtherReason,
                        onTap: () => _toggleReason(null),
                      ),
                    ],
                  ),
                  if (_isOtherReason)
                    AppTextField(
                      label: 'Préciser (facultatif)',
                      controller: _noteController,
                      maxLines: 2,
                    ),
                  if (stock != null)
                    _NewStockBanner(
                      stock: stock,
                      delta: quantity == null
                          ? null
                          : _isEntry
                          ? quantity
                          : -quantity,
                    ),
                  PrimaryButton(
                    label: quantity == null
                        ? 'Valider l’ajustement'
                        : _isEntry
                        ? 'Ajouter $quantity au stock'
                        : 'Retirer $quantity du stock',
                    height: 58,
                    onPressed: _isLoading ? null : _submit,
                    isLoading: _isLoading,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quantityField() => Semantics(
    label: 'Quantité',
    child: TextField(
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      controller: _quantityController,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.center,
      style: AppTypography.figureQuantity,
      // Virgule gardée visible pour être refusée, jamais recollée aux chiffres
      // (« 2,5 » ≠ 25).
      inputFormatters: wholeNumberInputFormatters(maxLength: 6),
      onChanged: (_) => setState(() => _quantityError = null),
      // Le cadre du sélecteur suffit : ni fond ni contour.
      decoration: const InputDecoration(
        isDense: true,
        hintText: '0',
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
      ),
    ),
  );
}

/// Produit ajusté et son stock du moment.
class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stock = product.currentStock;
    return MergeSemantics(
      child: Row(
        children: [
          ProductThumbnail(product: product, size: 46),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: AppTypography.bodyStrong.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                if (stock != null)
                  Text(
                    '$stock en stock',
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ce que devient le stock, visible avant de valider.
class _NewStockBanner extends StatelessWidget {
  const _NewStockBanner({required this.stock, required this.delta});

  final int stock;

  /// Variation ; `null` tant qu'aucune quantité n'est saisie.
  final int? delta;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final delta = this.delta;
    final newStock = delta == null ? null : stock + delta;
    final (background, accent) = switch (newStock) {
      null => (colors.surfaceSunken, colors.textPrimary),
      < 0 => (colors.errorSubtle, colors.onErrorSubtle),
      _ => (colors.successSubtle, colors.success),
    };
    return Semantics(
      container: true,
      label: newStock == null
          ? 'Nouveau stock : $stock'
          : 'Nouveau stock : $stock → $newStock',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          children: [
            Text(
              'Nouveau stock',
              style: AppTypography.label.copyWith(color: colors.textPrimary),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Text(
                  '$stock',
                  style: AppTypography.weight(
                    AppTypography.figureLarge,
                    700,
                  ).copyWith(color: colors.textSecondary),
                ),
                if (newStock != null) ...[
                  Icon(
                    AppIcons.caretRight,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                  Text(
                    '$newStock',
                    style: AppTypography.figureBanner.copyWith(color: accent),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
