import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/pages/sale_checkout_page.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_checkout_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_view.dart';

import 'sales_checkout_harness.dart';

/// Même structure que l'app : onglets dans une [StatefulShellRoute], page
/// Encaisser sur le navigateur racine.
GoRouter _router() {
  final root = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: root,
    initialLocation: Routes.newSale,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Scaffold(body: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.newSale,
                builder: (context, _) => TextButton(
                  onPressed: () => context.push(Routes.saleCheckout),
                  child: const Text('Vendre'),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.saleCheckout,
        parentNavigatorKey: root,
        builder: (_, _) => const SaleCheckoutPage(),
      ),
    ],
  );
}

void main() {
  setUpAll(() async {
    registerCheckoutFallbacks();
    await initializeDateFormatting('fr_FR');
  });

  testWidgets('Retour après une vente mène à Vendre et ne ferme jamais l’app '
      '(UX-07)', (tester) async {
    // Ce que Flutter annonce à Android : false = le système ferme l'app sans
    // prévenir Flutter. Seule la dernière annonce compte.
    bool? handlesBack;
    final messenger = tester.binding.defaultBinaryMessenger;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
        handlesBack = call.arguments as bool;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final router = _router();
    addTearDown(router.dispose);
    final bench = await pumpCheckout(tester, null, router: router);

    // Deux ventes de suite : la seconde part d'un état déjà utilisé.
    for (var i = 0; i < 2; i++) {
      if (i > 0) addMockupCart(bench.container);
      final pending = Completer<Sale>();
      whenCreateSale(bench.createSale, () => pending.future);
      await tester.tap(find.text('Vendre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valider la vente'));
      await tester.pump();

      // Pendant l'enregistrement, Retour ne quitte ni la page ni l'app.
      expect(handlesBack, isTrue, reason: 'Android fermerait l’app');
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SaleCheckoutView), findsOneWidget);

      pending.complete(checkoutSale(9000));
      await tester.pumpAndSettle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
      expect(handlesBack, isTrue, reason: 'Android fermerait l’app');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SaleCheckoutPage), findsNothing);
      expect(find.text('Vendre'), findsOneWidget);
      expect(bench.container.read(cartProvider).isEmpty, isTrue);
    }
  });
}
