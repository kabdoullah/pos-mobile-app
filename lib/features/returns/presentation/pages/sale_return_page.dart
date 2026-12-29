import 'package:flutter/material.dart';

import '../../../sales/domain/entities/sale.dart';
import '../../../sales/presentation/widgets/sale_step_layout.dart';
import '../widgets/sale_return_view.dart';

/// Page du retour d'articles d'une vente (téléphone).
class SaleReturnPage extends StatelessWidget {
  /// Crée une [SaleReturnPage].
  const SaleReturnPage({required this.sale, super.key});

  /// Vente d'origine.
  final Sale sale;

  @override
  Widget build(BuildContext context) => SaleReturnView(
    sale: sale,
    layout: SaleStepLayout.page,
    onClose: () => Navigator.of(context).pop(),
  );
}
