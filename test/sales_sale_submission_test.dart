import 'dart:async';
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/database/app_database.dart'
    show AppDatabase, ProductsCompanion;
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/domain/usecases/create_sale_usecase.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/sales/presentation/providers/checkout_provider.dart';
import 'package:mobile/features/sales/presentation/providers/sales_providers.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreateSaleUseCase extends Mock implements CreateSaleUseCase {}

class _MockCashRegister extends Mock implements CashRegisterRepository {}

/// Compte les synchros demandées, sans rien envoyer.
class _CountingSync extends SyncOrchestrator {
  int calls = 0;

  @override
  SyncStatus build() => const SyncStatusIdle();

  @override
  Future<void> syncNow({bool forceFullPull = false}) async => calls++;
}

/// Compte les appels au serveur, tous refusés.
class _NoNetwork extends Interceptor {
  int calls = 0;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    calls++;
    handler.reject(DioException(requestOptions: options));
  }
}

/// Caisse ouverte : l'encaissement l'exige (`cash_register_guards_test.dart`).
final _openSession = CashSession(
  id: 'session-1',
  deviceId: 'device-1',
  status: CashSessionStatus.open,
  openingAmount: Decimal.zero,
  openedAt: DateTime.utc(2026),
  syncStatus: CashSyncStatus.synced,
  serverRecalculated: false,
);

Decimal d(String value) => Decimal.parse(value);

final _coca = Product(
  id: 'p1',
  name: 'Coca-Cola 33cl',
  sellingPrice: d('1000'),
  updatedAt: DateTime(2026),
);

Sale _sale() => Sale(
  id: 'sale-1',
  receiptNumber: 0,
  totalAmount: d('2000'),
  vatAmount: Decimal.zero,
  discountAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026),
);

void main() {
  late _MockCreateSaleUseCase useCase;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(PaymentMethod.cash);
    registerFallbackValue(Decimal.zero);
    registerFallbackValue(<CartItem>[]);
  });

  When<Future<Sale>> whenCreateSale() => when(
    () => useCase(
      items: any(named: 'items'),
      discount: any(named: 'discount'),
      totalAmount: any(named: 'totalAmount'),
      vatAmount: any(named: 'vatAmount'),
      paymentMethod: any(named: 'paymentMethod'),
      cashAmount: any(named: 'cashAmount'),
      mobileMoneyAmount: any(named: 'mobileMoneyAmount'),
      cashSessionId: any(named: 'cashSessionId'),
    ),
  );

  setUp(() {
    useCase = _MockCreateSaleUseCase();
    final cash = _MockCashRegister();
    when(cash.getActiveSession).thenAnswer((_) async => _openSession);
    container = ProviderContainer(
      overrides: [
        createSaleUseCaseProvider.overrideWithValue(useCase),
        cashRegisterRepositoryProvider.overrideWithValue(cash),
        isOnlineProvider.overrideWith((ref) => Stream.value(false)),
      ],
    );
    addTearDown(container.dispose);
    // Comme l'écran de caisse : panier et brouillon de paiement observés.
    container
      ..listen(cartProvider, (_, _) {})
      ..listen(checkoutProvider, (_, _) {});
    container.read(cartProvider.notifier).addItem(_coca, quantity: 2);
  });

  SaleSubmission submission() =>
      container.read(saleSubmissionProvider.notifier);

  test('enregistre la vente, vide le panier et rend la monnaie', () async {
    whenCreateSale().thenAnswer((_) async => _sale());
    container.read(checkoutProvider.notifier).setCashReceived(d('5000'));

    final completed = await submission().submit();

    expect(completed?.sale.id, 'sale-1');
    expect(completed?.items.single.quantity, 2);
    expect(completed?.change, d('3000'));
    expect(container.read(cartProvider).isEmpty, isTrue);
    expect(container.read(checkoutProvider).cashReceived, isNull);
    expect(container.read(saleSubmissionProvider), isFalse);
    verify(
      () => useCase(
        items: any(named: 'items'),
        discount: any(named: 'discount'),
        totalAmount: d('2000'),
        vatAmount: Decimal.zero,
        paymentMethod: PaymentMethod.cash,
        // Hors paiement mixte, pas de ventilation des montants.
        cashAmount: null,
        mobileMoneyAmount: null,
        cashSessionId: 'session-1',
      ),
    ).called(1);
  });

  test('ne fait rien si le paiement est incomplet', () async {
    container.read(checkoutProvider.notifier).setCashReceived(d('1000'));

    expect(await submission().submit(), isNull);
    expect(container.read(cartProvider).isEmpty, isFalse);
    verifyNever(
      () => useCase(
        items: any(named: 'items'),
        totalAmount: any(named: 'totalAmount'),
        vatAmount: any(named: 'vatAmount'),
        paymentMethod: any(named: 'paymentMethod'),
      ),
    );
  });

  test('ignore un second appui pendant l’encaissement', () async {
    final pending = Completer<Sale>();
    whenCreateSale().thenAnswer((_) => pending.future);

    final first = submission().submit();
    expect(container.read(saleSubmissionProvider), isTrue);
    expect(await submission().submit(), isNull);

    pending.complete(_sale());
    expect(await first, isNotNull);
    verify(
      () => useCase(
        items: any(named: 'items'),
        discount: any(named: 'discount'),
        totalAmount: any(named: 'totalAmount'),
        vatAmount: any(named: 'vatAmount'),
        paymentMethod: any(named: 'paymentMethod'),
        cashAmount: any(named: 'cashAmount'),
        mobileMoneyAmount: any(named: 'mobileMoneyAmount'),
        cashSessionId: any(named: 'cashSessionId'),
      ),
    ).called(1);
  });

  test('en cas d’échec, garde le panier et propage l’erreur', () async {
    whenCreateSale().thenThrow(StateError('disque plein'));

    await expectLater(submission().submit(), throwsStateError);
    expect(container.read(cartProvider).isEmpty, isFalse);
    expect(container.read(saleSubmissionProvider), isFalse);
  });

  // Du panier à la base locale : seuls la caisse et le réseau sont simulés.
  group('écriture locale', () {
    late AppDatabase db;
    late _CountingSync sync;
    late _NoNetwork network;
    late _MockCashRegister cash;
    late ProviderContainer container;

    Future<void> start({required bool online}) async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              id: 'p1',
              name: 'Coca-Cola 33cl',
              sellingPrice: '1000',
              currentStock: const Value(10),
              updatedAt: DateTime(2026),
            ),
          );
      sync = _CountingSync();
      network = _NoNetwork();
      cash = _MockCashRegister();
      when(cash.getActiveSession).thenAnswer((_) async => _openSession);
      container = ProviderContainer(
        overrides: [
          salesRepositoryProvider.overrideWithValue(
            SalesRepositoryImpl(
              db: db,
              syncQueue: SyncQueueRepository(db: db),
              dio: Dio()..interceptors.add(network),
            ),
          ),
          cashRegisterRepositoryProvider.overrideWithValue(cash),
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
          syncOrchestratorProvider.overrideWith(() => sync),
        ],
      );
      addTearDown(container.dispose);
      container
        ..listen(cartProvider, (_, _) {})
        ..listen(checkoutProvider, (_, _) {})
        ..listen(isOnlineProvider, (_, _) {});
      // État du réseau connu avant l'encaissement, comme dans l'app.
      expect(await container.read(isOnlineProvider.future), online);
      container.read(cartProvider.notifier).addItem(_coca, quantity: 2);
    }

    Future<CompletedSale?> submit() =>
        container.read(saleSubmissionProvider.notifier).submit();

    /// Lignes écrites : ventes, articles, file d'envoi, et stock restant.
    Future<({int sales, int items, int queue, int? stock})> written() async => (
      sales: (await db.select(db.sales).get()).length,
      items: (await db.select(db.saleItems).get()).length,
      queue: (await db.select(db.syncQueue).get()).length,
      stock: (await db.select(db.products).getSingle()).currentStock,
    );

    const nothing = (sales: 0, items: 0, queue: 0, stock: 10);
    const oneSale = (sales: 1, items: 1, queue: 1, stock: 8);

    /// Mixte de 1 500 + 300, avec une remise de 10 % sur 2 000.
    void prepareMixedWithDiscount() {
      container
          .read(cartProvider.notifier)
          .setDiscount(Discount(type: DiscountType.percentage, value: d('10')));
      container.read(checkoutProvider.notifier)
        ..selectMethod(PaymentMethod.mixed)
        ..splitMixed(d('1500'), d('1800'));
    }

    void expectMixedKept() {
      final cart = container.read(cartProvider);
      expect(cart.unitCount, 2);
      expect(cart.discountAmount, d('200'));
      expect(cart.total, d('1800'));
      final checkout = container.read(checkoutProvider);
      expect(checkout.method, PaymentMethod.mixed);
      expect(checkout.cashReceived, d('1500'));
      expect(checkout.mobileMoney, d('300'));
      expect(container.read(saleSubmissionProvider), isFalse);
    }

    test('deux envois lancés ensemble : une seule vente écrite', () async {
      await start(online: false);

      final results = await Future.wait([submit(), submit()]);

      expect(results.nonNulls, hasLength(1));
      expect(await written(), oneSale);
    });

    test('hors ligne : vente en base et en file, aucun envoi', () async {
      await start(online: false);

      final completed = await submit();

      final sale = (await db.select(db.sales).get()).single;
      expect(sale.id, completed!.sale.id);
      expect(sale.totalAmount, '2000');
      expect(sale.cashSessionId, 'session-1');
      // Numéro de reçu : attribué par le serveur, plus tard.
      expect(sale.receiptNumber, 0);
      final entry = (await db.select(db.syncQueue).get()).single;
      expect(entry.entityType, 'sale');
      expect(entry.entityId, sale.id);
      expect(entry.status, 'pending');
      final payload = jsonDecode(entry.payload) as Map<String, Object?>;
      expect(payload['total_amount'], '2000');
      expect(payload['cash_session_id'], 'session-1');
      expect(await written(), oneSale);
      expect(sync.calls, 0);
      expect(network.calls, 0);
    });

    test('en ligne : une seule synchro demandée', () async {
      await start(online: true);
      expect(await submit(), isNotNull);
      expect(await written(), oneSale);
      expect(sync.calls, 1);
    });

    test(
      'après la vente : tout est vide, un nouvel envoi ne crée rien',
      () async {
        await start(online: false);
        prepareMixedWithDiscount();
        expect(await submit(), isNotNull);

        final cart = container.read(cartProvider);
        expect(cart.isEmpty, isTrue);
        expect(cart.discount, isNull);
        final checkout = container.read(checkoutProvider);
        expect(checkout.method, PaymentMethod.cash);
        expect(checkout.cashReceived, isNull);
        expect(checkout.mobileMoney, isNull);

        expect(await submit(), isNull);
        expect(await written(), oneSale);
      },
    );

    test('échec de l’écriture : rien en base, tout est gardé, puis un nouvel '
        'essai réussit', () async {
      await start(online: true);
      prepareMixedWithDiscount();
      // La mise en file, dernière écriture, échoue : la vente, ses articles et
      // le stock doivent être annulés avec elle.
      await db.customStatement(
        'CREATE TRIGGER panne BEFORE INSERT ON sync_queue '
        "BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
      );

      await expectLater(submit(), throwsA(isA<Exception>()));
      expect(await written(), nothing);
      expectMixedKept();
      expect(sync.calls, 0);

      await db.customStatement('DROP TRIGGER panne');
      final completed = await submit();
      expect(completed?.sale.totalAmount, d('1800'));
      expect(await written(), oneSale);
    });

    test('caisse fermée : rien n’est écrit, tout est gardé', () async {
      await start(online: true);
      prepareMixedWithDiscount();
      when(cash.getActiveSession).thenAnswer((_) async => null);

      await expectLater(
        submit(),
        throwsA(
          isA<CashRegisterException>().having(
            (e) => e.code,
            'code',
            CashRegisterException.noOpenSession,
          ),
        ),
      );
      expect(await written(), nothing);
      expectMixedKept();
      expect(sync.calls, 0);

      // Caisse ouverte : la même vente passe, une seule fois.
      when(cash.getActiveSession).thenAnswer((_) async => _openSession);
      expect(await submit(), isNotNull);
      expect(await written(), oneSale);
    });

    test('mixte : les deux parts sont écrites et rendues', () async {
      await start(online: false);
      prepareMixedWithDiscount();

      final completed = await submit();

      expect(completed!.mobileMoney, d('300'));
      expect(completed.change, Decimal.zero);
      final sale = (await db.select(db.sales).get()).single;
      expect(sale.totalAmount, '1800');
      expect(sale.discountAmount, '200');
      expect(sale.cashAmount, '1500');
      expect(sale.mobileMoneyAmount, '300');
    });

    for (final method in [
      PaymentMethod.cash,
      PaymentMethod.orangeMoney,
      PaymentMethod.mtn,
      PaymentMethod.wave,
    ]) {
      test('${method.name} : pas de part mobile money', () async {
        await start(online: false);
        container.read(checkoutProvider.notifier).selectMethod(method);

        final completed = await submit();

        expect(completed!.mobileMoney, isNull);
        expect(completed.change, Decimal.zero);
        final sale = (await db.select(db.sales).get()).single;
        expect(sale.paymentMethod, method.name);
        expect(sale.cashAmount, isNull);
        expect(sale.mobileMoneyAmount, isNull);
      });
    }

    test('espèces : la monnaie rendue tient compte de la remise', () async {
      await start(online: false);
      container
          .read(cartProvider.notifier)
          .setDiscount(Discount(type: DiscountType.amount, value: d('250')));
      container.read(checkoutProvider.notifier).setCashReceived(d('5000'));

      final completed = await submit();

      expect(completed!.change, d('3250'));
      expect(completed.sale.totalAmount, d('1750'));
      expect(completed.mobileMoney, isNull);
    });

    test('remise de 100 % : vente à 0 écrite une fois', () async {
      await start(online: false);
      container
          .read(cartProvider.notifier)
          .setDiscount(
            Discount(type: DiscountType.percentage, value: d('100')),
          );

      final completed = await submit();

      expect(completed!.sale.totalAmount, Decimal.zero);
      expect(completed.change, Decimal.zero);
      final sale = (await db.select(db.sales).get()).single;
      expect(sale.totalAmount, '0');
      expect(sale.discountAmount, '2000');
      expect(await written(), oneSale);
    });
  });
}
