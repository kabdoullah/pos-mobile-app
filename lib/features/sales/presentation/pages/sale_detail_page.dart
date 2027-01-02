import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/widgets/require_permission.dart';
import '../../domain/entities/sale.dart';
import '../providers/sales_providers.dart';
import '../widgets/print_receipt_button.dart';
import '../widgets/sale_detail_view.dart';

/// Page d'une vente.
///
/// Reçoit la [Sale] via le extra de GoRouter ; le numéro de reçu et les lignes
/// sont suivis en direct dans drift.
class SaleDetailPage extends ConsumerWidget {
  /// Crée une [SaleDetailPage].
  const SaleDetailPage({required this.sale, super.key});

  /// Vente à afficher.
  final Sale sale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Version drift en direct : le numéro de reçu apparaît dès la synchro.
    final sale = ref.watch(saleByIdProvider(this.sale.id)).value ?? this.sale;
    // Caissier (TD-6) : la vente d'un autre membre n'est pas montrée.
    final scope = ref.watch(salesScopeProvider);
    if (scope != null && sale.performedByMemberId != scope) {
      return const Scaffold(
        appBar: PageAppBar(title: 'Vente'),
        body: NoAccessView(),
      );
    }
    return Scaffold(
      appBar: PageAppBar(
        title: saleTitle(sale),
        actions: [PrintReceiptButton(sale: sale)],
      ),
      body: ContentWidth(child: SaleDetailView(sale: sale)),
    );
  }
}
