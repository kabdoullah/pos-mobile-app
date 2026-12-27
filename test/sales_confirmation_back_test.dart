import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_sheet.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

class _MockSales extends Mock implements SalesRepository {}

class _NoPrinter extends Printer {
  @override
  PrinterState build() => const PrinterDisconnected();
}

final _sale = Sale(
  id: 'v1',
  receiptNumber: 19,
  totalAmount: Decimal.parse('3025'),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 12, 26),
  discountAmount: Decimal.zero,
);

/// Même structure que l'app : onglets dans une [StatefulShellRoute], écran
/// Encaisser sur le navigateur racine, confirmation ouverte à son retour.
GoRouter _router() {
  final root = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: root,
    initialLocation: '/sale',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Scaffold(body: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sale',
                builder: (context, _) => TextButton(
                  onPressed: () async {
                    final done = await context.push<bool>('/checkout');
                    if (done != true || !context.mounted) return;
                    await showSaleConfirmationSheet(
                      context,
                      sale: _sale,
                      items: const [],
                      change: Decimal.zero,
                    );
                  },
                  child: const Text('Encaisser'),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: root,
        builder: (context, _) => TextButton(
          onPressed: () => context.pop(true),
          child: const Text('Valider'),
        ),
      ),
    ],
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('Retour juste après un encaissement ferme la feuille, pas l’app '
      '(UX-07)', (tester) async {
    // Ce que Flutter annonce à Android : false = le système ferme l'app sans
    // prévenir Flutter. Seule la dernière annonce compte.
    bool? handlesBack;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          handlesBack = call.arguments as bool;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repository = _MockSales();
    when(
      () => repository.watchSale(any()),
    ).thenAnswer((_) => Stream.value(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          salesRepositoryProvider.overrideWithValue(repository),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          printerProvider.overrideWith(_NoPrinter.new),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: _router(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Deux ventes de suite : la seconde part d'un état déjà utilisé.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Encaisser'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      expect(find.text('Vente enregistrée'), findsOneWidget);
      expect(handlesBack, isTrue, reason: 'Android fermerait l’app');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Vente enregistrée'), findsNothing);
      expect(find.text('Encaisser'), findsOneWidget);
    }
  });
}
