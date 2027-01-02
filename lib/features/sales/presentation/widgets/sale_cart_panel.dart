import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/cart_item.dart';
import '../providers/cart_provider.dart';
import 'sale_cart_bar.dart';

/// Panier à droite du catalogue, quand la place le permet : lignes modifiables,
/// remise sur le total et « Encaisser ». Remplace [SaleCartBar].
class SaleCartPanel extends StatelessWidget {
  /// Crée le panneau.
  const SaleCartPanel({
    required this.cart,
    required this.isRegisterClosed,
    required this.isCompact,
    required this.onIncrease,
    required this.onDecrease,
    required this.onEditQuantity,
    required this.onEditDiscount,
    required this.onClear,
    required this.onCheckout,
    required this.onOpenRegister,
    super.key,
  });

  /// Panier affiché.
  final CartState cart;

  /// Aucune session de caisse ouverte.
  final bool isRegisterClosed;

  /// Téléphone en paysage : lignes serrées, total et bouton sur une ligne ; la
  /// remise reste sur l'écran Encaisser.
  final bool isCompact;

  /// Ajoute une unité ; la page refuse au-delà du stock et le dit.
  final ValueChanged<CartItem> onIncrease;

  /// Retire une unité (à 1 : retire la ligne).
  final ValueChanged<CartItem> onDecrease;

  /// Ouvre la saisie détaillée de la quantité.
  final ValueChanged<CartItem> onEditQuantity;

  /// Ouvre la remise sur le total.
  final VoidCallback onEditDiscount;

  /// Vide le panier.
  final VoidCallback onClear;

  /// Ouvre l'étape Encaisser : à la place du panier sur tablette.
  final VoidCallback onCheckout;

  /// Ouvre la caisse (fond de caisse).
  final VoidCallback onOpenRegister;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final margin = isCompact ? AppSpacing.md : AppSpacing.s20;
    return ColoredBox(
      color: colors.canvas,
      child: SafeArea(
        left: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                margin,
                isCompact ? 10 : AppSpacing.s20,
                margin,
                isCompact ? 0 : AppSpacing.sm,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Panier',
                          style: AppTypography.dialogTitle.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    if (!cart.isEmpty)
                      TextButton(
                        onPressed: onClear,
                        child: const Text('Vider'),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.sm),
                children: [
                  for (final item in cart.items)
                    _CartLine(
                      key: ValueKey(item.productId),
                      item: item,
                      isCompact: isCompact,
                      onIncrease: () => onIncrease(item),
                      onDecrease: () => onDecrease(item),
                      onEditQuantity: () => onEditQuantity(item),
                    ),
                  if (!isCompact || cart.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s12),
                      child: Text(
                        'Touchez un produit pour l’ajouter.',
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Padding(
                padding: isCompact
                    ? const EdgeInsets.fromLTRB(16, 8, 16, 14)
                    : const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: isCompact ? _compactFooter() : _footer(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(double height) => PrimaryButton(
    height: height,
    label: isRegisterClosed ? 'Ouvrir la caisse' : 'Encaisser',
    onPressed: isRegisterClosed
        ? onOpenRegister
        : cart.isEmpty
        ? null
        : onCheckout,
  );

  Widget _compactFooter() => Row(
    spacing: 10,
    children: [
      Expanded(
        child: CartTotal(units: cart.unitCount, total: cart.total),
      ),
      SizedBox(width: 146, child: _button(AppSpacing.buttonHeightSm)),
    ],
  );

  Widget _footer(BuildContext context) {
    final colors = AppColors.of(context);
    final hasDiscount = cart.discount != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!cart.isEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onEditDiscount,
              icon: const Icon(AppIcons.tag),
              label: Text(
                hasDiscount
                    ? 'Remise sur le total : '
                          '−${formatFcfa(cart.discountAmount)}'
                    : 'Remise sur le total',
              ),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          spacing: AppSpacing.s12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total',
                  style: AppTypography.bodyStrong.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  articlesLabel(cart.unitCount),
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: AmountDisplay(amount: cart.total, size: AmountSize.hero),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _button(AppSpacing.buttonHeight),
      ],
    );
  }
}

/// Ligne du panier : nom, total de la ligne, −, la quantité et +.
class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.item,
    required this.isCompact,
    required this.onIncrease,
    required this.onDecrease,
    required this.onEditQuantity,
    super.key,
  });

  final CartItem item;
  final bool isCompact;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onEditQuantity;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final base = isCompact ? AppTypography.meta : AppTypography.bodyStrong;
    final name = AppTypography.weight(
      base,
      600,
    ).copyWith(height: 1.25, color: colors.textPrimary);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: isCompact ? 50 : 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            spacing: isCompact ? AppSpacing.sm : 10,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(keepMeasureTogether(item.productName), style: name),
                    Text(
                      formatAmount(item.lineTotal),
                      semanticsLabel: formatFcfa(item.lineTotal),
                      style: AppTypography.weight(
                        name,
                        800,
                      ).copyWith(fontFeatures: AppTypography.tabularFigures),
                    ),
                    if (item.discount != null)
                      Text(
                        'Remise −${formatFcfa(item.discountAmount)}',
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textSecondary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                  ],
                ),
              ),
              QuantityStepper(
                quantity: item.quantity,
                removeTooltip: 'Retirer ${item.productName}',
                onDecrease: onDecrease,
                onIncrease: onIncrease,
                onValueTap: onEditQuantity,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
