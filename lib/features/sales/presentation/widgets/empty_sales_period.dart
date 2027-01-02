import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/index.dart';
import '../providers/sales_period.dart';

/// Période sans vente : vendre, ou regarder une période plus large (le
/// calendrier seulement en dernier recours, il double le filtre « Dates »).
class EmptySalesPeriod extends StatelessWidget {
  /// Crée l'état vide.
  const EmptySalesPeriod({
    required this.period,
    required this.canSell,
    required this.onSelect,
    super.key,
  });

  /// Période affichée.
  final SalesPeriod period;

  /// L'utilisateur peut vendre.
  final bool canSell;

  /// Change de période ; `null` = pas d'autre période (caissier).
  final ValueChanged<SalesPeriod>? onSelect;

  @override
  Widget build(BuildContext context) {
    final isToday = period == SalesPeriod.today;
    final next = switch (period) {
      SalesPeriod.today || SalesPeriod.yesterday => SalesPeriod.week,
      SalesPeriod.week => SalesPeriod.month,
      SalesPeriod.month || SalesPeriod.custom => SalesPeriod.custom,
    };
    final canStart = isToday && canSell;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: EmptyState(
        icon: AppIcons.receipt,
        title: switch (period) {
          SalesPeriod.today => 'Aucune vente aujourd’hui',
          SalesPeriod.yesterday => 'Aucune vente hier',
          SalesPeriod.week => 'Aucune vente ces 7 derniers jours',
          SalesPeriod.month => 'Aucune vente ce mois-ci',
          SalesPeriod.custom => 'Aucune vente sur cette période',
        },
        message: isToday
            ? 'Vos ventes du jour apparaîtront ici. Touchez-en une pour '
                  'réimprimer le reçu${onSelect == null ? '' : ' ou faire un retour'}.'
            : 'La boutique était peut-être fermée. Essayez une autre période.',
        actionLabel: canStart ? 'Nouvelle vente' : null,
        actionIcon: AppIcons.plus,
        onAction: canStart
            ? () => StatefulNavigationShell.of(
                context,
              ).goBranch(ShellBranch.sale.index)
            : null,
        moreActions: [
          if (onSelect case final onSelect?)
            SecondaryButton(
              label: switch (next) {
                SalesPeriod.week => 'Voir les 7 derniers jours',
                SalesPeriod.month => 'Voir ce mois-ci',
                _ => 'Choisir des dates',
              },
              onPressed: () => onSelect(next),
            ),
        ],
      ),
    );
  }
}
