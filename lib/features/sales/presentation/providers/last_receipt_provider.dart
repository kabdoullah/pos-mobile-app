import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';
import '../../providers/sales_di_providers.dart';

part 'last_receipt_provider.g.dart';

/// Une vente et ses articles, pour remplir un ticket.
typedef SaleReceipt = ({Sale sale, List<CartItem> items});

/// Dernière vente gardée sur ce téléphone, pour l'aperçu du reçu ; `null` s'il
/// n'y en a pas, ou si elle est d'un autre membre et que l'on ne voit que les
/// siennes.
@riverpod
Future<SaleReceipt?> lastReceipt(Ref ref) async {
  final sales = ref.watch(salesRepositoryProvider);
  final author = ref.watch(salesScopeProvider);
  final sale = (await sales.getSales(limit: 1)).firstOrNull;
  if (sale == null || (author != null && sale.performedByMemberId != author)) {
    return null;
  }
  return (sale: sale, items: await sales.watchSaleItems(sale.id).first);
}
