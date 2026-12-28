import 'package:flutter/material.dart';

import '../../../../core/utils/grouped_amount_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/stock_summary.dart';

/// « 9 produits, valeur du stock » et la valeur, au prix de vente. Les
/// compteurs d'alerte sont portés par les filtres.
class StockSummaryHeader extends StatelessWidget {
  /// Crée la ligne.
  const StockSummaryHeader({required this.summary, super.key});

  /// Synthèse à afficher.
  final StockSummary summary;

  @override
  Widget build(BuildContext context) {
    final count = summary.productCount;
    return DefinitionRow(
      label:
          '${groupAmount('$count')} ${count <= 1 ? 'produit' : 'produits'}, valeur du stock',
      value: formatFcfa(summary.stockValue),
    );
  }
}
