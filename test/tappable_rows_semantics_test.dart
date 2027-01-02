import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/inventory/presentation/widgets/stock_product_tile.dart';
import 'package:mobile/features/sales/domain/entities/sale_item_brief.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_tile.dart';

import 'home_harness.dart';

/// Une zone qu'on peut toucher s'annonce comme un bouton : sans ce rôle,
/// VoiceOver et TalkBack la lisent comme un simple texte.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  List<String> tapsWithoutRole(WidgetTester tester) {
    final found = <String>[];
    bool visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      final flags = data.flagsCollection;
      final hasRole =
          flags.isButton ||
          flags.isTextField ||
          flags.isLink ||
          flags.isChecked != CheckedState.none;
      if (data.hasAction(SemanticsAction.tap) && !hasRole) {
        found.add(data.label.replaceAll('\n', ' / '));
      }
      node.visitChildren(visit);
      return true;
    }

    var root = tester.getSemantics(find.byType(Scaffold).first);
    while (root.parent != null) {
      root = root.parent!;
    }
    visit(root);
    return found;
  }

  for (final open in [true, false]) {
    testWidgets('accueil, caisse ${open ? 'ouverte' : 'fermée'}', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      // Tablette : dernières ventes et stock bas sont aussi à l'écran.
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        registerOpen: open,
        size: const Size(1200, 1600),
      );
      expect(find.text('Dernières ventes'), findsOneWidget);
      expect(tapsWithoutRole(tester), isEmpty);
      handle.dispose();
    });
  }

  testWidgets('lignes de l’historique et du stock', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                SaleTile(
                  sale: sale(12, '4500'),
                  items: const [SaleItemBrief(productName: 'Riz', quantity: 1)],
                  onTap: () {},
                ),
                StockProductTile(
                  product: product('Riz', 10),
                  onTap: () {},
                  onAdjust: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tapsWithoutRole(tester), isEmpty);
    handle.dispose();
  });
}
