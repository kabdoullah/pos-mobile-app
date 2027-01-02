import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/router/main_shell.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/presentation/pages/sales_history_page.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

import 'permission_fixtures.dart';
import 'under_bar_harness.dart';

class _NoAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthUnauthenticated();
}

class _MockSales extends Mock implements SalesRepository {}

Sale _sale(int receipt, String total) => Sale(
  discountAmount: Decimal.zero,
  id: 's$receipt',
  receiptNumber: receipt,
  totalAmount: Decimal.parse(total),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 12, 27, 10),
);

/// Les 5 onglets de l'app, l'Historique réel, et le détail d'une vente sur le
/// navigateur racine.
GoRouter _router() {
  StatefulShellBranch branch(String path, Widget page) => StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (_, _) => page)],
  );
  return GoRouter(
    initialLocation: '/history',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(navigationShell: shell),
        branches: [
          branch('/home', const Text('page accueil')),
          branch('/sell', const Text('page vendre')),
          branch('/stock', const Text('page stock')),
          branch('/history', const SalesHistoryPage()),
          branch('/settings', const Text('page paramètres')),
        ],
      ),
      GoRoute(
        path: Routes.saleDetail,
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.pop(),
            child: const Text('fermer le détail'),
          ),
        ),
      ),
    ],
  );
}

Future<_MockSales> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = _MockSales();
  when(() => repo.watchSalesByDateRange(any(), any())).thenAnswer(
    (_) => Stream.value([_sale(3, '1500'), _sale(2, '900'), _sale(1, '700')]),
  );
  when(
    () => repo.watchSaleItemsByDateRange(any(), any()),
  ).thenAnswer((_) => Stream.value(const {}));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_NoAuth.new),
        allPermissionsOverride,
        salesRepositoryProvider.overrideWithValue(repo),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: _router(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    return initializeDateFormatting('fr_FR');
  });

  testWidgets('quitter l’onglet efface la recherche : tout est visible au '
      'retour (UX-09)', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), '1500');
    await tester.pumpAndSettle();
    expect(
      find.text('1 vente, ${formatAmount(Decimal.fromInt(1500))}'),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Vendre'));
    await tester.pumpAndSettle();
    expect(find.text('page vendre'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Historique'));
    await tester.pumpAndSettle();

    expect(
      find.text('3 ventes, ${formatAmount(Decimal.fromInt(3100))}'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ouvrir une vente puis revenir garde la recherche', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), '1500');
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Vente n° 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fermer le détail'));
    await tester.pumpAndSettle();

    expect(
      find.text('1 vente, ${formatAmount(Decimal.fromInt(1500))}'),
      findsOneWidget,
    );
    expect(find.text('1500'), findsOneWidget);
  });

  testWidgets('la période choisie est gardée en changeant d’onglet', (
    tester,
  ) async {
    final repo = await _pump(tester);
    await tester.tap(find.text('Hier'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Stock'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Historique'));
    await tester.pumpAndSettle();

    final now = clock.now();
    final last = verify(
      () => repo.watchSalesByDateRange(captureAny(), any()),
    ).captured.last;
    expect(last, DateTime(now.year, now.month, now.day - 1));
  });

  testWidgets('après minuit, « Aujourd’hui » et « Hier » avancent d’un jour '
      '(N-3)', (tester) async {
    final repo = await _pump(tester);
    final now = clock.now();
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
    verify(() => repo.watchSalesByDateRange(day(0), day(0))).called(1);

    await tester.pump(const Duration(days: 1));
    await tester.pumpAndSettle();
    verify(() => repo.watchSalesByDateRange(day(1), day(1))).called(1);

    await tester.tap(find.text('Hier'));
    await tester.pumpAndSettle();
    verify(() => repo.watchSalesByDateRange(day(0), day(0))).called(1);
  });

  testWidgets('sous la barre d’iPhone : la dernière vente reste visible', (
    tester,
  ) async {
    await _pump(tester);
    tester.view.physicalSize = const Size(360, 480);
    await expectEndsAboveTabBar(tester, find.byType(CustomScrollView));
  });
}
