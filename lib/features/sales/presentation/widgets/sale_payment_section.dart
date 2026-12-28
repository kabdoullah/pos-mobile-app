import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/entities/sale.dart';
import '../providers/checkout_provider.dart';
import 'cash_payment_panel.dart';
import 'mixed_payment_panel.dart';
import 'payment_method_selector.dart';

/// Détail du paiement de l'étape Encaisser, sous le choix du mode : montant
/// reçu et monnaie, opérateur mobile money, ou répartition entre les deux.
class SalePaymentSection extends StatelessWidget {
  /// Crée le détail du paiement.
  const SalePaymentSection({
    required this.total,
    required this.checkout,
    required this.mode,
    required this.onOperatorSelected,
    required this.onCashChanged,
    required this.onMixedCashChanged,
    super.key,
  });

  /// Total du panier.
  final Decimal total;

  /// Brouillon de paiement courant.
  final CheckoutState checkout;

  /// Mode affiché.
  final PaymentMode mode;

  /// Choix de l'opérateur mobile money.
  final ValueChanged<PaymentMethod> onOperatorSelected;

  /// Montant reçu en espèces.
  final ValueChanged<Decimal?> onCashChanged;

  /// Espèces d'un paiement mixte.
  final ValueChanged<Decimal?> onMixedCashChanged;

  @override
  Widget build(BuildContext context) => switch (mode) {
    PaymentMode.cash => CashPaymentPanel(
      total: total,
      checkout: checkout,
      onCashChanged: onCashChanged,
    ),
    PaymentMode.mobileMoney => _mobileMoney(context),
    PaymentMode.mixed => MixedPaymentPanel(
      total: total,
      checkout: checkout,
      onCashChanged: onMixedCashChanged,
    ),
  };

  Widget _mobileMoney(BuildContext context) {
    final operator = checkout.isPickingOperator ? null : checkout.method;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        Text(
          'Quel opérateur ?',
          style: AppTypography.bodyStrong.copyWith(
            height: 1.4,
            color: AppColors.of(context).textPrimary,
          ),
        ),
        MobileMoneyOperatorPicker(
          selected: operator,
          onSelected: onOperatorSelected,
        ),
        if (operator != null) MobileMoneyCheckNote(amount: total),
      ],
    );
  }
}
