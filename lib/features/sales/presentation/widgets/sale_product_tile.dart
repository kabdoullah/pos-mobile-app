import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/key_decoration.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import 'sale_catalog_view.dart';

const _padding = EdgeInsets.fromLTRB(10, 10, 10, 8);
const double _thumbSize = 44;
const double _thumbGap = 10;
const double _footerHeight = 44;
const double _minHeight = 134;

/// Produit de l'écran Vendre en grille : dessin ou photo, nom entier, prix.
///
/// Toucher la tuile ajoute une unité ; l'appui long ouvre la saisie détaillée.
/// Au panier, la tuile est choisie (or pâle, cerclée de cacao) et porte −, la
/// quantité et +. « Reste N » ou « Rupture » seulement quand c'est utile ; en
/// rupture, la tuile est inactive. Le prix d'achat n'est jamais affiché en
/// caisse (ADR-0009).
class SaleProductTile extends StatefulWidget {
  /// Crée une tuile produit.
  const SaleProductTile({
    required this.product,
    required this.inCart,
    required this.onAdd,
    required this.onDecrease,
    required this.onEditQuantity,
    super.key,
  });

  /// Produit affiché.
  final Product product;

  /// Quantité déjà au panier.
  final int inCart;

  /// Ajoute une unité ; la page refuse au-delà du stock et le dit.
  final VoidCallback onAdd;

  /// Retire une unité (à 1 : retire le produit).
  final VoidCallback onDecrease;

  /// Ouvre la saisie détaillée de la quantité.
  final VoidCallback onEditQuantity;

  /// Place du nom dans une tuile de [tileWidth].
  static double textWidthFor(double tileWidth) =>
      tileWidth - _padding.horizontal - _thumbSize - _thumbGap;

  /// Hauteur de la tuile de [product], dont le nom tient sur [textWidth].
  static double heightFor(
    BuildContext context,
    Product product,
    double textWidth,
  ) {
    final text =
        measureText(
          context,
          TextSpan(text: keepMeasureTogether(product.name), style: _nameStyle),
          textWidth,
        ) +
        measureText(
          context,
          const TextSpan(text: '0', style: AppTypography.price),
          textWidth,
        );
    return math.max(
      _minHeight,
      _padding.vertical + math.max(_thumbSize, text) + _footerHeight,
    );
  }

  static final TextStyle _nameStyle = AppTypography.meta.copyWith(height: 1.22);

  @override
  State<SaleProductTile> createState() => _SaleProductTileState();
}

class _SaleProductTileState extends State<SaleProductTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final product = widget.product;
    final inCart = widget.inCart;
    final stock = product.currentStock;
    final outOfStock = isOutOfStockForSale(product, inCart);
    final isLow = stock != null && product.stockLevel == StockLevel.low;

    final description = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductThumbnail(product: product),
        const SizedBox(width: _thumbGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                keepMeasureTogether(product.name),
                style: SaleProductTile._nameStyle.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  amountSpan(
                    product.sellingPrice,
                    AppTypography.price.copyWith(color: colors.textPrimary),
                  ),
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return AnimatedContainer(
      duration: AppMotion.of(context, AppAnimations.addToCart),
      decoration: KeyDecoration.of(
        context,
        state: inCart > 0
            ? KeyState.selected
            : _isPressed
            ? KeyState.pressed
            : KeyState.rest,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: outOfStock ? null : widget.onAdd,
          onLongPress: outOfStock ? null : widget.onEditQuantity,
          onHighlightChanged: (value) => setState(() => _isPressed = value),
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: _padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    enabled: !outOfStock,
                    label: [
                      product.name,
                      formatFcfa(product.sellingPrice),
                      if (outOfStock) 'en rupture',
                      if (isLow) 'reste $stock',
                    ].join(', '),
                    hint: outOfStock ? null : 'Ajoute une unité',
                    onTap: outOfStock ? null : widget.onAdd,
                    onLongPress: outOfStock ? null : widget.onEditQuantity,
                    excludeSemantics: true,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: description,
                    ),
                  ),
                ),
                SizedBox(
                  height: _footerHeight,
                  child: inCart > 0
                      ? QuantityStepper(
                          quantity: inCart,
                          expand: true,
                          removeTooltip: 'Retirer ${product.name}',
                          onDecrease: widget.onDecrease,
                          onIncrease: widget.onAdd,
                          onValueTap: widget.onEditQuantity,
                        )
                      : ExcludeSemantics(
                          child: _Footer(
                            isOutOfStock: outOfStock,
                            remaining: isLow ? stock : null,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Ajouter », et ce qui reste quand le stock est bas ; ou « Rupture ».
class _Footer extends StatelessWidget {
  const _Footer({required this.isOutOfStock, required this.remaining});

  final bool isOutOfStock;
  final int? remaining;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strong = AppTypography.weight(AppTypography.meta, 700);
    return LayoutBuilder(
      // Petite tuile ou grand texte : la ligne rétrécit d'un bloc.
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              if (isOutOfStock)
                Text('Rupture', style: strong.copyWith(color: colors.error))
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(AppIcons.plus, size: 18, color: colors.actionText),
                    Text(
                      'Ajouter',
                      style: strong.copyWith(color: colors.actionText),
                    ),
                  ],
                ),
              if (remaining case final remaining?)
                Text(
                  'Reste $remaining',
                  style: strong.copyWith(color: colors.warning),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un produit épuisé ne se vend plus, sauf s'il est déjà au panier : la ligne
/// doit rester modifiable.
bool isOutOfStockForSale(Product product, int inCart) {
  final stock = product.currentStock;
  return stock != null && stock <= 0 && inCart == 0;
}
