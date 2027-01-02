import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/index.dart';
import '../providers/cart_provider.dart';
import 'discount_sheet.dart';

/// Ouvre la remise sur le total du panier, et l'applique.
Future<void> editCartDiscount(BuildContext context, WidgetRef ref) async {
  final cart = ref.read(cartProvider);
  final result = await showDiscountSheet(
    context,
    title: 'Remise sur le total',
    gross: cart.subtotal,
    initial: cart.discount,
  );
  if (result == null || !context.mounted) return;
  ref.read(cartProvider.notifier).setDiscount(result.discount);
}

/// Vide le panier après confirmation. Rend vrai si le panier a été vidé.
Future<bool> confirmClearCart(BuildContext context, WidgetRef ref) async {
  final units = ref.read(cartProvider).unitCount;
  final confirmed = await showConfirmDialog(
    context,
    title: 'Vider le panier ?',
    message:
        '${units == 1 ? 'L’article sera retiré' : 'Les $units articles '
                  'seront retirés'}. Le stock n’est pas modifié.',
    confirmLabel: 'Vider le panier',
    isDangerous: true,
  );
  if (!confirmed || !context.mounted) return false;
  ref.read(cartProvider.notifier).clear();
  return true;
}
