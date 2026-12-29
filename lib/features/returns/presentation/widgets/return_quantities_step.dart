import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../domain/entities/returnable_line.dart';
import '../providers/returns_providers.dart';

/// Étape 1 du retour : la quantité rapportée de chaque article vendu.
List<Widget> returnQuantitiesStep(
  BuildContext context, {
  required List<ReturnableLine> lines,
  required ReturnDraftState draft,
  required void Function(String saleItemId, int quantity) onQuantity,
}) => [
  const SectionHeader('Que rapporte le client ?'),
  const SizedBox(height: AppSpacing.sm),
  for (final line in lines)
    _QuantityRow(
      line: line,
      quantity: draft.quantityOf(line.saleItemId),
      onQuantity: (quantity) => onQuantity(line.saleItemId, quantity),
    ),
  const SizedBox(height: AppSpacing.md),
  Text(
    'Touchez + pour chaque article rapporté.',
    style: AppTypography.metaRegular.copyWith(
      color: AppColors.of(context).textSecondary,
    ),
  ),
];

/// Un article vendu : prix, quantité vendue (et déjà rendue), et la quantité
/// rapportée, au plus ce qui reste à rendre.
class _QuantityRow extends StatelessWidget {
  const _QuantityRow({
    required this.line,
    required this.quantity,
    required this.onQuantity,
  });

  final ReturnableLine line;
  final int quantity;
  final ValueChanged<int> onQuantity;

  /// Sous cette largeur, les touches passent sous le nom.
  static const double _minWidth = 300;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final returnable = line.returnableQuantity;
    final meta = AppTypography.metaRegular.copyWith(
      color: colors.textSecondary,
      fontFeatures: AppTypography.tabularFigures,
    );
    final details = [
      formatAmount(line.unitPrice),
      'vendu\u00A0${line.soldQuantity}',
      if (line.returnedQuantity > 0)
        'déjà\u00A0rendu\u00A0${line.returnedQuantity}',
      if (line.discountAmount > Decimal.zero)
        'réduction − ${formatAmount(line.discountAmount)}',
    ].join(', ');
    final description = Row(
      spacing: AppSpacing.s12,
      children: [
        ProductThumbnailById(productId: line.productId, size: 46),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                keepMeasureTogether(line.productName),
                style: AppTypography.bodyStrong.copyWith(
                  height: 1.3,
                  color: colors.textPrimary,
                ),
              ),
              Text(details, style: meta),
            ],
          ),
        ),
      ],
    );
    final control = returnable == 0
        ? Text('Tout rendu', style: meta)
        : Semantics(
            container: true,
            label: 'Quantité rapportée, ${line.productName}',
            child: QuantityStepper(
              quantity: quantity,
              onDecrease: quantity > 0 ? () => onQuantity(quantity - 1) : null,
              onIncrease: quantity < returnable
                  ? () => onQuantity(quantity + 1)
                  : null,
            ),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
        child: LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                  _minWidth
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    description,
                    Align(alignment: Alignment.centerRight, child: control),
                  ],
                )
              : Row(
                  spacing: AppSpacing.s12,
                  children: [
                    Expanded(child: description),
                    control,
                  ],
                ),
        ),
      ),
    );
  }
}
