import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/cart_item.dart';

/// Ligne d'article de l'étape Encaisser, modifiable en place : quantité,
/// remise sur la ligne et retrait. Un glissement vers la gauche retire aussi
/// la ligne. Jamais de prix d'achat : l'écran est visible du client.
class CartItemTile extends StatelessWidget {
  /// Crée une ligne d'article.
  const CartItemTile({
    required this.item,
    required this.onQuantityChanged,
    required this.onEditQuantity,
    required this.onEditDiscount,
    required this.onRemove,
    super.key,
  });

  /// Article affiché.
  final CartItem item;

  /// Nouvelle quantité demandée (0 retire la ligne).
  final ValueChanged<int> onQuantityChanged;

  /// Ouvre la saisie détaillée de la quantité.
  final VoidCallback onEditQuantity;

  /// Ouvre la remise sur la ligne.
  final VoidCallback onEditDiscount;

  /// Retire la ligne.
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stock = item.availableStock;
    final atStockLimit = stock != null && item.quantity >= stock;
    final description = _description(colors);
    final stepper = QuantityStepper(
      quantity: item.quantity,
      removeTooltip: 'Retirer ${item.productName}',
      onDecrease: () => onQuantityChanged(item.quantity - 1),
      onIncrease: atStockLimit
          ? null
          : () => onQuantityChanged(item.quantity + 1),
      onValueTap: onEditQuantity,
    );
    final linkStyle = TextButton.styleFrom(padding: EdgeInsets.zero);

    return Dismissible(
      key: ValueKey(item.productId),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: ColoredBox(
        color: colors.errorSubtle,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Icon(AppIcons.trash, color: colors.onErrorSubtle),
          ),
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.canvas,
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Grand texte : la quantité passe sous le nom, qui reste entier.
              if (context.hasLargeText) ...[
                description,
                Align(alignment: Alignment.centerLeft, child: stepper),
              ] else
                Row(
                  spacing: 10,
                  children: [
                    Expanded(child: description),
                    stepper,
                  ],
                ),
              if (atStockLimit)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.xs),
                  child: StatusIndicator(
                    label: 'Stock maximum atteint',
                    tone: StatusTone.warning,
                    wrap: true,
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.md,
                children: [
                  TextButton.icon(
                    onPressed: onEditDiscount,
                    style: linkStyle,
                    icon: const Icon(AppIcons.tag),
                    label: Text(
                      item.discount == null
                          ? 'Remise sur la ligne'
                          : 'Remise sur la ligne : '
                                '−${_fcfa(item.discountAmount)}',
                    ),
                  ),
                  TextButton(
                    onPressed: onRemove,
                    style: linkStyle,
                    child: Text(
                      'Retirer',
                      semanticsLabel: 'Retirer ${item.productName}',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Nom, « 2 × 1 000 FCFA » et total de la ligne.
  Widget _description(AppColors colors) {
    final name = AppTypography.weight(
      AppTypography.bodyStrong,
      600,
    ).copyWith(height: 1.25, color: colors.textPrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(keepMeasureTogether(item.productName), style: name),
        Text(
          '${item.quantity} × ${formatFcfa(item.unitPrice)}',
          style: AppTypography.metaRegular.copyWith(
            color: colors.textSecondary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
        Text(
          _fcfa(item.lineTotal),
          style: AppTypography.weight(
            name,
            800,
          ).copyWith(fontFeatures: AppTypography.tabularFigures),
        ),
      ],
    );
  }

  static String _fcfa(Decimal amount) =>
      keepCurrencyWithAmount(formatFcfa(amount));
}
