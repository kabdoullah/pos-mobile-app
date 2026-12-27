// Deux limites de la synchro des sessions de caisse :
// 1. ventes et retours d'une session dont l'ouverture est refusée par le
//    serveur : envoyés sans cash_session_id au lieu d'échouer indéfiniment ;
// 2. clôture antérieure à l'ouverture (horloge reculée) : bornée à
//    l'ouverture, réparée avant l'envoi si déjà en file, refusée
//    définitivement si le serveur la refuse encore.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/api_models/cash_session_dto.dart';
import 'package:mobile/core/network/api_models/sale_dto.dart';
import 'package:mobile/core/network/api_models/sale_return_dto.dart';
import 'package:mobile/core/network/api_models/sync_changes_dto.dart';
import 'package:mobile/core/network/api_models/sync_responses_dto.dart';
import 'package:mobile/core/storage/device_id_storage.dart';
import 'package:mobile/core/sync/cash_sync_closure.dart';
import 'package:mobile/core/sync/cash_sync_remote_datasource.dart';
import 'package:mobile/core/sync/pull_service.dart';
import 'package:mobile/core/sync/push_service.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/core/sync/sync_remote_datasource.dart';
import 'package:mobile/database/app_database.dart'
    hide CashMovement, CashSession, SaleReturn;
import 'package:mobile/features/cash_register/data/repositories/cash_register_repository_impl.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_movement.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/returns/data/repositories/returns_repository_impl.dart';
import 'package:mobile/features/returns/domain/entities/sale_return.dart';
import 'package:mobile/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart' as sale_entity;
import 'package:mocktail/mocktail.dart';

class _MockDeviceIdStorage extends Mock implements DeviceIdStorage {}

class _MockSyncRemote extends Mock implements SyncRemoteDataSource {}

class _MockCashRemote extends Mock implements CashRegisterRemoteDataSource {}

DioException _apiError(int status, String code, {String? field}) =>
    DioException(
      requestOptions: RequestOptions(path: '/api/v1/cash-sessions'),
      type: DioExceptionType.badResponse,
      response: Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/v1/cash-sessions'),
        statusCode: status,
        data: {'code': code, 'detail': code, 'field': field},
      ),
    );

/// Requête partie, réponse jamais reçue : la suite de la file continue.
DioException _lostResponse() => DioException(
  requestOptions: RequestOptions(path: '/cash-sessions'),
  type: DioExceptionType.receiveTimeout,
);

/// Connexion impossible : l'envoi s'arrête là.
DioException _networkError() => DioException(
  requestOptions: RequestOptions(path: '/api/v1/cash-sessions'),
  type: DioExceptionType.connectionError,
);

final _openedAt = DateTime.utc(2026, 11, 10, 10);

CashSessionDto _sessionDto(
  String id, {
  String status = 'open',
  required String openedAt,
  String? closedAt,
}) => CashSessionDto(
  id: id,
  deviceId: 'device-1',
  status: status,
  openingAmount: '25000.00',
  openedAt: openedAt,
  expectedAmount: status == 'closed' ? '25000.00' : null,
  clientExpectedAmount: status == 'closed' ? '25000.00' : null,
  countedAmount: status == 'closed' ? '25000.00' : null,
  discrepancyAmount: status == 'closed' ? '0.00' : null,
  closedAt: closedAt,
);

CashSessionDetailDto _detail(CashSessionDto session) => CashSessionDetailDto(
  session: session,
  summary: const CashSummaryDto(
    openingAmount: '25000.00',
    cashSales: '0',
    cashSalesCount: 0,
    mobileMoneySales: '0',
    cashIn: '0',
    cashOut: '0',
    cashRefunds: '0',
    expectedAmount: '25000.00',
    lateImpact: '0',
    serverRecalculated: false,
  ),
  movements: const [],
);

void main() {
  late AppDatabase db;
  late SyncQueueRepository queue;
  late _MockCashRemote cashRemote;
  late _MockSyncRemote syncRemote;
  late CashRegisterRepositoryImpl cash;
  late SalesRepositoryImpl sales;
  late ReturnsRepositoryImpl returns;
  late PushService push;
  late PullService pull;

  Decimal d(String v) => Decimal.parse(v);

  setUpAll(() {
    registerFallbackValue(
      const CashSessionOpenRequestDto(
        id: '',
        deviceId: '',
        openingAmount: '0',
        openedAt: '',
      ),
    );
    registerFallbackValue(
      const CashMovementCreateRequestDto(
        id: '',
        type: 'cash_in',
        reason: 'other',
        amount: '0',
        createdAt: '',
      ),
    );
    registerFallbackValue(
      const CashSessionCloseRequestDto(
        countedAmount: '0',
        clientExpectedAmount: '0',
        closedAt: '',
      ),
    );
    registerFallbackValue(const SalesSyncBatchRequestDto(sales: []));
    registerFallbackValue(const ReturnsSyncBatchRequestDto(returns: []));
  });

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    queue = SyncQueueRepository(db: db);
    cashRemote = _MockCashRemote();
    syncRemote = _MockSyncRemote();
    final deviceId = _MockDeviceIdStorage();
    when(deviceId.getOrCreate).thenAnswer((_) async => 'device-1');
    cash = CashRegisterRepositoryImpl(
      db: db,
      syncQueue: queue,
      deviceIdStorage: deviceId,
      remote: cashRemote,
    );
    sales = SalesRepositoryImpl(db: db, syncQueue: queue, dio: Dio());
    returns = ReturnsRepositoryImpl(db: db, syncQueue: queue);
    push = PushService(
      remoteDataSource: syncRemote,
      cashRemoteDataSource: cashRemote,
      queueRepository: queue,
      db: db,
    );
    pull = PullService(
      remoteDataSource: syncRemote,
      db: db,
      queueRepository: queue,
    );
    await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            id: 'p1',
            name: 'Riz 5kg',
            sellingPrice: '5000',
            currentStock: const drift.Value(10),
            updatedAt: DateTime(2026),
          ),
        );
  });

  tearDown(() => db.close());

  Future<SyncQueueData> entryOf(String type, String id) =>
      (db.select(db.syncQueue)
            ..where((q) => q.entityType.equals(type))
            ..where((q) => q.entityId.equals(id)))
          .getSingle();

  Future<CashSession> sessionOf(String id) async =>
      (await cash.watchLocalHistory().first).singleWhere((s) => s.id == id);

  /// Ouvre une session à [_openedAt].
  Future<CashSession> open() => withClock(
    Clock.fixed(_openedAt),
    () => cash.openSession(openingAmount: d('25000')),
  );

  Future<CashSession> openWithServer(void Function() stub) async {
    final session = await open();
    stub();
    await push.pushPendingOperations();
    return session;
  }

  Future<CashSession> openAccepted() => openWithServer(
    () => when(() => cashRemote.openSession(any())).thenAnswer(
      (inv) async => _sessionDto(
        (inv.positionalArguments.single as CashSessionOpenRequestDto).id,
        openedAt: _openedAt.toIso8601String(),
      ),
    ),
  );

  Future<CashSession> openRejected() => openWithServer(
    () => when(
      () => cashRemote.openSession(any()),
    ).thenThrow(_apiError(409, 'CASH_SESSION_ALREADY_OPEN')),
  );

  Future<String> sell(String sessionId) async => (await sales.createSale(
    items: [
      CartItem(
        productId: 'p1',
        productName: 'Riz 5kg',
        unitPrice: d('5000'),
        quantity: 1,
      ),
    ],
    totalAmount: d('5000'),
    vatAmount: Decimal.zero,
    paymentMethod: sale_entity.PaymentMethod.cash,
    cashSessionId: sessionId,
  )).id;

  Future<void> refund(String saleId, String sessionId) async {
    final item = await (db.select(
      db.saleItems,
    )..where((i) => i.saleId.equals(saleId))).getSingle();
    await returns.createReturn(
      id: 'r1',
      saleId: saleId,
      reason: ReturnReason.defective,
      refundMethod: RefundMethod.cash,
      cashSessionId: sessionId,
      lines: [
        (
          saleItemId: item.id,
          productId: 'p1',
          quantity: 1,
          condition: ItemCondition.resellable,
          refundAmount: d('5000'),
        ),
      ],
    );
  }

  /// Le serveur accepte chaque vente avec le statut [status].
  void salesAccepted({String status = 'created'}) {
    when(() => syncRemote.pushSales(any())).thenAnswer((inv) async {
      final body = inv.positionalArguments.single as SalesSyncBatchRequestDto;
      return SalesSyncBatchResponseDto(
        processed: body.sales.length,
        results: [
          for (final (i, s) in body.sales.indexed)
            SaleSyncResultDto(id: s.id, status: status, receiptNumber: i + 1),
        ],
      );
    });
  }

  /// Comportement du serveur actuel : une vente d'une session inconnue est
  /// en échec, une vente sans session est acceptée.
  void salesFailOnUnknownSession() {
    when(() => syncRemote.pushSales(any())).thenAnswer((inv) async {
      final body = inv.positionalArguments.single as SalesSyncBatchRequestDto;
      return SalesSyncBatchResponseDto(
        processed: body.sales.length,
        results: [
          for (final s in body.sales)
            s.cashSessionId == null
                ? SaleSyncResultDto(id: s.id, status: 'created')
                : SaleSyncResultDto(
                    id: s.id,
                    status: 'failed',
                    error: 'cash session not found',
                  ),
        ],
      );
    });
  }

  void returnsAccepted() {
    when(() => syncRemote.pushReturns(any())).thenAnswer(
      (inv) async => ReturnsSyncBatchResponseDto(
        processed: 1,
        results: [
          ReturnSyncResultDto(
            id: (inv.positionalArguments.single as ReturnsSyncBatchRequestDto)
                .returns
                .single
                .id,
            status: 'created',
            returnNumber: 1,
          ),
        ],
      ),
    );
  }

  List<SaleCreateDto> sentSales() => verify(
    () => syncRemote.pushSales(captureAny()),
  ).captured.cast<SalesSyncBatchRequestDto>().expand((b) => b.sales).toList();

  Future<String?> localSessionOfSale(String id) async => (await (db.select(
    db.sales,
  )..where((s) => s.id.equals(id))).getSingle()).cashSessionId;

  group('ventes et retours d\'une ouverture refusée', () {
    test('1. ouverture acceptée : la vente reste rattachée', () async {
      final session = await openAccepted();
      final saleId = await sell(session.id);
      salesAccepted();

      await push.pushPendingOperations();

      expect(sentSales().single.cashSessionId, session.id);
      expect((await entryOf('sale', saleId)).status, 'synced');
    });

    test('2 et 6. ouverture refusée : toutes les ventes de la session partent '
        'sans session, trace locale conservée', () async {
      final session = await openRejected();
      expect(
        (await sessionOf(session.id)).rejectionCode,
        'CASH_SESSION_ALREADY_OPEN',
      );
      final ids = [
        await sell(session.id),
        await sell(session.id),
        await sell(session.id),
      ];
      salesFailOnUnknownSession();

      await push.pushPendingOperations();

      final sent = sentSales();
      expect(sent.map((s) => s.id), unorderedEquals(ids));
      expect(sent.every((s) => s.cashSessionId == null), isTrue);
      for (final id in ids) {
        final entry = await entryOf('sale', id);
        expect(entry.status, 'synced');
        // Payload en file et vente locale gardent la caisse d'origine.
        expect(
          (jsonDecode(entry.payload) as Map)['cash_session_id'],
          session.id,
        );
        expect(await localSessionOfSale(id), session.id);
      }
    });

    test('vente en échec avant le refus de l\'ouverture : envoyée sans session '
        'au cycle suivant, même clé d\'idempotence', () async {
      final session = await open();
      final saleId = await sell(session.id);
      when(() => cashRemote.openSession(any())).thenThrow(_lostResponse());
      salesFailOnUnknownSession();
      for (var i = 0; i < 5; i++) {
        await push.pushPendingOperations();
      }
      expect((await entryOf('sale', saleId)).status, 'failed');

      when(
        () => cashRemote.openSession(any()),
      ).thenThrow(_apiError(409, 'IDEMPOTENCY_CONFLICT', field: 'id'));
      await push.pushPendingOperations();

      final sent = sentSales();
      expect(sent.every((s) => s.id == saleId), isTrue);
      expect(sent.last.cashSessionId, isNull);
      expect((await entryOf('sale', saleId)).status, 'synced');
    });

    test(
      '3. retour : envoyé sans session, référence à la vente conservée',
      () async {
        final session = await openRejected();
        final saleId = await sell(session.id);
        await refund(saleId, session.id);
        salesFailOnUnknownSession();
        returnsAccepted();

        await push.pushPendingOperations();

        final body =
            verify(() => syncRemote.pushReturns(captureAny())).captured.single
                as ReturnsSyncBatchRequestDto;
        expect(body.returns.single.cashSessionId, isNull);
        expect(body.returns.single.saleId, saleId);
        final local = await db.select(db.saleReturns).getSingle();
        expect(local.syncStatus, 'synced');
        expect(local.cashSessionId, session.id);
      },
    );

    test(
      'retour dans une session valide d\'une vente détachée : garde sa session',
      () async {
        final rejected = await openRejected();
        final saleId = await sell(rejected.id);
        // Caisse refusée fermée sur l'appareil, nouvelle caisse acceptée.
        await db
            .update(db.cashSessions)
            .write(const CashSessionsCompanion(status: drift.Value('closed')));
        // Envoi dans l'ordre de création : la vente part (détachée) avec
        // l'ouverture de la nouvelle caisse, le retour au passage suivant.
        salesFailOnUnknownSession();
        returnsAccepted();
        final valid = await openAccepted();
        await refund(saleId, valid.id);

        await push.pushPendingOperations();

        expect(sentSales().single.cashSessionId, isNull);
        final body =
            verify(() => syncRemote.pushReturns(captureAny())).captured.single
                as ReturnsSyncBatchRequestDto;
        expect(body.returns.single.cashSessionId, valid.id);
      },
    );

    test(
      '4. erreur réseau à l\'ouverture : la vente n\'est pas détachée',
      () async {
        final session = await openWithServer(
          () => when(
            () => cashRemote.openSession(any()),
          ).thenThrow(_lostResponse()),
        );
        final saleId = await sell(session.id);
        salesFailOnUnknownSession();

        await push.pushPendingOperations();

        expect(sentSales().single.cashSessionId, session.id);
        final entry = await entryOf('sale', saleId);
        expect(entry.status, 'pending');
        expect(entry.retryCount, 1);
      },
    );

    test('erreur serveur 503 à l\'ouverture : la vente attend', () async {
      final session = await openWithServer(
        () => when(
          () => cashRemote.openSession(any()),
        ).thenThrow(_apiError(503, 'SERVICE_UNAVAILABLE')),
      );
      await sell(session.id);
      salesFailOnUnknownSession();

      await push.pushPendingOperations();

      expect(sentSales().single.cashSessionId, session.id);
    });

    test(
      '5. vente déjà acceptée : already_exists, aucun doublon ni renvoi',
      () async {
        final session = await openRejected();
        final saleId = await sell(session.id);
        salesAccepted(status: 'already_exists');

        await push.pushPendingOperations();

        expect(sentSales(), hasLength(1));
        expect((await entryOf('sale', saleId)).status, 'synced');
        expect(await db.select(db.sales).get(), hasLength(1));
      },
    );

    test(
      '7 et 8. mouvements et clôture toujours refusés ; plus rien en file',
      () async {
        final session = await openRejected();
        final saleId = await sell(session.id);
        await refund(saleId, session.id);
        final movement = await cash.recordMovement(
          sessionId: session.id,
          type: CashMovementType.cashIn,
          reason: CashMovementReason.topUp,
          amount: d('500'),
        );
        await cash.closeSession(
          sessionId: session.id,
          countedAmount: d('25500'),
        );
        salesFailOnUnknownSession();
        returnsAccepted();

        // Cycle complet, dans l'ordre de l'orchestrateur.
        await push.pushPendingOperations();

        verifyNever(() => cashRemote.createMovement(any(), any()));
        verifyNever(() => cashRemote.closeSession(any(), any()));
        final m = await entryOf('cash_movement', movement.id);
        expect(m.status, 'rejected');
        expect(m.lastError, cashSessionOpenRejectedCode);
        final close = await entryOf('cash_session_close', session.id);
        expect(close.status, 'rejected');
        expect(close.lastError, cashSessionOpenRejectedCode);
        expect(await queue.getPendingEntries(), isEmpty);
      },
    );

    test('pull : vente et retour sans session côté serveur gardent leur '
        'caisse d\'origine locale', () async {
      final session = await openRejected();
      final saleId = await sell(session.id);
      await refund(saleId, session.id);
      final item = await db.select(db.saleItems).getSingle();
      when(
        () => syncRemote.getChanges(
          since: any(named: 'since'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer(
        (_) async => SyncChangesDto(
          products: const [],
          sales: [
            SaleDto(
              id: saleId,
              storeId: 'store-1',
              receiptNumber: 12,
              totalAmount: '5000.00',
              vatAmount: '0.00',
              paymentMethod: 'cash',
              createdAt: '2026-11-10T10:05:00Z',
              syncedAt: '2026-11-10T10:06:00Z',
              items: [
                SaleItemDto(
                  id: item.id,
                  saleId: saleId,
                  productId: 'p1',
                  productNameAtSale: 'Riz 5kg',
                  unitPriceAtSale: '5000.00',
                  quantity: 1,
                  lineTotal: '5000.00',
                ),
              ],
            ),
          ],
          returns: [
            SaleReturnDto(
              id: 'r1',
              saleId: saleId,
              returnNumber: 3,
              reason: 'defective',
              refundMethod: 'cash',
              refundAmount: '5000.00',
              createdAt: '2026-11-10T10:10:00Z',
              items: const [],
            ),
          ],
          hasMore: false,
          serverTime: '2026-11-10T10:20:00Z',
        ),
      );

      await pull.pullChanges();

      expect(await localSessionOfSale(saleId), session.id);
      final r = await db.select(db.saleReturns).getSingle();
      expect(r.cashSessionId, session.id);
      expect(r.returnNumber, 3);
    });
  });

  group('clôture antérieure à l\'ouverture', () {
    void closeAccepted() {
      when(() => cashRemote.closeSession(any(), any())).thenAnswer((inv) async {
        final body = inv.positionalArguments[1] as CashSessionCloseRequestDto;
        return _detail(
          _sessionDto(
            inv.positionalArguments[0] as String,
            status: 'closed',
            openedAt: _openedAt.toIso8601String(),
            closedAt: body.closedAt,
          ),
        );
      });
    }

    Future<void> closeAt(String sessionId, DateTime at) => withClock(
      Clock.fixed(at),
      () => cash.closeSession(sessionId: sessionId, countedAmount: d('25000')),
    );

    Map<String, dynamic> payloadOf(SyncQueueData e) =>
        jsonDecode(e.payload) as Map<String, dynamic>;

    final legacyClosedAt = DateTime.utc(2026, 11, 10, 9, 30);

    /// Clôture mise en file par une ancienne version de l'app, horloge
    /// reculée à 9 h 30 : payload et session locale portent ce closed_at.
    Future<SyncQueueData> legacyCloseBeforeOpen(String sessionId) async {
      await closeAt(sessionId, _openedAt.add(const Duration(hours: 1)));
      final entry = await entryOf('cash_session_close', sessionId);
      await (db.update(
        db.syncQueue,
      )..where((q) => q.id.equals(entry.id))).write(
        SyncQueueCompanion(
          payload: drift.Value(
            jsonEncode(
              payloadOf(entry)
                ..['closed_at'] = legacyClosedAt.toIso8601String(),
            ),
          ),
        ),
      );
      await (db.update(db.cashSessions)..where((s) => s.id.equals(sessionId)))
          .write(CashSessionsCompanion(closedAt: drift.Value(legacyClosedAt)));
      return entryOf('cash_session_close', sessionId);
    }

    void expectRetried(SyncQueueData entry) {
      expect(entry.status, 'pending');
      expect(entry.retryCount, 1);
    }

    test('1. horloge normale : closed_at = maintenant', () async {
      final session = await openAccepted();
      final at = _openedAt.add(const Duration(hours: 8));
      await closeAt(session.id, at);

      expect((await sessionOf(session.id)).closedAt, at);
      expect(
        payloadOf(await entryOf('cash_session_close', session.id))['closed_at'],
        at.toIso8601String(),
      );
    });

    test('2. horloge reculée : closed_at borné à opened_at', () async {
      final session = await openAccepted();
      await closeAt(session.id, legacyClosedAt);

      expect((await sessionOf(session.id)).closedAt, _openedAt);
      expect(
        payloadOf(await entryOf('cash_session_close', session.id))['closed_at'],
        _openedAt.toIso8601String(),
      );
      closeAccepted();
      await push.pushPendingOperations();
      expect(
        (await entryOf('cash_session_close', session.id)).status,
        'synced',
      );
    });

    for (final legacyStatus in ['pending', 'failed']) {
      test('clôture ancienne en file ($legacyStatus) : réparée avant l\'envoi, '
          'même clé d\'idempotence', () async {
        final session = await openAccepted();
        final entry = await legacyCloseBeforeOpen(session.id);
        if (legacyStatus == 'failed') {
          for (var i = 0; i < 5; i++) {
            await queue.incrementRetry(entry.id, 'VALIDATION_ERROR');
          }
        }
        expect(
          (await entryOf('cash_session_close', session.id)).status,
          legacyStatus,
        );
        closeAccepted();

        await push.pushPendingOperations();

        final captured = verify(
          () => cashRemote.closeSession(captureAny(), captureAny()),
        ).captured;
        expect(captured, hasLength(2));
        expect(captured[0], session.id);
        expect(
          (captured[1] as CashSessionCloseRequestDto).closedAt,
          _openedAt.toIso8601String(),
        );
        final repaired = await entryOf('cash_session_close', session.id);
        expect(repaired.id, entry.id);
        expect(repaired.entityId, session.id);
        expect(repaired.status, 'synced');
        final repairedPayload = payloadOf(repaired);
        expect(repairedPayload['closed_at'], _openedAt.toIso8601String());
        // Seul closed_at change.
        expect(
          repairedPayload..remove('closed_at'),
          payloadOf(entry)..remove('closed_at'),
        );
        expect((await sessionOf(session.id)).closedAt, _openedAt);
      });
    }

    test('closed_at égal à opened_at : rien n\'est réparé', () async {
      final session = await openAccepted();
      await closeAt(session.id, _openedAt);
      final entry = await entryOf('cash_session_close', session.id);
      closeAccepted();

      await push.pushPendingOperations();

      expect(
        (await entryOf('cash_session_close', session.id)).payload,
        entry.payload,
      );
    });

    test('clôture acceptée (synced) ou refusée : jamais réparée', () async {
      final session = await openAccepted();
      final entry = await legacyCloseBeforeOpen(session.id);
      for (final status in ['synced', 'rejected']) {
        await (db.update(db.syncQueue)..where((q) => q.id.equals(entry.id)))
            .write(SyncQueueCompanion(status: drift.Value(status)));

        await push.pushPendingOperations();

        final after = await entryOf('cash_session_close', session.id);
        expect(after.payload, entry.payload);
        expect(after.status, status);
        expect((await sessionOf(session.id)).closedAt, legacyClosedAt);
      }
      verifyNever(() => cashRemote.closeSession(any(), any()));
    });

    test('3. clôture antérieure à l\'ouverture enregistrée par le serveur : '
        'refus définitif, aucun nouvel envoi', () async {
      final session = await openAccepted();
      await closeAt(session.id, _openedAt.add(const Duration(minutes: 5)));
      when(
        () => cashRemote.closeSession(any(), any()),
      ).thenThrow(_apiError(422, 'VALIDATION_ERROR', field: 'closed_at'));
      // Le serveur a enregistré une ouverture plus tardive que l'appareil.
      when(() => cashRemote.getSession(any())).thenAnswer(
        (_) async => _detail(
          _sessionDto(
            session.id,
            openedAt: _openedAt.add(const Duration(hours: 1)).toIso8601String(),
          ),
        ),
      );

      await push.pushPendingOperations();

      verify(() => cashRemote.closeSession(any(), any())).called(1);
      final entry = await entryOf('cash_session_close', session.id);
      expect(entry.status, 'rejected');
      expect(entry.lastError, cashClosedBeforeOpenedCode);
      final local = await sessionOf(session.id);
      expect(local.syncStatus, CashSyncStatus.rejected);
      expect(local.rejectionCode, cashClosedBeforeOpenedCode);
    });

    // Phase 10 : une horloge en avance n'est plus refusée ; un 422 sur
    // closed_at qui n'est pas une clôture avant l'ouverture est définitif.
    test('4. closed_at refusé, postérieur à l\'ouverture serveur : '
        'refus générique', () async {
      final session = await openAccepted();
      await closeAt(session.id, _openedAt.add(const Duration(hours: 2)));
      when(
        () => cashRemote.closeSession(any(), any()),
      ).thenThrow(_apiError(422, 'VALIDATION_ERROR', field: 'closed_at'));
      when(() => cashRemote.getSession(any())).thenAnswer(
        (_) async => _detail(
          _sessionDto(session.id, openedAt: _openedAt.toIso8601String()),
        ),
      );

      await push.pushPendingOperations();

      expect(
        (await entryOf('cash_session_close', session.id)).status,
        'rejected',
      );
      expect((await sessionOf(session.id)).rejectionCode, 'VALIDATION_ERROR');
    });

    test(
      'closed_at refusé, session illisible sur le serveur : refus générique',
      () async {
        final session = await openAccepted();
        await closeAt(session.id, _openedAt.add(const Duration(hours: 2)));
        when(
          () => cashRemote.closeSession(any(), any()),
        ).thenThrow(_apiError(422, 'VALIDATION_ERROR', field: 'closed_at'));
        when(() => cashRemote.getSession(any())).thenThrow(_networkError());

        await push.pushPendingOperations();

        expect(
          (await entryOf('cash_session_close', session.id)).status,
          'rejected',
        );
        expect((await sessionOf(session.id)).rejectionCode, 'VALIDATION_ERROR');
      },
    );

    for (final (label, error) in [
      ('5. erreur réseau', _networkError()),
      ('6. erreur serveur 503', _apiError(503, 'SERVICE_UNAVAILABLE')),
      ('erreur serveur 500', _apiError(500, 'INTERNAL_ERROR')),
    ]) {
      test('$label : réessayée', () async {
        final session = await openAccepted();
        await closeAt(session.id, _openedAt.add(const Duration(hours: 2)));
        when(() => cashRemote.closeSession(any(), any())).thenThrow(error);

        final sent = push.pushPendingOperations();
        await expectLater(
          sent,
          error.type == DioExceptionType.connectionError
              ? throwsA(isA<ConnectionException>())
              : completes,
        );

        expectRetried(await entryOf('cash_session_close', session.id));
        verifyNever(() => cashRemote.getSession(any()));
      });
    }

    for (final (field, code) in [
      ('closing_note', cashClosingNoteRequiredCode),
      ('counted_amount', 'VALIDATION_ERROR'),
    ]) {
      test('7. VALIDATION_ERROR sur $field : refus « $code »', () async {
        final session = await openAccepted();
        await closeAt(session.id, _openedAt.add(const Duration(hours: 2)));
        when(
          () => cashRemote.closeSession(any(), any()),
        ).thenThrow(_apiError(422, 'VALIDATION_ERROR', field: field));

        await push.pushPendingOperations();

        expect(
          (await entryOf('cash_session_close', session.id)).status,
          'rejected',
        );
        expect((await sessionOf(session.id)).rejectionCode, code);
        verifyNever(() => cashRemote.getSession(any()));
      });
    }

    test('8. clôture déjà synchronisée : aucun renvoi', () async {
      final session = await openAccepted();
      await closeAt(session.id, _openedAt.add(const Duration(hours: 2)));
      closeAccepted();

      await push.pushPendingOperations();

      verify(() => cashRemote.closeSession(any(), any())).called(1);
      expect(
        (await entryOf('cash_session_close', session.id)).status,
        'synced',
      );
    });
  });
}
