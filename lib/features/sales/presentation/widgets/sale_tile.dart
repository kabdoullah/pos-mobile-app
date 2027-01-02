import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/payment_method_label.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sale_item_brief.dart';

/// Une vente de l'historique : numéro, heure, articles, paiement et montant ;
/// « En attente de synchro » tant que le reçu n'a pas de numéro.
class SaleTile extends StatelessWidget {
  /// Crée la ligne.
  const SaleTile({
    required this.sale,
    required this.items,
    required this.onTap,
    this.isSelected = false,
    super.key,
  });

  /// Vente affichée.
  final Sale sale;

  /// Articles de la vente (vide si pas encore sur le téléphone).
  final List<SaleItemBrief> items;

  /// Ouvre la vente.
  final VoidCallback onTap;

  /// Vente dont le détail est affiché à côté (tablette).
  final bool isSelected;

  /// Débord de la ligne choisie autour de son contenu : la liste retire
  /// autant de sa marge.
  static const double overhang = 10;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Numéro 0 = pas encore attribué par le serveur : jamais affiché.
    final isSynced = sale.receiptNumber > 0;
    final details = [
      DateFormat.Hm('fr_FR').format(sale.createdAt),
      if (items.isNotEmpty) summarizeSaleItems(items),
      sale.paymentMethod.label,
    ].join(', ');
    final radius = BorderRadius.circular(AppSpacing.radiusKey);
    return Semantics(
      button: true,
      selected: isSelected ? true : null,
      child: Container(
        decoration: isSelected
            ? BoxDecoration(
                color: colors.actionSubtle,
                borderRadius: radius,
                border: Border.all(color: colors.selectedBorder, width: 2),
              )
            : null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: isSelected ? radius : null,
            child: Container(
              constraints: BoxConstraints(minHeight: isSelected ? 60 : 64),
              margin: EdgeInsets.symmetric(
                horizontal: isSelected ? overhang - 2 : overhang,
              ),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: isSelected
                  ? null
                  : BoxDecoration(
                      border: Border(bottom: BorderSide(color: colors.border)),
                    ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSynced ? 'Vente n° ${sale.receiptNumber}' : 'Vente',
                          style: AppTypography.bodyStrong.copyWith(
                            color: colors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        // Jamais coupé : le mode de paiement est à la fin.
                        Text(
                          details,
                          style: AppTypography.metaRegular.copyWith(
                            color: colors.textSecondary,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                        if (!isSynced)
                          Text(
                            'En attente de synchro',
                            style: AppTypography.weight(
                              AppTypography.meta,
                              700,
                            ).copyWith(color: colors.warning),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  // Un montant très long rétrécit : le numéro garde sa place.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 130),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatAmount(sale.totalAmount),
                        semanticsLabel: formatFcfa(sale.totalAmount),
                        style: AppTypography.weight(AppTypography.price, 800)
                            .copyWith(
                              color: colors.textPrimary,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Icon(
                    AppIcons.caretRight,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
