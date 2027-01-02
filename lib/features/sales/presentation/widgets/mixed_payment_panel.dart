import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/index.dart';
import '../providers/checkout_provider.dart';
import 'amount_input.dart';

/// Paiement mixte : espèces reçues ; le reste, payé en mobile money, se
/// calcule seul. L'opérateur n'est pas demandé : une vente mixte ne
/// l'enregistre pas.
class MixedPaymentPanel extends StatelessWidget {
  /// Crée le panneau mixte.
  const MixedPaymentPanel({
    required this.total,
    required this.checkout,
    required this.onCashChanged,
    super.key,
  });

  /// Total du panier.
  final Decimal total;

  /// Brouillon de paiement courant.
  final CheckoutState checkout;

  /// Nouvelles espèces reçues.
  final ValueChanged<Decimal?> onCashChanged;

  @override
  Widget build(BuildContext context) {
    final mobile = checkout.mobileMoney;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        AmountInput(
          label: 'Espèces reçues',
          value: checkout.cashReceived,
          errorText: checkout.cashErrorFor(total),
          onChanged: onCashChanged,
          large: true,
          // Reste en mobile money.
          visibleBelow: 100,
        ),
        if (mobile != null && mobile > Decimal.zero) ...[
          AmountBanner(
            label: 'Reste en mobile money',
            amount: mobile,
            tone: StatusTone.warning,
          ),
          MobileMoneyCheckNote(amount: mobile),
        ],
      ],
    );
  }
}

/// Rappel avant de valider un paiement mobile money : vérifier le SMS de
/// réception de [amount].
class MobileMoneyCheckNote extends StatelessWidget {
  /// Crée le rappel.
  const MobileMoneyCheckNote({required this.amount, super.key});

  /// Montant attendu en mobile money.
  final Decimal amount;

  @override
  Widget build(BuildContext context) => NoticeBanner(
    title: 'Avant de valider',
    message:
        'Vérifiez sur votre téléphone le SMS de réception de '
        '${keepCurrencyWithAmount(formatFcfa(amount))}.',
  );
}
