import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/utils/whole_number_input.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/discount.dart';
import 'choice_row.dart';

/// Choix fait dans la feuille de quantité.
sealed class QuantitySheetResult {
  const QuantitySheetResult();
}

/// Quantité validée.
final class QuantityChosen extends QuantitySheetResult {
  /// Crée le résultat pour [quantity].
  const QuantityChosen(this.quantity);

  /// Quantité choisie.
  final int quantity;
}

/// Ligne retirée du panier (bouton proposé seulement avec `removeLabel`).
final class QuantityRemoved extends QuantitySheetResult {
  /// Crée le résultat « retirer ».
  const QuantityRemoved();
}

/// Côté de l'image du produit dans la feuille.
const double quantitySheetThumbnailSize = 52;

/// Quantités proposées en un appui (celles au-delà du stock sont masquées).
const _quantityPresets = [1, 5, 10, 25];

/// Ouvre la feuille de quantité (`null` si fermée sans valider) : la quantité
/// se règle avec [-]/[+], se tape au clavier ou se choisit parmi 1, 5, 10, 25.
///
/// [maxQuantity] `null` = pas de limite de stock. [discount] est la réduction
/// actuelle de la ligne, prise en compte dans le total affiché.
/// [removeLabel] ajoute un bouton qui retire la ligne ([QuantityRemoved]).
/// [thumbnail] : image du produit, de [quantitySheetThumbnailSize].
Future<QuantitySheetResult?> showQuantitySheet(
  BuildContext context, {
  required String productName,
  required Decimal unitPrice,
  required String confirmLabel,
  int initialQuantity = 1,
  int? maxQuantity,
  int? stock,
  Discount? discount,
  String? removeLabel,
  Widget? thumbnail,
}) {
  return showAppSheet<QuantitySheetResult>(
    context: context,
    builder: (_) => _QuantitySheet(
      productName: productName,
      unitPrice: unitPrice,
      confirmLabel: confirmLabel,
      initialQuantity: initialQuantity,
      maxQuantity: maxQuantity,
      stock: stock,
      discount: discount,
      removeLabel: removeLabel,
      thumbnail: thumbnail,
    ),
  );
}

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({
    required this.productName,
    required this.unitPrice,
    required this.confirmLabel,
    required this.initialQuantity,
    required this.maxQuantity,
    required this.stock,
    required this.discount,
    required this.removeLabel,
    required this.thumbnail,
  });

  final Widget? thumbnail;

  final String? removeLabel;
  final String productName;
  final Decimal unitPrice;
  final String confirmLabel;
  final int initialQuantity;
  final int? maxQuantity;
  final int? stock;
  final Discount? discount;

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  late final _controller = TextEditingController(
    text: '${widget.initialQuantity}',
  );

  /// Quantité saisie ; `null` si le champ est vide ou vaut 0.
  late int? _quantity = widget.initialQuantity;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Vrai si la saisie contient une virgule ou un point (quantité refusée).
  bool _hasSeparator = false;

  void _onTyped(String text) {
    final value = parseWholeQuantity(text);
    setState(() {
      _hasSeparator = hasDecimalSeparator(text);
      _quantity = value == null || value <= 0 ? null : value;
    });
  }

  /// Applique une quantité venant des boutons [-]/[+] au champ.
  void _step(int quantity) {
    _controller.value = TextEditingValue(
      text: '$quantity',
      selection: TextSelection.collapsed(offset: '$quantity'.length),
    );
    setState(() {
      _hasSeparator = false;
      _quantity = quantity;
    });
  }

  /// Message sous la quantité, sinon `null`.
  String? _errorFor(int? quantity, int? max) {
    if (_hasSeparator) return wholeQuantityError;
    if (quantity == null) return 'Saisissez une quantité';
    if (max != null && quantity > max) return 'Stock disponible : $max';
    return null;
  }

  void _confirm() {
    final quantity = _quantity;
    if (quantity == null || _errorFor(quantity, widget.maxQuantity) != null) {
      return;
    }
    Navigator.of(context).pop(QuantityChosen(quantity));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final max = widget.maxQuantity;
    final quantity = _quantity;
    final error = _errorFor(quantity, max);
    final gross = widget.unitPrice * Decimal.fromInt(quantity ?? 0);
    final discountAmount =
        widget.discount?.fitTo(gross)?.amountOn(gross) ?? Decimal.zero;
    final presets = [
      for (final preset in _quantityPresets)
        if (max == null || preset <= max) preset,
    ];
    final stock = widget.stock;

    return Padding(
      // Le clavier numérique ne doit pas masquer le bouton de validation.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHeader(
                title: 'Quantité',
                onClose: () => Navigator.of(context).pop(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                child: Row(
                  children: [
                    if (widget.thumbnail case final thumbnail?) ...[
                      thumbnail,
                      const SizedBox(width: AppSpacing.s12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            keepMeasureTogether(widget.productName),
                            style: AppTypography.bodyStrong,
                          ),
                          Text(
                            [
                              '${formatFcfa(widget.unitPrice)} l’unité',
                              if (stock != null) '$stock en stock',
                            ].join(', '),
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
              QuantityStepper(
                quantity: quantity ?? 0,
                large: true,
                largeHeight: 72,
                onDecrease: quantity != null && quantity > 1
                    ? () => _step(
                        max != null && quantity > max ? max : quantity - 1,
                      )
                    : null,
                onIncrease: max == null || (quantity ?? 0) < max
                    ? () => _step((quantity ?? 0) + 1)
                    : null,
                field: Semantics(
                  label: 'Quantité',
                  child: TextField(
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    textAlign: TextAlign.center,
                    style: AppTypography.figureQuantity,
                    // Virgule gardée visible pour être refusée, jamais
                    // recollée aux chiffres (« 2,5 » ≠ 25).
                    inputFormatters: wholeNumberInputFormatters(maxLength: 5),
                    // Un appui sélectionne tout : la saisie remplace la valeur.
                    onTap: () => _controller.selection = TextSelection(
                      baseOffset: 0,
                      extentOffset: _controller.text.length,
                    ),
                    onChanged: _onTyped,
                    onSubmitted: (_) => _confirm(),
                    // Le cadre du stepper suffit : ni fond ni contour.
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: '0',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                    ),
                  ),
                ),
              ),
              if (error != null || (max != null && quantity == max)) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  error ?? 'Stock disponible atteint',
                  style: AppTypography.meta.copyWith(
                    color: error == null ? colors.textSecondary : colors.error,
                  ),
                ),
              ],
              if (presets.length > 1) ...[
                const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                ChoiceRow<int>(
                  choices: [
                    for (final preset in presets)
                      (value: preset, label: '$preset'),
                  ],
                  selected: quantity,
                  onSelected: _step,
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _LineTotal(
                total: gross - discountAmount,
                discountAmount: discountAmount,
              ),
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(
                label: widget.confirmLabel,
                height: 58,
                onPressed: error == null ? _confirm : null,
              ),
              if (widget.removeLabel case final removeLabel?) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pop(const QuantityRemoved()),
                  icon: const Icon(AppIcons.trash),
                  label: Text(removeLabel),
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// « Total de la ligne », réduction de la ligne déduite.
class _LineTotal extends StatelessWidget {
  const _LineTotal({required this.total, required this.discountAmount});

  final Decimal total;
  final Decimal discountAmount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: AppSpacing.s12,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              discountAmount > Decimal.zero
                  ? 'Total de la ligne (remise '
                        '−${formatAmount(discountAmount)})'
                  : 'Total de la ligne',
              style: AppTypography.bodyStrong.copyWith(
                color: colors.textPrimary,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(formatFcfa(total), style: AppTypography.figureLarge),
            ),
          ),
        ],
      ),
    );
  }
}
