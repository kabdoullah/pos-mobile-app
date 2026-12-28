import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import 'sale_catalog_view.dart';
import 'sale_product_tile.dart';

const double _thumbSize = 46;
const double _gap = AppSpacing.s12;
const double _verticalPadding = 7;
const double _addWidth = 44;
const double _stepperWidth = 44 + 34 + 44;

/// Ligne produit de l'écran Vendre (catalogue et résultats de recherche).
///
/// Toute la ligne ajoute une unité ; l'appui long ouvre la saisie détaillée.
/// Au panier : −, la quantité et +. Le stock n'est mentionné que s'il est bas
/// ou épuisé. Le prix d'achat n'est jamais affiché en caisse (ADR-0009).
class SaleProductRow extends StatelessWidget {
  /// Crée une ligne produit.
  const SaleProductRow({
    required this.product,
    required this.inCart,
    required this.onAdd,
    required this.onDecrease,
    required this.onEditQuantity,
    this.isStacked = false,
    super.key,
  });

  /// Produit affiché.
  final Product product;

  /// Quantité déjà au panier.
  final int inCart;

  /// Ajoute une unité (toute la ligne, ou « + ») ; la page refuse au-delà du
  /// stock et le dit.
  final VoidCallback onAdd;

  /// Retire une unité (à 1 : retire la ligne).
  final VoidCallback onDecrease;

  /// Ouvre la saisie détaillée de la quantité (appui long, chiffre).
  final VoidCallback onEditQuantity;

  /// Texte agrandi sur un petit écran : les touches passent sous le nom.
  final bool isStacked;

  /// Place du nom dans une ligne de [width].
  static double textWidthFor(
    double width, {
    required Product product,
    required int inCart,
    required bool isStacked,
  }) {
    final text = width - _thumbSize - _gap;
    if (isStacked || isOutOfStockForSale(product, inCart)) return text;
    return text - _gap - (inCart > 0 ? _stepperWidth : _addWidth);
  }

  /// Hauteur de la ligne de [product], dont le texte tient sur [textWidth].
  static double heightFor(
    BuildContext context,
    Product product,
    double textWidth, {
    required bool isStacked,
  }) {
    final colors = AppColors.of(context);
    final text =
        measureText(context, _nameSpan(product, colors), textWidth) +
        measureText(context, _priceSpan(product, colors), textWidth);
    final controls = isStacked ? AppSpacing.sm + AppSpacing.minTapTarget : 0;
    // + 1 : le filet du bas.
    return math.max(
      AppSpacing.rowHeight,
      math.max(_thumbSize, text) + controls + 2 * _verticalPadding + 1,
    );
  }

  /// « Reste N » ou « Rupture », seulement quand c'est utile.
  static String? stockNoteOf(Product product) => switch (product.stockLevel) {
    StockLevel.outOfStock => 'Rupture',
    StockLevel.low => 'Reste ${product.currentStock}',
    _ => null,
  };

  static TextSpan _nameSpan(Product product, AppColors colors) => TextSpan(
    text: keepMeasureTogether(product.name),
    style: AppTypography.weight(
      AppTypography.bodyStrong,
      600,
    ).copyWith(height: 1.25, color: colors.textPrimary),
  );

  static TextSpan _priceSpan(Product product, AppColors colors) {
    final style = AppTypography.weight(AppTypography.bodyStrong, 800).copyWith(
      height: 1.25,
      color: colors.textPrimary,
      fontFeatures: AppTypography.tabularFigures,
    );
    final note = stockNoteOf(product);
    return TextSpan(
      style: style,
      children: [
        amountSpan(product.sellingPrice, style),
        if (note != null)
          TextSpan(
            // Espaces insécables après la première : « Reste 4 » reste entier.
            text: '   ${note.replaceAll(' ', '\u00A0')}',
            style: AppTypography.weight(style, 700).copyWith(
              color: product.stockLevel == StockLevel.outOfStock
                  ? colors.error
                  : colors.warning,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final outOfStock = isOutOfStockForSale(product, inCart);

    final controls = outOfStock
        ? null
        : inCart > 0
        ? QuantityStepper(
            quantity: inCart,
            removeTooltip: 'Retirer ${product.name}',
            onDecrease: onDecrease,
            onIncrease: onAdd,
            onValueTap: onEditQuantity,
          )
        : _AddKey(tooltip: 'Ajouter ${product.name}', onPressed: onAdd);

    final description = Row(
      children: [
        ProductThumbnail(product: product, size: _thumbSize),
        const SizedBox(width: _gap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(_nameSpan(product, colors)),
              Text.rich(_priceSpan(product, colors)),
            ],
          ),
        ),
        if (!isStacked && controls != null) ...[
          const SizedBox(width: _gap),
          controls,
        ],
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: outOfStock ? null : onAdd,
          onLongPress: outOfStock ? null : onEditQuantity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
            child: isStacked && controls != null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: AppSpacing.sm,
                    children: [description, controls],
                  )
                : description,
          ),
        ),
      ),
    );
  }
}

/// Touche « + » de 44.
class _AddKey extends StatelessWidget {
  const _AddKey({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: KeySurface(
      edge: 3,
      radius: AppSpacing.radiusFilter,
      minWidth: AppSpacing.minTapTarget,
      onTap: onPressed,
      child: Icon(
        AppIcons.plus,
        size: 20,
        color: AppColors.of(context).textPrimary,
      ),
    ),
  );
}
