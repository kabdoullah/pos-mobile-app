import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/fcfa_amount_input.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/discount.dart';

/// Résultat de la feuille de réduction : réduction appliquée, ou retrait
/// ([discount] `null`).
typedef DiscountSheetResult = ({Discount? discount});

/// Ouvre la feuille de réduction sur un montant brut [gross] (une ligne du
/// panier ou le sous-total de la vente).
///
/// Retourne `null` si la feuille est fermée sans choix, sinon la réduction à
/// appliquer (ou `discount: null` pour retirer la réduction [initial]).
Future<DiscountSheetResult?> showDiscountSheet(
  BuildContext context, {
  required String title,
  required Decimal gross,
  Discount? initial,
}) {
  return showAppSheet<DiscountSheetResult>(
    context: context,
    builder: (_) =>
        _DiscountSheet(title: title, gross: gross, initial: initial),
  );
}

class _DiscountSheet extends StatefulWidget {
  const _DiscountSheet({
    required this.title,
    required this.gross,
    required this.initial,
  });

  final String title;
  final Decimal gross;
  final Discount? initial;

  @override
  State<_DiscountSheet> createState() => _DiscountSheetState();
}

/// Pourcentages proposés en un appui.
final _percentPresets = [5, 10, 15, 20].map(Decimal.fromInt).toList();

/// Montants (FCFA) proposés en un appui ; ceux qui dépassent le montant brut
/// sont masqués.
final _amountPresets = [500, 1000, 2000, 5000].map(Decimal.fromInt).toList();

class _DiscountSheetState extends State<_DiscountSheet> {
  late DiscountType _type = widget.initial?.type ?? DiscountType.percentage;
  late final _controller = TextEditingController(
    text: widget.initial?.value.toString() ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isPercent => _type == DiscountType.percentage;

  List<Decimal> get _presets => _isPercent
      ? _percentPresets
      : _amountPresets.where((value) => value <= widget.gross).toList();

  /// Valeur saisie, ou `null` si le champ est vide ou invalide.
  Decimal? get _value {
    final text = _controller.text.trim();
    // Montant FCFA : francs entiers, une virgule rend la saisie invalide.
    return _isPercent ? Decimal.tryParse(text) : parseFcfaAmount(text);
  }

  void _setText(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text.trim();
    final value = _value;
    final discount = value == null ? null : Discount(type: _type, value: value);
    final error = text.isEmpty
        ? null
        : !_isPercent && hasDecimalSeparator(text)
        ? fcfaWholeAmountError
        : discount == null
        ? 'Entrez un nombre valide'
        : discount.validate(widget.gross);
    final amount = error == null && discount != null
        ? discount.amountOn(widget.gross)
        : Decimal.zero;
    final canApply = discount != null && error == null;
    final presets = _presets;

    // Tout défile : clavier ouvert, en paysage ou en texte agrandi, chaque
    // commande reste atteignable.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        bottom: false,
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
                  title: widget.title,
                  onClose: () => Navigator.of(context).pop(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.s12,
                  AppSpacing.md,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    SegmentedControl<DiscountType>(
                      segments: const [
                        (value: DiscountType.amount, label: 'Montant'),
                        (value: DiscountType.percentage, label: 'Pourcentage'),
                      ],
                      selected: _type,
                      onChanged: (type) {
                        if (type == _type) return;
                        _type = type;
                        _setText('');
                      },
                    ),
                    if (presets.isNotEmpty)
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final preset in presets)
                            QuickChoiceButton(
                              label: _isPercent
                                  ? '${preset.toBigInt()} %'
                                  : formatAmount(preset),
                              isSelected: preset == value,
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                _setText(preset.toString());
                              },
                            ),
                        ],
                      ),
                    AppTextField(
                      label: 'Remise',
                      large: true,
                      suffixText: _isPercent ? '%' : 'FCFA',
                      errorText: error,
                      controller: _controller,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: _isPercent,
                      ),
                      inputFormatters: _isPercent
                          ? [
                              // Jusqu'à 2 décimales pour un pourcentage (ex.
                              // 12,5).
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d{0,3}([.,]\d{0,2})?'),
                              ),
                              // Virgule française → point décimal.
                              TextInputFormatter.withFunction(
                                (_, next) => next.copyWith(
                                  text: next.text.replaceAll(',', '.'),
                                ),
                              ),
                              LengthLimitingTextInputFormatter(10),
                            ]
                          // Montant : virgule gardée visible pour être refusée,
                          // jamais recollée aux chiffres (« 50,5 » ≠ 505).
                          : fcfaAmountInputFormatters,
                      onChanged: (_) => setState(() {}),
                    ),
                    _PreviewRow(
                      label: 'Remise',
                      amount: amount,
                      negative: true,
                    ),
                    _PreviewRow(
                      label: 'Nouveau total',
                      amount: widget.gross - amount,
                      emphasized: true,
                    ),
                    PrimaryButton(
                      label: 'Appliquer',
                      height: 58,
                      onPressed: canApply
                          ? () =>
                                Navigator.of(context).pop((discount: discount))
                          : null,
                    ),
                    if (widget.initial != null)
                      TextButton(
                        onPressed: () =>
                            Navigator.of(context).pop((discount: null)),
                        child: const Text(
                          'Retirer la remise',
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne de l'aperçu : libellé à gauche, montant à droite, ou dessous si la
/// place manque. Le montant rétrécit au besoin, il n'est jamais coupé.
class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.amount,
    this.negative = false,
    this.emphasized = false,
  });

  final String label;
  final Decimal amount;
  final bool negative;

  /// Résultat du calcul : en gras, montant agrandi.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final showMinus = negative && amount > Decimal.zero;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: emphasized ? 44 : 34),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          children: [
            Text(
              label,
              style: emphasized
                  ? AppTypography.bodyStrong
                  : AppTypography.body.copyWith(color: colors.textSecondary),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${showMinus ? '−' : ''}${formatFcfa(amount)}',
                style:
                    (emphasized
                            ? AppTypography.figureLarge
                            : AppTypography.weight(
                                AppTypography.bodyStrong,
                                800,
                              ))
                        .copyWith(
                          color: colors.textPrimary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
