import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../../../core/widgets/key_label.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../domain/entities/return_labels.dart';
import '../../domain/entities/sale_return.dart';
import '../../domain/usecases/create_sale_return_usecase.dart';
import '../providers/returns_providers.dart';

/// Motifs, du plus courant au plus rare.
const _reasons = [
  ReturnReason.wrongProduct,
  ReturnReason.changedMind,
  ReturnReason.saleError,
  ReturnReason.defective,
  ReturnReason.damaged,
  ReturnReason.other,
];

/// Étape 2 du retour : que faire de chaque article, pourquoi il revient et
/// comment on rembourse.
List<Widget> returnRefundStep(
  BuildContext context, {
  required Sale sale,
  required List<ReturnSelection> selections,
  required ReturnDraftState draft,
  required TextEditingController noteController,
  required void Function(String saleItemId, ItemCondition condition)
  onCondition,
  required ValueChanged<ReturnReason> onReason,
  required ValueChanged<String> onNote,
  required ValueChanged<RefundMethod> onRefundMethod,
}) {
  const gap = SizedBox(height: AppSpacing.s12);
  final method = draft.refundMethod;
  return [
    for (final selection in selections) ...[
      _ReturnedItem(selection: selection),
      gap,
      const _Question('Que faire de l’article ?'),
      const SizedBox(height: 10),
      _ConditionKeys(
        selected: selection.condition,
        onSelected: (condition) =>
            onCondition(selection.line.saleItemId, condition),
      ),
      gap,
      selection.condition.restocks
          ? const NoticeBanner(
              tone: StatusTone.success,
              title: 'Sera remis en stock',
            )
          : const NoticeBanner(title: 'Ne sera pas remis en stock'),
      gap,
    ],
    const _Question('Pourquoi ce retour ?'),
    const SizedBox(height: 10),
    Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final reason in _reasons)
          QuickChoiceButton(
            label: reason.label,
            isSelected: draft.reason == reason,
            onTap: () => onReason(reason),
          ),
      ],
    ),
    if (draft.reason == ReturnReason.other) ...[
      gap,
      AppTextField(
        label: 'Précisez le motif (obligatoire)',
        hint: 'Ex. : flacon ouvert',
        controller: noteController,
        errorText: draft.needsNote ? 'Commentaire obligatoire' : null,
        onChanged: onNote,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
      ),
    ],
    gap,
    const _Question('Comment rembourser ?'),
    const SizedBox(height: 10),
    Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final choice in RefundMethod.values)
          QuickChoiceButton(
            label: choice.label,
            isSelected: method == choice,
            onTap: () => onRefundMethod(choice),
          ),
      ],
    ),
    gap,
    NoticeBanner(
      title: toBeginningOfSentenceCase(method.phrase, 'fr_FR'),
      message: [
        if (sale.paymentMethod == PaymentMethod.mixed)
          'Le client avait payé en deux parties : choisissez comment vous le '
              'remboursez.',
        method == RefundMethod.cash
            ? 'La somme sort du tiroir de caisse.'
            : 'Remboursez le client depuis votre téléphone.',
      ].join(' '),
    ),
  ];
}

class _Question extends StatelessWidget {
  const _Question(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: AppTypography.weight(
        AppTypography.price,
        700,
      ).copyWith(color: AppColors.of(context).textPrimary),
    ),
  );
}

/// L'article rapporté, sa quantité et ce qu'on rembourse pour lui.
class _ReturnedItem extends StatelessWidget {
  const _ReturnedItem({required this.selection});

  final ReturnSelection selection;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (:line, :quantity, condition: _) = selection;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          spacing: AppSpacing.s12,
          children: [
            ProductThumbnailById(productId: line.productId, size: 46),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${keepMeasureTogether(line.productName)}, $quantity',
                    style: AppTypography.bodyStrong.copyWith(
                      height: 1.3,
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    formatFcfa(line.refundFor(quantity)),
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
      ),
    );
  }
}

/// Les quatre états, en touches égales, deux par ligne.
class _ConditionKeys extends StatelessWidget {
  const _ConditionKeys({required this.selected, required this.onSelected});

  final ItemCondition selected;
  final ValueChanged<ItemCondition> onSelected;

  @override
  Widget build(BuildContext context) {
    const values = ItemCondition.values;
    return Column(
      spacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < values.length; i += 2)
          Row(
            spacing: AppSpacing.sm,
            children: [
              for (final condition in values.skip(i).take(2))
                Expanded(
                  child: KeySurface(
                    minHeight: 54,
                    isSelected: condition == selected,
                    onTap: () => onSelected(condition),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: KeyLabel(
                      condition.label,
                      style: AppTypography.label.copyWith(
                        color: AppColors.of(context).textPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
