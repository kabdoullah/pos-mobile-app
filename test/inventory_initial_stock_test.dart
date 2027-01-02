import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_models/stock_movement_dto.dart';
import 'package:mobile/features/inventory/data/models/stock_movement_mappers.dart';
import 'package:mobile/features/inventory/presentation/widgets/stock_movement_tile.dart';

/// Réponse du serveur ; [isInitial] null = serveur plus ancien (champ absent).
Map<String, Object?> _json({bool? isInitial}) => {
  'id': 'm1',
  'store_id': 's1',
  'product_id': 'p1',
  'quantity_delta': 24,
  'reason': 'catalog_update',
  'resulting_stock': 24,
  'sale_id': null,
  'created_by': null,
  'note': null,
  'created_at': '2026-12-27T10:00:00Z',
  'is_initial': ?isInitial,
};

Future<void> _pump(
  WidgetTester tester, {
  bool? isInitial,
  String? productName,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: StockMovementTile(
        movement: StockMovementDto.fromJson(
          _json(isInitial: isInitial),
        ).toDomain(),
        productName: productName,
      ),
    ),
  ),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('stock saisi à la création : « Stock de départ » (UX-05)', (
    tester,
  ) async {
    await _pump(tester, isInitial: true);
    expect(find.text('Stock de départ'), findsOneWidget);
    expect(find.text('Modification du produit'), findsNothing);
    expect(find.text('+\u00A024'), findsOneWidget);
  });

  testWidgets('vraie modification, ou serveur plus ancien : libellé actuel', (
    tester,
  ) async {
    for (final isInitial in [false, null]) {
      await _pump(tester, isInitial: isInitial);
      expect(find.text('Modification du produit'), findsOneWidget);
      expect(find.text('Stock de départ'), findsNothing);
    }
  });
}
