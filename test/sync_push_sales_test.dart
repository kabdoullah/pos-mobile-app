import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/api_models/sync_responses_dto.dart';
import 'package:mobile/core/sync/push_service.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/core/sync/sync_remote_datasource.dart';
import 'package:mobile/database/app_database.dart';
import 'package:mobile/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart' as domain;
import 'package:mobile/core/sync/cash_sync_remote_datasource.dart';
import 'package:mocktail/mocktail.dart';

class MockSyncRemoteDataSource extends Mock implements SyncRemoteDataSource {}

class _UnusedCashRemote extends Mock implements CashRegisterRemoteDataSource {}

void main() {
  late AppDatabase db;
  late SyncQueueRepository queue;
  late SalesRepositoryImpl salesRepository;
  late MockSyncRemoteDataSource remote;
  late PushService pushService;

  setUpAll(() {
    registerFallbackValue(const SalesSyncBatchRequestDto(sales: []));
    registerFallbackValue(const ActivitySyncBatchRequestDto(events: []));
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    queue = SyncQueueRepository(db: db);
    salesRepository = SalesRepositoryImpl(db: db, syncQueue: queue, dio: Dio());
    remote = MockSyncRemoteDataSource();
    pushService = PushService(
      remoteDataSource: remote,
      cashRemoteDataSource: _UnusedCashRemote(),
      queueRepository: queue,
      db: db,
    );
  });

  tearDown(() async {
    await db.close();
  });

  /// Crée une vente locale (hors ligne) : numéro provisoire 0 + entrée de file.
  Future<domain.Sale> createOfflineSale() {
    return salesRepository.createSale(
      items: [
        CartItem(
          productId: 'p1',
          productName: 'Café',
          unitPrice: Decimal.parse('1500'),
          quantity: 1,
        ),
      ],
      totalAmount: Decimal.parse('1500'),
      vatAmount: Decimal.zero,
      paymentMethod: domain.PaymentMethod.cash,
    );
  }

  void stubPushResult(String saleId, {required int? receiptNumber}) {
    when(() => remote.pushSales(any())).thenAnswer(
      (_) async => SalesSyncBatchResponseDto(
        processed: 1,
        results: [
          SaleSyncResultDto(
            id: saleId,
            status: 'created',
            receiptNumber: receiptNumber,
          ),
        ],
      ),
    );
  }

  test('le push remplace le numéro provisoire par celui du serveur', () async {
    final sale = await createOfflineSale();
    expect(sale.receiptNumber, 0);
    stubPushResult(sale.id, receiptNumber: 42);

    // Le stream émet 0 puis le numéro attribué par le serveur.
    final numbers = salesRepository
        .watchSale(sale.id)
        .map((s) => s?.receiptNumber)
        .take(2)
        .toList();
    await Future<void>.delayed(Duration.zero);

    await pushService.pushPendingOperations();

    expect(await numbers, [0, 42]);
    final entry = (await db.select(db.syncQueue).get()).single;
    expect(entry.status, 'synced');
  });

  test('le push envoie la session de caisse de la vente', () async {
    final sale = await salesRepository.createSale(
      items: [
        CartItem(
          productId: 'p1',
          productName: 'Café',
          unitPrice: Decimal.parse('1500'),
          quantity: 1,
        ),
      ],
      totalAmount: Decimal.parse('1500'),
      vatAmount: Decimal.zero,
      paymentMethod: domain.PaymentMethod.cash,
      cashSessionId: 'session-1',
    );
    stubPushResult(sale.id, receiptNumber: 1);

    await pushService.pushPendingOperations();

    final batch =
        verify(() => remote.pushSales(captureAny())).captured.single
            as SalesSyncBatchRequestDto;
    expect(batch.sales.single.toJson()['cash_session_id'], 'session-1');
  });

  test('sans numéro dans la réponse, la vente reste provisoire', () async {
    final sale = await createOfflineSale();
    stubPushResult(sale.id, receiptNumber: null);

    await pushService.pushPendingOperations();

    expect((await salesRepository.getSale(sale.id))!.receiptNumber, 0);
    final entry = (await db.select(db.syncQueue).get()).single;
    expect(entry.status, 'synced');
  });

  test(
    'une erreur réseau compte un essai et garde la vente en attente',
    () async {
      await createOfflineSale();
      when(
        () => remote.pushSales(any()),
      ).thenThrow(DioException(requestOptions: RequestOptions()));

      await pushService.pushPendingOperations();

      final entry = (await db.select(db.syncQueue).get()).single;
      expect(entry.status, 'pending');
      expect(entry.retryCount, 1);
      expect(entry.lastError, startsWith('Network error'));
    },
  );

  test('watchHasSales : faux sans vente, vrai dès la première', () async {
    final hasSales = salesRepository.watchHasSales();
    expect(await hasSales.first, isFalse);
    await createOfflineSale();
    expect(await salesRepository.watchHasSales().first, isTrue);
  });

  group('serveur injoignable (UX-02)', () {
    DioException failure(DioExceptionType type) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: type,
    );

    /// Une vente et un événement d'appareil en file : deux requêtes.
    Future<void> queueSaleAndEvent() async {
      await createOfflineSale();
      await db
          .into(db.syncQueue)
          .insert(
            SyncQueueCompanion.insert(
              entityType: SyncQueueRepository.activityEventType,
              entityId: 'e1',
              payload: '{"id":"e1"}',
              status: const Value('pending'),
              createdAt: DateTime.now(),
            ),
          );
      when(
        () => remote.pushActivity(any()),
      ).thenThrow(failure(DioExceptionType.connectionTimeout));
    }

    test(
      'l’envoi s’arrête à la première panne et tout reste en file',
      () async {
        await queueSaleAndEvent();
        when(
          () => remote.pushSales(any()),
        ).thenThrow(failure(DioExceptionType.connectionTimeout));

        await expectLater(
          pushService.pushPendingOperations(),
          throwsA(isA<ConnectionException>()),
        );

        verifyNever(() => remote.pushActivity(any()));
        final entries = await db.select(db.syncQueue).get();
        expect(entries.map((e) => e.status), everyElement('pending'));
        expect(entries, hasLength(2));
        expect(await queue.pendingCount(), 2);
      },
    );

    test('connexion coupée par le serveur sur une requête : la suite de la '
        'file part quand même', () async {
      await queueSaleAndEvent();
      // Dio classe aussi ce cas en `connectionError`, alors que le serveur a
      // été joint.
      when(() => remote.pushSales(any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
          error: const HttpException(
            'Connection closed before full header was received',
          ),
        ),
      );
      when(() => remote.pushActivity(any())).thenAnswer(
        (_) async => const ActivitySyncBatchResponseDto(results: []),
      );

      await pushService.pushPendingOperations();

      verify(() => remote.pushActivity(any())).called(1);
    });

    test('réponse perdue : la suite de la file part quand même', () async {
      await queueSaleAndEvent();
      when(
        () => remote.pushSales(any()),
      ).thenThrow(failure(DioExceptionType.receiveTimeout));
      when(() => remote.pushActivity(any())).thenAnswer(
        (_) async => const ActivitySyncBatchResponseDto(results: []),
      );

      await pushService.pushPendingOperations();

      verify(() => remote.pushActivity(any())).called(1);
    });
  });
}
