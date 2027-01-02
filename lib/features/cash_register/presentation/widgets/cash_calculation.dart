import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/cash_session_detail.dart';
import '../../domain/entities/cash_summary.dart';

/// Termes du calcul du tiroir, venus de l'appareil ou du serveur.
class CashFigures {
  /// Chiffres calculés sur l'appareil.
  CashFigures.fromSummary(CashSummary summary)
    : openingAmount = summary.openingAmount,
      cashSales = summary.cashSales,
      cashSalesCount = summary.cashSalesCount,
      cashIn = summary.cashIn,
      cashOut = summary.cashOut,
      cashRefunds = summary.cashRefunds,
      mobileMoneySales = summary.mobileMoneySales,
      expectedAmount = summary.expectedAmount;

  /// Chiffres calculés par le serveur.
  CashFigures.fromServer(CashServerSummary summary)
    : openingAmount = summary.openingAmount,
      cashSales = summary.cashSales,
      cashSalesCount = summary.cashSalesCount,
      cashIn = summary.cashIn,
      cashOut = summary.cashOut,
      cashRefunds = summary.cashRefunds,
      mobileMoneySales = summary.mobileMoneySales,
      expectedAmount = summary.expectedAmount;

  /// Fond de caisse.
  final Decimal openingAmount;

  /// Part espèces des ventes.
  final Decimal cashSales;

  /// Nombre de ventes avec une part espèces.
  final int cashSalesCount;

  /// Entrées d'argent.
  final Decimal cashIn;

  /// Sorties d'argent.
  final Decimal cashOut;

  /// Remboursements en espèces.
  final Decimal cashRefunds;

  /// Ventes mobile money : elles ne sont pas dans le tiroir.
  final Decimal mobileMoneySales;

  /// Montant attendu dans le tiroir.
  final Decimal expectedAmount;

  /// « Ventes en espèces (10) ».
  String get cashSalesLabel => 'Ventes en espèces ($cashSalesCount)';
}

/// « Comment on arrive à ce montant » : le calcul ligne par ligne, puis le
/// mobile money, à part.
class CashCalculation extends StatelessWidget {
  /// Crée le calcul.
  const CashCalculation(this.figures, {super.key});

  /// Termes du calcul.
  final CashFigures figures;

  @override
  Widget build(BuildContext context) {
    final expected = figures.expectedAmount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Comment on arrive à ce montant'),
        CashLine('Fond de caisse', figures.openingAmount),
        CashLine(figures.cashSalesLabel, figures.cashSales, isAdded: true),
        CashLine('Entrées', figures.cashIn, isAdded: true),
        CashLine('Sorties', figures.cashOut, isAdded: false),
        // Sans cette ligne, le total ne serait pas la somme des autres.
        if (figures.cashRefunds > Decimal.zero)
          CashLine('Remboursements', figures.cashRefunds, isAdded: false),
        const DashedRule(),
        DefinitionRow(
          label: 'Dans le tiroir',
          value: formatFcfa(expected),
          emphasized: true,
          valueColor: expected < Decimal.zero
              ? AppColors.of(context).error
              : null,
        ),
        MobileMoneyLine(figures.mobileMoneySales),
      ],
    );
  }
}

/// Ligne du calcul. Le signe est écrit à l'écran, dit en mots par le lecteur
/// d'écran ; la devise, absente pour alléger, est dite aussi.
class CashLine extends StatelessWidget {
  /// Crée la ligne ; [isAdded] : ajouté, retiré, ou `null` sans signe.
  const CashLine(this.label, this.amount, {this.isAdded, super.key});

  /// Libellé.
  final String label;

  /// Montant, positif.
  final Decimal amount;

  /// Ajouté (vrai) ou retiré (faux) du tiroir.
  final bool? isAdded;

  @override
  Widget build(BuildContext context) {
    final (sign, spoken) = switch (isAdded) {
      null => ('', ''),
      true => ('+ ', 'plus '),
      false => ('− ', 'moins '),
    };
    return DefinitionRow(
      label: label,
      value: '$sign${formatAmount(amount)}',
      semanticsLabel: '$label : $spoken${formatFcfa(amount)}',
    );
  }
}

/// « Mobile money, hors tiroir » ; absente sans vente mobile money.
class MobileMoneyLine extends StatelessWidget {
  /// Crée la ligne.
  const MobileMoneyLine(this.amount, {super.key});

  /// Total des ventes mobile money.
  final Decimal amount;

  @override
  Widget build(BuildContext context) => amount <= Decimal.zero
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: DefinitionRow(
            label: 'Mobile money, hors tiroir',
            value: formatFcfa(amount),
          ),
        );
}

/// Ligne du calcul qui s'ouvre sur son détail (coupures comptées, entrées et
/// sorties).
class ExpandableCashLine extends StatefulWidget {
  /// Crée la ligne.
  const ExpandableCashLine({
    required this.label,
    required this.value,
    required this.children,
    this.isInitiallyExpanded = false,
    super.key,
  });

  /// Libellé.
  final String label;

  /// Montant affiché.
  final String value;

  /// Détail.
  final List<Widget> children;

  /// Ouverte dès l'arrivée : le détail contient une anomalie.
  final bool isInitiallyExpanded;

  @override
  State<ExpandableCashLine> createState() => _ExpandableCashLineState();
}

class _ExpandableCashLineState extends State<ExpandableCashLine> {
  late bool _isExpanded = widget.isInitiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _isExpanded,
          child: InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                spacing: 6,
                children: [
                  Expanded(
                    child: Row(
                      spacing: 6,
                      children: [
                        Flexible(
                          child: Text(
                            widget.label,
                            style: AppTypography.body.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        Icon(
                          _isExpanded ? AppIcons.caretUp : AppIcons.caretDown,
                          size: 16,
                          color: colors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    widget.value,
                    style: AppTypography.weight(AppTypography.label, 800)
                        .copyWith(
                          color: colors.textPrimary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_isExpanded) ...[...widget.children, const SizedBox(height: 8)],
      ],
    );
  }
}
