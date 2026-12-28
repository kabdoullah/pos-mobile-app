import 'dart:async';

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
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/router/main_shell.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/widgets/app_navigation.dart';
import 'package:mobile/core/widgets/app_sheet.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/providers/permissions_provider.dart';
import 'package:mobile/features/auth/presentation/widgets/require_permission.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/catalog/domain/entities/category.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/domain/usecases/create_sale_usecase.dart';
import 'package:mobile/features/sales/presentation/pages/new_sale_page.dart';
import 'package:mobile/features/sales/presentation/pages/sale_checkout_page.dart';
import 'package:mobile/features/sales/presentation/pages/sale_scanner_page.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/providers/checkout_provider.dart';
import 'package:mobile/features/sales/presentation/providers/sales_providers.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_cart_bar.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_cart_panel.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_checkout_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_confirmation_view.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_search_bar.dart';
import 'package:mobile/features/sales/presentation/widgets/sale_step_layout.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';

class _NoAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthUnauthenticated();
}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Ma boutique', isSubjectToVat: false);
}

class _NoPrinter extends Printer {
  @override
  PrinterState build() => const PrinterDisconnected();
}

class _MockCatalog extends Mock implements CatalogRepository {}

class _MockCashRegister extends Mock implements CashRegisterRepository {}

class _MockSales extends Mock implements SalesRepository {}

class _MockCreateSale extends Mock implements CreateSaleUseCase {}

/// Droits de l'opérateur, modifiables pendant un test.
class _Rights extends Notifier<OperatorPermissions> {
  @override
  OperatorPermissions build() => OperatorPermissions.all;

  // ignore: use_setters_to_change_properties
  void change(OperatorPermissions rights) => state = rights;
}

final _rights = NotifierProvider<_Rights, OperatorPermissions>(_Rights.new);

Decimal d(String value) => Decimal.parse(value);

Product _product(String name, {int stock = 24, String price = '2000'}) =>
    Product(
      id: name,
      name: name,
      sellingPrice: d(price),
      currentStock: stock,
      updatedAt: DateTime(2026),
    );

final _coca = _product('Coca-Cola 33cl');
final _eau = _product('Eau 1,5L', price: '500');

/// Assez de produits pour faire défiler le catalogue.
final _catalog = [
  _coca,
  _eau,
  for (var i = 0; i < 60; i++) _product('Produit $i'),
];

final _session = CashSession(
  id: 's1',
  deviceId: 'device-1',
  status: CashSessionStatus.open,
  openingAmount: d('10000'),
  openedAt: DateTime.utc(2026, 11, 10, 8),
  syncStatus: CashSyncStatus.synced,
  serverRecalculated: false,
);

final _sale = Sale(
  id: 'v1',
  receiptNumber: 0,
  totalAmount: d('2000'),
  vatAmount: Decimal.zero,
  discountAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 12, 26),
);

const _tablet = Size(1180, 820);
const _tabletPortrait = Size(820, 1180);
const _phone = Size(390, 844);
const _phoneLandscape = Size(844, 390);

/// iPad en écran partagé, tablette Android en fenêtre étroite.
const _narrow = Size(507, 820);

/// Tablette Android partagée en haut et en bas.
const _flat = Size(1180, 400);

/// L'app autour de « Vendre » : la vraie navigation, les pages de la racine et
/// l'enregistrement d'une vente, sans base ni serveur.
class _App {
  _App(this.tester);

  final WidgetTester tester;
  // ignore: close_sinks — fermés à la fin du test, dans [pump].
  final products = StreamController<List<Product>>.broadcast();
  // ignore: close_sinks
  final register = StreamController<CashSession?>.broadcast();

  /// Retient l'enregistrement d'une vente jusqu'à la fin de ce [Completer].
  Completer<Sale>? pendingSale;
  late final GoRouter router;
  late final ProviderContainer container;

  /// Dernière annonce à Android : `false` = Retour ferme l'app sans prévenir
  /// Flutter.
  bool? handlesBack;

  /// L'app a demandé elle-même sa fermeture.
  bool hasQuit = false;

  Future<void> pump(Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Sans attendre : un flux encore écouté ne finit qu'avec le widget.
    addTearDown(() {
      unawaited(products.close());
      unawaited(register.close());
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'SystemNavigator.setFrameworkHandlesBack':
          handlesBack = call.arguments as bool;
        case 'SystemNavigator.pop':
          hasQuit = true;
      }
      return null;
    });
    // Caméra refusée : le scanner s'ouvre sans monter la caméra.
    const permissions = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    messenger.setMockMethodCallHandler(
      permissions,
      (call) async => switch (call.method) {
        'requestPermissions' => {for (final p in call.arguments as List) p: 0},
        _ => 0,
      },
    );
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(SystemChannels.platform, null)
        ..setMockMethodCallHandler(permissions, null);
    });

    final catalog = _MockCatalog();
    when(catalog.watchProducts).thenAnswer((_) async* {
      yield _catalog;
      yield* products.stream;
    });
    when(
      catalog.watchCategories,
    ).thenAnswer((_) => Stream.value(const <Category>[]));
    final cash = _MockCashRegister();
    when(cash.watchActiveSession).thenAnswer((_) async* {
      yield _session;
      yield* register.stream;
    });
    when(cash.getActiveSession).thenAnswer((_) async => _session);
    final sales = _MockSales();
    when(() => sales.watchSale(any())).thenAnswer((_) => Stream.value(null));
    final createSale = _MockCreateSale();
    when(
      () => createSale(
        items: any(named: 'items'),
        discount: any(named: 'discount'),
        totalAmount: any(named: 'totalAmount'),
        vatAmount: any(named: 'vatAmount'),
        paymentMethod: any(named: 'paymentMethod'),
        cashAmount: any(named: 'cashAmount'),
        mobileMoneyAmount: any(named: 'mobileMoneyAmount'),
        cashSessionId: any(named: 'cashSessionId'),
      ),
    ).thenAnswer((_) => pendingSale?.future ?? Future.value(_sale));

    GoRoute tab(String path, Widget page) =>
        GoRoute(path: path, builder: (_, _) => page);
    router = GoRouter(
      initialLocation: Routes.newSale,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => MainShell(navigationShell: shell),
          branches: [
            for (final route in [
              tab(Routes.home, const Scaffold(body: Text('page Accueil'))),
              // Même garde que dans app_router.dart.
              tab(
                Routes.newSale,
                const RequirePermission(
                  permission: AppPermission.salesCreate,
                  fallback: NoAccessView(),
                  child: NewSalePage(),
                ),
              ),
              tab(Routes.inventory, const Scaffold(body: Text('page Stock'))),
              tab(Routes.salesHistory, const Scaffold()),
              tab(Routes.settings, const Scaffold()),
            ])
              StatefulShellBranch(routes: [route]),
          ],
        ),
        GoRoute(
          path: Routes.saleCheckout,
          builder: (_, _) => const SaleCheckoutPage(),
        ),
        GoRoute(
          path: Routes.saleScanner,
          builder: (_, _) => const SaleScannerPage(),
        ),
        GoRoute(
          path: Routes.bluetoothSetup,
          builder: (_, _) => const Scaffold(body: Text('page Imprimante')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_NoAuth.new),
          permissionsProvider.overrideWith((ref) => ref.watch(_rights)),
          storeConfigProvider.overrideWith(_Store.new),
          printerProvider.overrideWith(_NoPrinter.new),
          isOnlineProvider.overrideWith((ref) => Stream.value(false)),
          pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
          catalogRepositoryProvider.overrideWithValue(catalog),
          cashRegisterRepositoryProvider.overrideWithValue(cash),
          salesRepositoryProvider.overrideWithValue(sales),
          createSaleUseCaseProvider.overrideWithValue(createSale),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    container = ProviderScope.containerOf(
      tester.element(find.byType(NewSalePage)),
    );
  }

  /// Laisse finir les animations. Pendant un enregistrement, l'indicateur
  /// d'attente tourne sans fin : quelques images suffisent.
  Future<void> settle() async {
    if (pendingSale?.isCompleted ?? true) {
      await tester.pumpAndSettle();
      return;
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Cart get cart => container.read(cartProvider.notifier);
  bool get isCartEmpty => container.read(cartProvider).isEmpty;

  Future<void> resize(Size size) async {
    tester.view.physicalSize = size;
    await settle();
  }

  /// Touche un produit du catalogue.
  Future<void> add(Product product) async {
    await tester.tap(
      find
          .descendant(
            of: find.byKey(ValueKey(product.id)).evaluate().isEmpty
                ? find.byType(NewSalePage)
                : find.byKey(ValueKey(product.id)),
            matching: find.text(product.name),
          )
          .first,
      warnIfMissed: false,
    );
    await settle();
  }

  /// Un Coca-Cola au panier, puis « Encaisser ».
  Future<void> openCheckout() async {
    cart.addItem(_coca);
    await settle();
    await tester.tap(find.text('Encaisser'));
    await settle();
  }

  SaleCheckoutView get checkout =>
      tester.widget<SaleCheckoutView>(find.byType(SaleCheckoutView));
  SaleConfirmationView get confirmation =>
      tester.widget<SaleConfirmationView>(find.byType(SaleConfirmationView));

  /// Enregistre la vente comme le fait l'étape Encaisser : la vue est relue à
  /// la fin, où qu'elle soit.
  Future<void> submit() async {
    final completed = await container
        .read(saleSubmissionProvider.notifier)
        .submit();
    if (completed == null) return;
    tester
        .widget<SaleCheckoutView>(
          find.byType(SaleCheckoutView, skipOffstage: false),
        )
        .onCompleted(completed);
  }

  /// Va jusqu'à « Vente enregistrée ».
  Future<void> openConfirmation() async {
    await openCheckout();
    await submit();
    await settle();
    expect(find.byType(SaleConfirmationView), findsOneWidget);
  }

  Future<void> goToTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationItem),
        matching: find.text(label),
      ),
    );
    await settle();
  }

  /// Bouton Retour d'Android. Le système ne prévient Flutter que si l'app a
  /// annoncé qu'elle s'en occupe.
  Future<void> back() async {
    expect(handlesBack, isTrue, reason: 'Android fermerait l’app');
    await tester.binding.handlePopRoute();
    await settle();
    expect(hasQuit, isFalse, reason: 'l’app s’est fermée');
  }

  void expectCartPanel({required bool isEmpty}) {
    expect(find.byType(SaleCartPanel), findsOneWidget);
    expect(find.byType(SaleCheckoutView), findsNothing);
    expect(find.byType(SaleConfirmationView), findsNothing);
    expect(isCartEmpty, isEmpty);
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    registerFallbackValue(PaymentMethod.cash);
    registerFallbackValue(Decimal.zero);
    registerFallbackValue(<CartItem>[]);
  });

  Future<_App> pumpApp(WidgetTester tester, [Size size = _tablet]) async {
    final app = _App(tester);
    await app.pump(size);
    return app;
  }

  group('tablette : les étapes dans le panneau', () {
    testWidgets('Encaisser, retour au panier, vente, nouvelle vente', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      app.expectCartPanel(isEmpty: true);

      await app.openCheckout();
      expect(find.byType(SaleCheckoutPage), findsNothing);
      expect(find.byType(SaleCartPanel), findsNothing);
      expect(app.checkout.layout, SaleStepLayout.panel);
      expect(find.text('Coca-Cola 33cl').hitTestable(), findsWidgets);

      app.checkout.onBack();
      await app.settle();
      app.expectCartPanel(isEmpty: false);

      await tester.tap(find.text('Encaisser'));
      await app.settle();
      await app.submit();
      await app.settle();
      expect(find.byType(SaleCheckoutView), findsNothing);
      expect(app.confirmation.layout, SaleStepLayout.panel);
      expect(app.confirmation.completed.sale.id, 'v1');

      app.confirmation.onNewSale();
      await app.settle();
      app.expectCartPanel(isEmpty: true);
      expect(tester.takeException(), isNull);
    });

    for (final (size, cart, step) in const [
      (_tablet, 372.0, 372.0),
      (_tabletPortrait, 336.0, 352.0),
    ]) {
      testWidgets('largeurs de la maquette, fenêtre $size', (tester) async {
        final app = await pumpApp(tester, size);
        expect(tester.getSize(find.byType(SaleCartPanel)).width, cart);
        await app.openCheckout();
        expect(tester.getSize(find.byType(SaleCheckoutView)).width, step);
        expect(
          tester.getTopRight(find.byType(SaleCheckoutView)).dx,
          size.width,
        );
        await app.submit();
        await app.settle();
        expect(tester.getSize(find.byType(SaleConfirmationView)).width, step);
      });
    }

    testWidgets('pendant Encaisser, le catalogue met le total à jour', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      await app.add(_eau);
      expect(app.container.read(cartProvider).total, d('2500'));
      expect(find.byType(SaleCheckoutView), findsOneWidget);
    });

    testWidgets('après la vente, un produit touché commence la suivante', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openConfirmation();
      await app.add(_eau);
      app.expectCartPanel(isEmpty: false);
      expect(app.cart.quantityOf(_eau.id), 1);
      expect(app.cart.quantityOf(_coca.id), 0);
    });

    testWidgets('après la vente, un article scanné commence la suivante', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openConfirmation();
      await tester.tap(find.text('Scanner'));
      await app.settle();
      expect(find.byType(SaleScannerPage), findsOneWidget);
      app.cart.addItem(_eau);
      await app.settle();
      app.router.pop();
      await app.settle();
      app.expectCartPanel(isEmpty: false);
      expect(tester.takeException(), isNull);
    });

    testWidgets('scanner fermé sans rien scanner : confirmation gardée', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openConfirmation();
      await tester.tap(find.text('Scanner'));
      await app.settle();
      app.router.pop();
      await app.settle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });

    testWidgets('« Encaisser » du scanner ouvre l’étape dans le panneau', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await tester.tap(find.text('Scanner'));
      await app.settle();
      app.cart.addItem(_eau);
      app.router.pop(SaleScannerExit.checkout);
      await app.settle();
      expect(app.checkout.layout, SaleStepLayout.panel);
      expect(find.byType(SaleCheckoutPage), findsNothing);
    });

    testWidgets('fenêtre rétrécie pendant le scan : la page, pas le panneau', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await tester.tap(find.text('Scanner'));
      await app.settle();
      app.cart.addItem(_eau);
      await app.resize(_narrow);
      app.router.pop(SaleScannerExit.checkout);
      await app.settle();
      expect(find.byType(SaleCheckoutPage), findsOneWidget);
    });
  });

  // Les boutons du bas se suivent à la même place d'une étape à l'autre.
  group('double appui : le second ne touche pas l’étape suivante', () {
    /// Deux appuis au même endroit, espacés comme un double appui.
    Future<void> doubleTap(
      _App app,
      String label, {
      required Duration gap,
    }) async {
      final at = app.tester.getCenter(find.text(label).last);
      await app.tester.tapAt(at);
      // L'étape suivante s'affiche entre les deux appuis.
      await app.tester.pump();
      await app.tester.pump(gap ~/ 2);
      await app.tester.pump(gap ~/ 2);
      await app.tester.tapAt(at);
      await app.settle();
    }

    for (final size in const [_tablet, _tabletPortrait, _phone]) {
      for (final gap in const [
        Duration(milliseconds: 100),
        Duration(milliseconds: 350),
      ]) {
        testWidgets('$size, ${gap.inMilliseconds} ms', (tester) async {
          final app = await pumpApp(tester, size);
          app.cart.addItem(_coca);
          await app.settle();

          await doubleTap(app, 'Encaisser', gap: gap);
          expect(find.byType(SaleCheckoutView), findsOneWidget);
          expect(app.isCartEmpty, isFalse, reason: 'vente non demandée');

          await doubleTap(app, 'Valider la vente', gap: gap);
          expect(find.byType(SaleConfirmationView), findsOneWidget);
          expect(app.isCartEmpty, isTrue);

          await tester.tap(find.text('Nouvelle vente'));
          await app.settle();
          expect(find.byType(SaleConfirmationView), findsNothing);
        });
      }
    }
  });

  group('téléphone', () {
    for (final size in const [_phone, _phoneLandscape]) {
      testWidgets('Encaisser ouvre la page ; Vendre prêt au retour, $size', (
        tester,
      ) async {
        final app = await pumpApp(tester, size);
        app.cart.addItem(_coca);
        await app.settle();
        // Deux appuis rapides n'ouvrent qu'une page.
        await tester.tap(find.text('Encaisser'));
        await tester.tap(find.text('Encaisser'), warnIfMissed: false);
        await app.settle();
        expect(
          find.byType(SaleCheckoutPage, skipOffstage: false),
          findsOneWidget,
        );

        // La page enregistre et confirme elle-même : panier vide au retour.
        app.cart.clear();
        app.router.pop();
        await app.settle();
        expect(find.byType(SaleCheckoutPage), findsNothing);
        expect(find.byType(SaleConfirmationView), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(NewSalePage), findsOneWidget);

        await app.add(_eau);
        await tester.tap(find.text('Encaisser'));
        await app.settle();
        expect(find.byType(SaleCheckoutPage), findsOneWidget);
      });
    }
  });

  group('pendant l’enregistrement', () {
    testWidgets('ni ajout, ni scan, ni retour ; rien n’est perdu ensuite', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.pendingSale = Completer();
      final submitted = app.submit();
      // Même image : l'écran n'a pas encore pu se bloquer.
      await tester.tap(find.text(_eau.name), warnIfMissed: false);
      expect(app.cart.quantityOf(_eau.id), 0);
      await app.settle();

      await app.add(_eau);
      await tester.longPress(find.text(_eau.name), warnIfMissed: false);
      await tester.tap(find.text('Scanner'), warnIfMissed: false);
      await app.settle();
      expect(app.container.read(cartProvider).unitCount, 1);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(SaleScannerPage), findsNothing);

      await app.back();
      expect(find.byType(SaleCheckoutView), findsOneWidget);
      app.checkout.onBack();
      await app.settle();
      expect(find.byType(SaleCheckoutView), findsOneWidget);

      app.pendingSale!.complete(_sale);
      await submitted;
      await app.settle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
      await app.add(_eau);
      app.expectCartPanel(isEmpty: false);
      expect(app.container.read(cartProvider).unitCount, 1);
    });

    testWidgets('feuille « Quantité » déjà ouverte : rien n’est ajouté', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.pendingSale = Completer();
      await tester.longPress(find.text(_eau.name));
      await app.settle();
      final submitted = app.submit();
      await app.settle();
      await tester.tap(find.text('Ajouter au panier'));
      await app.settle();
      expect(app.cart.quantityOf(_eau.id), 0);
      app.pendingSale!.complete(_sale);
      await submitted;
      await app.settle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });

    testWidgets('feuille ouverte sur un article du panier : rien ne change', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.pendingSale = Completer();
      await tester.longPress(find.text(_coca.name).first);
      await app.settle();
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byTooltip('Augmenter'),
        ),
      );
      final submitted = app.submit();
      await app.settle();
      await tester.tap(find.text('Mettre à jour le panier'));
      await app.settle();
      expect(app.cart.quantityOf(_coca.id), 1);
      app.pendingSale!.complete(_sale);
      await submitted;
      await app.settle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });

    testWidgets('lignes du panier et « Annuler » : gardés aussi sans voile', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      app.pendingSale = Completer();
      app.cart.addItem(_coca);
      app.cart.addItem(_eau, quantity: 2);
      await app.settle();
      await tester.tap(find.byTooltip('Retirer ${_coca.name}').last);
      await app.settle();
      final panel = tester.widget<SaleCartPanel>(find.byType(SaleCartPanel));
      final undo = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Annuler'),
      );
      final line = app.container.read(cartProvider).items.single;

      // Enregistrement en attente alors que le panier est encore affiché.
      final submitted = app.container
          .read(saleSubmissionProvider.notifier)
          .submit();
      panel
        ..onIncrease(line)
        ..onDecrease(line)
        ..onEditQuantity(line)
        ..onCheckout();
      undo.onPressed!();
      await app.settle();
      final cart = app.container.read(cartProvider);
      expect(cart.items, [line]);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(SaleCheckoutView), findsNothing);
      app.pendingSale!.complete(_sale);
      await submitted;
      await app.settle();
      app.expectCartPanel(isEmpty: true);
    });

    testWidgets('autre onglet entre-temps : la confirmation attend', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.pendingSale = Completer();
      final submitted = app.submit();
      await app.settle();
      await app.goToTab('Stock');
      app.pendingSale!.complete(_sale);
      await submitted;
      await app.settle();
      await app.goToTab('Vendre');
      expect(find.byType(SaleConfirmationView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('échec : l’étape et le panier restent', (tester) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.pendingSale = Completer();
      final submitted = expectLater(app.submit(), throwsStateError);
      await app.settle();
      app.pendingSale!.completeError(StateError('disque plein'));
      await submitted;
      await app.settle();
      expect(find.byType(SaleCheckoutView), findsOneWidget);
      expect(app.cart.quantityOf(_coca.id), 1);
      await app.add(_eau);
      expect(app.cart.quantityOf(_eau.id), 1);
    });
  });

  group('« Annuler » un retrait ne touche jamais la vente suivante', () {
    testWidgets('retrait avant Encaisser', (tester) async {
      final app = await pumpApp(tester);
      app.cart.addItem(_coca);
      app.cart.addItem(_eau);
      await app.settle();
      await tester.tap(find.byTooltip('Retirer ${_eau.name}').last);
      await app.settle();
      expect(find.text('Annuler'), findsOneWidget);
      await tester.tap(find.text('Encaisser'));
      await app.settle();
      expect(find.text('Annuler'), findsNothing);
    });

    testWidgets('retrait avant Encaisser, au téléphone', (tester) async {
      final app = await pumpApp(tester, _phone);
      app.cart.addItem(_coca);
      app.cart.addItem(_eau);
      await app.settle();
      await tester.tap(find.byTooltip('Retirer ${_eau.name}'));
      await app.settle();
      expect(find.text('Annuler'), findsOneWidget);
      await tester.tap(find.text('Encaisser'));
      await app.settle();
      app.cart.clear();
      app.router.pop();
      await app.settle();
      expect(find.text('Annuler'), findsNothing);
    });

    testWidgets('retrait pendant Encaisser', (tester) async {
      final app = await pumpApp(tester);
      app.cart.addItem(_eau);
      await app.openCheckout();
      await tester.tap(find.byTooltip('Retirer ${_eau.name}'));
      await app.settle();
      expect(find.text('Annuler'), findsOneWidget);
      await app.submit();
      await app.settle();
      expect(find.text('Annuler'), findsNothing);
      expect(find.byType(SaleConfirmationView), findsOneWidget);
    });
  });

  group('jamais bloqué', () {
    testWidgets('panier vidé pendant Encaisser : panier vide', (tester) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      await tester.tap(find.byTooltip('Retirer ${_coca.name}'));
      await app.settle();
      app.expectCartPanel(isEmpty: true);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('panier vidé depuis le scanner : panier vide', (tester) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      await tester.tap(find.text('Scanner'));
      await app.settle();
      app.cart.clear();
      await app.settle();
      app.router.pop();
      await app.settle();
      app.expectCartPanel(isEmpty: true);
      expect(tester.takeException(), isNull);
    });

    testWidgets('catalogue vidé : Encaisser reste, et on en sort', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.products.add(const []);
      await app.settle();
      expect(find.byType(SaleCheckoutView), findsOneWidget);
      app.checkout.onBack();
      await app.settle();
      expect(find.byType(SaleCheckoutView), findsNothing);
      expect(find.byType(NewSalePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('catalogue vidé et caisse fermée : confirmation gardée', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openConfirmation();
      app.products.add(const []);
      app.register.add(null);
      await app.settle();
      expect(find.byType(SaleConfirmationView), findsOneWidget);
      app.confirmation.onNewSale();
      await app.settle();
      expect(find.byType(SaleConfirmationView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('caisse fermée pendant Encaisser : l’étape reste, on en sort', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.register.add(null);
      await app.settle();
      expect(find.byType(SaleCheckoutView), findsOneWidget);
      app.checkout.onBack();
      await app.settle();
      app.expectCartPanel(isEmpty: false);
      expect(find.text('Ouvrir la caisse'), findsOneWidget);
    });
  });

  group('changement de taille', () {
    testWidgets('Encaisser : même état, montant gardé, une seule vue', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.container.read(checkoutProvider.notifier).setCashReceived(d('5000'));
      await app.settle();
      final state = tester.state(find.byType(SaleCheckoutView));
      for (final (size, layout) in const [
        (_tabletPortrait, SaleStepLayout.panel),
        (_narrow, SaleStepLayout.page),
        (_flat, SaleStepLayout.compact),
        (_tablet, SaleStepLayout.panel),
      ]) {
        await app.resize(size);
        final reason = '$size';
        expect(
          find.byType(SaleCheckoutView, skipOffstage: false),
          findsOneWidget,
          reason: reason,
        );
        expect(
          tester.state(find.byType(SaleCheckoutView)),
          same(state),
          reason: reason,
        );
        expect(app.checkout.layout, layout, reason: reason);
        expect(
          app.container.read(checkoutProvider).cashReceived,
          d('5000'),
          reason: reason,
        );
        expect(find.byType(SaleCartBar), findsNothing, reason: reason);
        final isAlone = layout != SaleStepLayout.panel;
        expect(
          find.byType(SaleSearchBar),
          isAlone ? findsNothing : findsOneWidget,
          reason: reason,
        );
        if (isAlone) {
          expect(
            tester.getSize(find.byType(SaleCheckoutView)).width,
            tester.getSize(find.byType(NewSalePage)).width,
            reason: reason,
          );
        }
        expect(tester.takeException(), isNull, reason: reason);
      }
    });

    testWidgets('Vente enregistrée : gardée ; puis Encaisser ouvre la page', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openConfirmation();
      final state = tester.state(find.byType(SaleConfirmationView));
      await app.resize(_narrow);
      expect(app.confirmation.layout, SaleStepLayout.page);
      expect(tester.state(find.byType(SaleConfirmationView)), same(state));

      app.confirmation.onNewSale();
      await app.settle();
      expect(find.byType(SaleCartBar), findsOneWidget);
      await app.openCheckout();
      expect(find.byType(SaleCheckoutPage), findsOneWidget);
    });

    testWidgets('étroit puis large : recherche et défilement gardés', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      // Le catalogue, plus haut que l'écran : la seule longue liste.
      ScrollPosition catalogPosition() => tester
          .stateList<ScrollableState>(
            find.descendant(
              of: find.byType(NewSalePage),
              matching: find.byType(Scrollable),
            ),
          )
          .map((state) => state.position)
          .firstWhere((position) => position.maxScrollExtent > 500);
      await app.openCheckout();
      catalogPosition().jumpTo(300);
      await app.resize(_narrow);
      await app.resize(_tablet);
      // La grille se recale sur une rangée (`SaleCatalogView`) ; 0 = perdu.
      expect(catalogPosition().pixels, greaterThan(0));

      final field = find.descendant(
        of: find.byType(SaleSearchBar),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'Produit 7');
      await app.resize(_narrow);
      expect(field, findsNothing);
      await app.resize(_tablet);
      expect(tester.widget<TextField>(field).controller!.text, 'Produit 7');
    });
  });

  group('bouton Retour d’Android', () {
    testWidgets('Encaisser : panier ; Vente enregistrée : panier vide', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      await app.back();
      app.expectCartPanel(isEmpty: false);
      expect(app.handlesBack, isFalse);

      await app.openConfirmation();
      await app.back();
      app.expectCartPanel(isEmpty: true);
    });

    testWidgets('après une feuille ou une page fermée par-dessus', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      // Une feuille de l'étape (remise, reçu), sur le navigateur racine.
      unawaited(
        showAppSheet<void>(
          context: tester.element(find.byType(SaleCheckoutView)),
          builder: (_) => const Text('feuille'),
        ),
      );
      await app.settle();
      await app.back();
      expect(find.text('feuille'), findsNothing);
      expect(find.byType(SaleCheckoutView), findsOneWidget);

      await tester.tap(find.byTooltip('Imprimante'));
      await app.settle();
      await app.back();
      expect(find.text('page Imprimante'), findsNothing);
      expect(find.byType(SaleCheckoutView), findsOneWidget);

      await app.back();
      app.expectCartPanel(isEmpty: false);
    });

    testWidgets('autre onglet : l’étape ne prend pas le Retour, et reste', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await app.openCheckout();
      app.container.read(checkoutProvider.notifier).setCashReceived(d('5000'));
      await app.settle();
      final state = tester.state(find.byType(SaleCheckoutView));
      await app.goToTab('Stock');
      expect(app.handlesBack, isFalse);
      await tester.binding.handlePopRoute();
      await app.settle();

      await app.goToTab('Vendre');
      expect(tester.state(find.byType(SaleCheckoutView)), same(state));
      expect(app.container.read(checkoutProvider).cashReceived, d('5000'));
      app.hasQuit = false;
      await app.back();
      app.expectCartPanel(isEmpty: false);
      // Le montant tapé attend encore, comme au téléphone.
      expect(app.container.read(checkoutProvider).cashReceived, d('5000'));
    });
  });

  testWidgets('droit de vendre retiré : l’étape disparaît avec l’écran', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.openCheckout();
    app.container
        .read(_rights.notifier)
        .change(OperatorPermissions.only(const {AppPermission.catalogView}));
    await app.settle();
    expect(find.byType(NoAccessView), findsOneWidget);
    expect(find.byType(SaleCheckoutView, skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
