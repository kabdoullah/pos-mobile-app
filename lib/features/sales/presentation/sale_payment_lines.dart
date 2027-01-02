import 'package:decimal/decimal.dart';

import '../domain/entities/payment_method_label.dart';
import '../domain/entities/sale.dart';

/// Montants payés pour [sale], par moyen de paiement. En espèces, le montant
/// reçu : total et monnaie rendue ([change], connue juste après la vente). En
/// deux fois, les deux parts ([mobileMoney]), sans celle qui vaut 0.
List<(String, Decimal)> salePaymentLines(
  Sale sale, {
  Decimal? change,
  Decimal? mobileMoney,
  String cashLabel = 'Espèces',
}) {
  final total = sale.totalAmount;
  switch (sale.paymentMethod) {
    case PaymentMethod.cash:
      return [(cashLabel, total + (change ?? Decimal.zero))];
    case PaymentMethod.orangeMoney || PaymentMethod.mtn || PaymentMethod.wave:
      return [(sale.paymentMethod.label, total)];
    case PaymentMethod.mixed:
      final mobile = mobileMoney ?? Decimal.zero;
      return [
        if (total > mobile || mobile == Decimal.zero)
          ('Espèces', total - mobile),
        if (mobile > Decimal.zero) ('Mobile money', mobile),
      ];
  }
}
