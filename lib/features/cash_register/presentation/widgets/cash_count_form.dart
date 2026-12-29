import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../domain/entities/cash_count.dart';
import '../../domain/entities/denomination.dart';
import '../providers/cash_register_providers.dart';

/// Largeur à partir de laquelle billets et pièces tiennent côte à côte.
const double cashCountColumnsFrom = 660;

/// Mémorise le mode de comptage. « Billets et pièces » fait partie de la
/// formule Starter (ADR-0017) : sans elle, l'offre est expliquée.
Future<void> changeCashCountMode(
  BuildContext context,
  WidgetRef ref,
  bool byDenomination,
) async {
  if (byDenomination &&
      !await requireFeature(context, ref, PlanFeature.cashCount)) {
    return;
  }
  if (!context.mounted) return;
  await ref.read(cashCountByDenominationProvider.notifier).set(byDenomination);
}

/// Choix du mode de comptage : billets et pièces, ou total seulement. Le
/// choix est mémorisé par l'appelant.
class CashCountModeSelector extends StatelessWidget {
  /// Crée le sélecteur ; [byDenomination] vrai = billets et pièces.
  const CashCountModeSelector({
    required this.byDenomination,
    required this.onChanged,
    super.key,
  });

  /// Mode courant.
  final bool byDenomination;

  /// Appelé au changement de mode.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedControl<bool>(
    segments: const [
      (value: false, label: 'Total seulement'),
      (value: true, label: 'Billets et pièces'),
    ],
    selected: byDenomination,
    onChanged: onChanged,
  );
}

/// Billets ou pièces à compter (ADR-0016) : une ligne par coupure proposée,
/// avec quantité (− n +, ou saisie au clavier) et sous-total.
///
/// Composant contrôlé : [count] est la seule source de vérité, chaque saisie
/// remonte un nouveau comptage par [onChanged].
class CashCountSection extends StatelessWidget {
  /// Crée la section des billets, ou des pièces si [isBill] est faux.
  const CashCountSection({
    required this.isBill,
    required this.count,
    required this.onChanged,
    this.hasTitle = true,
    super.key,
  });

  /// Billets (vrai) ou pièces (faux).
  final bool isBill;

  /// Comptage affiché.
  final CashCount count;

  /// Appelé avec le comptage modifié.
  final ValueChanged<CashCount> onChanged;

  /// Faux quand la page porte déjà le titre.
  final bool hasTitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (hasTitle) SectionHeader(isBill ? 'Billets' : 'Pièces'),
      // Toujours la liste complète des coupures proposées, même si le
      // comptage repris n'en contient qu'une partie.
      for (final d in fcfaDenominations)
        if (d.isBill == isBill)
          _DenominationRow(
            key: ValueKey(d),
            denomination: d,
            quantity: count.quantityOf(d),
            subtotal: count.subtotalOf(d),
            unusual: count.isUnusual(d),
            onChanged: (q) => onChanged(count.withQuantity(d, q)),
          ),
    ],
  );
}

/// Ligne d'une coupure : valeur, quantité (boutons ou clavier), sous-total,
/// et avertissement non bloquant si la quantité est inhabituelle.
class _DenominationRow extends StatefulWidget {
  const _DenominationRow({
    required this.denomination,
    required this.quantity,
    required this.subtotal,
    required this.unusual,
    required this.onChanged,
    super.key,
  });

  final Denomination denomination;
  final int quantity;
  final Decimal subtotal;
  final bool unusual;
  final ValueChanged<int> onChanged;

  @override
  State<_DenominationRow> createState() => _DenominationRowState();
}

class _DenominationRowState extends State<_DenominationRow> {
  late final TextEditingController _controller = TextEditingController(
    text: _textOf(widget.quantity),
  );

  /// Focus du champ : la ligne en cours de saisie est mise en évidence.
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() {}));
  }

  /// Saisie refusée (au-delà du plafond) ; la quantité précédente est gardée.
  bool _invalid = false;

  static String _textOf(int quantity) => quantity == 0 ? '' : '$quantity';

  @override
  void didUpdateWidget(_DenominationRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Quantité changée par les boutons ou par la reprise d'un comptage : le
    // champ suit, sauf s'il affiche déjà cette valeur (saisie en cours).
    if (CashCount.parseQuantity(_controller.text) != widget.quantity) {
      _controller.text = _textOf(widget.quantity);
      _invalid = false;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onTyped(String text) {
    final quantity = CashCount.parseQuantity(text);
    setState(() => _invalid = quantity == null);
    if (quantity != null && quantity != widget.quantity) {
      widget.onChanged(quantity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final d = widget.denomination;
    final quantity = widget.quantity;
    final kind = d.isBill ? 'billet' : 'pièce';
    final valueLabel = formatAmount(Decimal.fromInt(d.value));
    final isZero = quantity == 0;
    final figures = AppTypography.figureSmall.copyWith(
      color: colors.textPrimary,
      fontFeatures: AppTypography.tabularFigures,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _DenominationBadge(label: valueLabel, isBill: d.isBill),
              const SizedBox(width: AppSpacing.s12),
              QuantityStepper(
                quantity: quantity,
                valueWidth: 46,
                highlightColor: _focusNode.hasFocus
                    ? colors.textPrimary
                    : widget.unusual
                    ? colors.warning
                    : null,
                onDecrease: isZero
                    ? null
                    : () => widget.onChanged(widget.quantity - 1),
                onIncrease: quantity >= CashCount.maxQuantity
                    ? null
                    : () => widget.onChanged(widget.quantity + 1),
                field: Semantics(
                  label: 'Nombre de ${kind}s de $valueLabel',
                  // La case a une largeur fixe : le chiffre grandit peu.
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.2,
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      onChanged: _onTyped,
                      onTapOutside: (_) => _focusNode.unfocus(),
                      keyboardType: TextInputType.number,
                      // « Suivant » passe à la coupure suivante.
                      textInputAction: TextInputAction.next,
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      style: figures,
                      // Sans cadre : le stepper encadre déjà la quantité (les
                      // bordures du thème s'appliqueraient sinon).
                      decoration: InputDecoration(
                        isDense: true,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        hintText: '0',
                        hintStyle: figures,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatAmount(widget.subtotal),
                    semanticsLabel: formatFcfa(widget.subtotal),
                    maxLines: 1,
                    style: AppTypography.weight(AppTypography.label, 800)
                        .copyWith(
                          color: isZero
                              ? colors.textSecondary
                              : colors.textPrimary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                  ),
                ),
              ),
            ],
          ),
          if (_invalid)
            _RowMessage(
              'Quantité invalide : un nombre entier, '
              '${formatAmount(Decimal.fromInt(CashCount.maxQuantity))} '
              'au plus.',
              color: colors.error,
            )
          else if (widget.unusual)
            _RowMessage(
              '$quantity ${kind}s de $valueLabel, soit '
              '${formatFcfa(widget.subtotal)}. Vérifiez la quantité.',
              color: colors.warning,
            ),
        ],
      ),
    );
  }
}

/// La coupure, en forme de billet ou de pièce.
class _DenominationBadge extends StatelessWidget {
  const _DenominationBadge({required this.label, required this.isBill});

  final String label;
  final bool isBill;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      width: 74,
      child: Center(
        child: Container(
          width: isBill ? 74 : 44,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.actionSubtle,
            border: Border.all(color: colors.selectedBorder, width: 2),
            borderRadius: BorderRadius.circular(isBill ? 6 : 22),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style:
                  AppTypography.weight(
                    isBill ? AppTypography.body : AppTypography.meta,
                    800,
                  ).copyWith(
                    fontSize: isBill ? 16 : 14,
                    color: colors.textPrimary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowMessage extends StatelessWidget {
  const _RowMessage(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xs),
    child: Semantics(
      liveRegion: true,
      child: Text(text, style: AppTypography.meta.copyWith(color: color)),
    ),
  );
}

/// Bas du comptage : le total compté, puis « Continuer ».
class CashCountFooter extends StatelessWidget {
  /// Crée la barre.
  const CashCountFooter({
    required this.total,
    required this.onContinue,
    super.key,
  });

  /// Total compté.
  final Decimal total;

  /// Passe à la suite.
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final amount = Semantics(
      container: true,
      liveRegion: true,
      label: 'Total compté : ${formatFcfa(total)}',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total compté',
            style: AppTypography.metaRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              amountSpan(
                total,
                AppTypography.figureBanner.copyWith(
                  fontSize: 27,
                  color: colors.textPrimary,
                ),
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
    final button = PrimaryButton(
      label: 'Continuer',
      height: isShortWindow(context) ? 54 : 58,
      onPressed: onContinue,
    );
    if (context.hasLargeText) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [amount, button],
      );
    }
    return Row(
      spacing: AppSpacing.s12,
      children: [
        Expanded(child: amount),
        SizedBox(width: 158, child: button),
      ],
    );
  }
}
