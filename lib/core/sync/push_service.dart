import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:logger/logger.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/api_models/cash_session_dto.dart';
import '../../core/network/api_models/category_dto.dart';
import '../../core/network/api_models/product_dto.dart';
import '../utils/barcode_utils.dart';
import '../../core/network/api_models/sale_dto.dart';
import '../../core/network/api_models/sale_return_dto.dart';
import '../../core/network/api_models/sync_changes_dto.dart';
import '../../core/network/api_models/sync_responses_dto.dart';
import '../../database/app_database.dart';
import 'cash_sync_closure.dart';
import 'cash_sync_remote_datasource.dart';
import 'sync_queue_repository.dart';
import 'sync_remote_datasource.dart';

/// Service qui envoie les changements locaux (ventes, retours, caisse,
/// catalogue) au serveur.
class PushService {
  /// Constructeur.
  PushService({
    required SyncRemoteDataSource remoteDataSource,
    required CashRegisterRemoteDataSource cashRemoteDataSource,
    required SyncQueueRepository queueRepository,
    required AppDatabase db,
    Logger? logger,
  }) : _remoteDataSource = remoteDataSource,
       _cashRemote = cashRemoteDataSource,
       _queueRepository = queueRepository,
       _db = db,
       _logger = logger;

  final SyncRemoteDataSource _remoteDataSource;
  final CashRegisterRemoteDataSource _cashRemote;
  final SyncQueueRepository _queueRepository;
  final AppDatabase _db;
  final Logger? _logger;

  /// Boutique suspendue : refus temporaire, les [entries] restent en attente
  /// sans essai compté ni refus définitif. Retourne true si c'est le cas.
  Future<bool> _keepIfSuspended(
    Object error,
    List<SyncQueueData> entries,
  ) async {
    if (storeSuspensionOf(error) == null) return false;
    await _queueRepository.releaseToPending(entries.map((e) => e.id).toList());
    _logger?.w('Store suspended: ${entries.length} entries kept for later');
    return true;
  }

  /// Interrompt l'envoi si [error] est une connexion impossible (aucune
  /// requête partie) : les suivantes échoueraient aussi, chacune après son
  /// délai d'attente. À appeler une fois les entrées remises en attente.
  ///
  /// Une réponse perdue (`receiveTimeout`) ou une connexion coupée en route
  /// ([HttpException]) n'interrompt rien : elle peut ne concerner que cette
  /// requête.
  void _stopIfUnreachable(Object error) {
    if (error is! DioException) return;
    final cause = error.error;
    if (cause is HttpException) return;
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        cause is ConnectionException) {
      throw parseException(error);
    }
  }

  /// Envoie ventes, retours et opérations de caisse **dans l'ordre de leur
  /// création** (`device_seq`, phase 6a du backend) : le serveur ne
  /// réordonne pas. Ventes consécutives regroupées en lots ; la caisse
  /// s'arrête à la première entrée non envoyée (ouverture → mouvements →
  /// clôture, et pas de 2e ouverture avant la 1re clôture) ; ventes et
  /// retours continuent. Les événements de l'appareil partent ensuite
  /// (phase 9) : ils citent parfois une session de caisse.
  ///
  /// Lève [ConnectionException] dès que le serveur est injoignable ; tout ce
  /// qui n'est pas parti reste en file.
  Future<void> pushPendingOperations() async {
    try {
      final entries = await _queueRepository.getPendingOperations();
      final sales = <SyncQueueData>[];
      final events = <SyncQueueData>[];
      var cashBlocked = false;

      Future<void> flushSales() async {
        if (sales.isEmpty) return;
        await _pushSalesBatch(List.of(sales));
        sales.clear();
      }

      for (final entry in entries) {
        if (entry.entityType == SyncQueueRepository.activityEventType) {
          events.add(entry);
          continue;
        }
        if (entry.entityType == 'sale') {
          sales.add(entry);
          if (sales.length == _salesBatchSize) await flushSales();
          continue;
        }
        await flushSales();
        if (entry.entityType == 'sale_return') {
          await _pushReturn(entry);
          continue;
        }
        if (cashBlocked) continue;
        switch (entry.entityType) {
          case 'cash_session_open':
            await _pushCashSessionOpen(entry);
          case 'cash_movement':
            await _pushCashMovement(entry);
          case 'cash_session_close':
            await _pushCloseEntry(entry);
        }
        final status = await _queueRepository.statusOf(entry.id);
        if (status != 'synced' && status != 'rejected') cashBlocked = true;
      }
      await flushSales();
      await _pushActivityEvents(events);
    } on ConnectionException {
      rethrow;
    } catch (e, st) {
      _logger?.e('Push pending operations failed', error: e, stackTrace: st);
    }
  }

  /// Taille maximale d'un lot de ventes (limite du backend).
  static const _salesBatchSize = 50;

  /// Taille maximale d'un lot d'événements (limite du backend).
  static const _activityBatchSize = 50;

  /// Envoie les événements de l'appareil par lots, dans l'ordre de la file.
  /// Un événement qui cite une session dont l'ouverture est encore en file
  /// attend, sans essai compté : le serveur le refuserait définitivement
  /// (`cash_session_not_found`).
  Future<void> _pushActivityEvents(List<SyncQueueData> entries) async {
    final ready = <SyncQueueData>[];
    for (final entry in entries) {
      final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
      final details = payload['details'];
      final sessionId = details is Map ? details['cash_session_id'] : null;
      if (sessionId is String &&
          await _hasQueuedEntry('cash_session_open', sessionId)) {
        _logger?.d('Activity ${entry.entityId} waits for its cash session');
        continue;
      }
      ready.add(entry);
    }
    for (var i = 0; i < ready.length; i += _activityBatchSize) {
      final end = i + _activityBatchSize;
      await _pushActivityBatch(
        ready.sublist(i, end < ready.length ? end : ready.length),
      );
    }
  }

  Future<void> _pushActivityBatch(List<SyncQueueData> entries) async {
    await _queueRepository.markSyncingBatch(entries.map((e) => e.id).toList());
    final byId = {for (final e in entries) e.entityId: e};
    try {
      final response = await _remoteDataSource.pushActivity(
        ActivitySyncBatchRequestDto(
          events: [
            for (final e in entries)
              jsonDecode(e.payload) as Map<String, dynamic>,
          ],
        ),
      );
      for (final result in response.results) {
        final entry = byId.remove(result.id);
        if (entry == null) continue;
        switch (result.status) {
          case 'created' || 'already_exists':
            await _queueRepository.markSynced(entry.id);
          case 'rejected':
            // Refus d'auteur, membre ou session inconnus : jamais renvoyé,
            // visible dans « Opérations refusées ».
            await _queueRepository.markRejected(
              entry.id,
              result.errorCode ?? 'rejected',
            );
            _logger?.w('Activity ${result.id} rejected: ${result.errorCode}');
          default:
            await _queueRepository.incrementRetry(
              entry.id,
              result.error ?? 'Activity sync status: ${result.status}',
            );
        }
      }
      // Sans résultat (réponse incomplète) : réessayé.
      for (final entry in byId.values) {
        await _queueRepository.incrementRetry(entry.id, 'No result');
      }
    } catch (e) {
      if (await _keepIfSuspended(e, entries)) return;
      final status = e is DioException ? e.response?.statusCode : null;
      if (status != null &&
          status >= 400 &&
          status < 500 &&
          !const {401, 408, 429}.contains(status)) {
        // Lot refusé (422 : schéma) : le renvoyer échouerait de nouveau.
        for (final entry in entries) {
          await _queueRepository.markRejected(entry.id, 'invalid_payload');
        }
        _logger?.w('Activity batch rejected: $status');
        return;
      }
      for (final entry in entries) {
        await _queueRepository.incrementRetry(entry.id, 'Push failed: $e');
      }
      _logger?.i('Activity push failed (will retry): $e');
      _stopIfUnreachable(e);
    }
  }

  /// Envoie un lot de ventes.
  Future<void> _pushSalesBatch(List<SyncQueueData> entries) async {
    // Marque tout comme en cours de synchro en une seule opération DB
    await _queueRepository.markSyncingBatch(entries.map((e) => e.id).toList());

    try {
      // Construction de la requête
      final sales = <SaleCreateDto>[];
      final entryMap = <String, SyncQueueData>{};

      for (final entry in entries) {
        entryMap[entry.entityId] = entry;
        final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
        sales.add(SaleCreateDto.fromJson(payload));
      }
      final detached = await _rejectedOpenSessionIds(
        sales.map((s) => s.cashSessionId),
      );
      for (var i = 0; i < sales.length; i++) {
        if (detached.contains(sales[i].cashSessionId)) {
          _logger?.w(
            'Sale ${sales[i].id} sent without its cash session '
            '${sales[i].cashSessionId} (open rejected)',
          );
          sales[i] = sales[i].copyWith(cashSessionId: null);
        }
      }

      // Appel au backend
      final response = await _remoteDataSource.pushSales(
        SalesSyncBatchRequestDto(sales: sales),
      );

      // Traitement des résultats
      for (final result in response.results) {
        final entry = entryMap[result.id];
        if (entry == null) continue;

        switch (result.status) {
          case 'created':
          case 'already_exists':
            // Les deux sont traités comme un succès (idempotence). Le numéro de
            // reçu attribué par le serveur remplace le provisoire (0) sans
            // attendre le pull, qui filtre par date et peut ne jamais la
            // renvoyer.
            final receiptNumber = result.receiptNumber;
            await _db.transaction(() async {
              if (receiptNumber != null && receiptNumber > 0) {
                await (_db.update(
                  _db.sales,
                )..where((t) => t.id.equals(result.id))).write(
                  SalesCompanion(receiptNumber: drift.Value(receiptNumber)),
                );
              }
              await _queueRepository.markSynced(entry.id);
            });
            if (result.status == 'already_exists') {
              _logger?.i('Sale ${result.id} already synced (idempotent)');
            }
            break;
          case 'rejected':
            // Refus définitif (auteur désactivé, rôle insuffisant, appareil
            // inconnu…) : jamais renvoyée, visible dans « Opérations
            // refusées ». La vente reste sur le téléphone : l'argent a été
            // encaissé.
            await _queueRepository.markRejected(
              entry.id,
              result.errorCode ?? 'rejected',
            );
            _logger?.w('Sale ${result.id} rejected: ${result.errorCode}');
          case 'failed':
            // Incrémente le compteur d'essais ; la vente reste réessayée
            // même au-delà du seuil (une vente n'est jamais abandonnée).
            final errorMsg = result.error ?? 'Unknown error';
            final reachedMax = await _queueRepository.incrementRetry(
              entry.id,
              errorMsg,
            );
            if (reachedMax) {
              _logger?.w('Sale ${result.id} keeps failing: $errorMsg');
            } else {
              _logger?.i('Sale ${result.id} failed (will retry): $errorMsg');
            }
            break;
          default:
            _logger?.w('Unknown sale sync result status: ${result.status}');
        }
      }
    } catch (e, st) {
      if (await _keepIfSuspended(e, entries)) return;
      // Erreur réseau : on compte l'essai, les ventes seront renvoyées au
      // prochain cycle.
      for (final entry in entries) {
        await _queueRepository.incrementRetry(entry.id, 'Network error: $e');
      }
      _logger?.e('Push sales batch failed', error: e, stackTrace: st);
      _stopIfUnreachable(e);
    }
  }

  Future<void> _pushReturn(SyncQueueData entry) async {
    await _queueRepository.markSyncing(entry.id);
    try {
      var payload = SaleReturnCreateDto.fromJson(
        jsonDecode(entry.payload) as Map<String, dynamic>,
      );
      if ((await _rejectedOpenSessionIds([payload.cashSessionId])).isNotEmpty) {
        _logger?.w(
          'Return ${payload.id} sent without its cash session '
          '${payload.cashSessionId} (open rejected)',
        );
        payload = payload.copyWith(cashSessionId: null);
      }
      final response = await _remoteDataSource.pushReturns(
        ReturnsSyncBatchRequestDto(returns: [payload]),
      );
      final result = response.results.single;
      switch (result.status) {
        case 'created':
        case 'already_exists':
          await _db.transaction(() async {
            await (_db.update(
              _db.saleReturns,
            )..where((r) => r.id.equals(entry.entityId))).write(
              SaleReturnsCompanion(
                returnNumber: drift.Value(result.returnNumber ?? 0),
                syncStatus: const drift.Value('synced'),
              ),
            );
            await _queueRepository.markSynced(entry.id);
          });
        case 'rejected':
          await _rejectReturn(
            entry,
            result.errorCode ?? 'rejected',
            result.error ?? 'Rejected',
          );
        default:
          await _queueRepository.incrementRetry(
            entry.id,
            result.error ?? 'Unknown return sync status: ${result.status}',
          );
      }
    } catch (e) {
      if (await _keepIfSuspended(e, [entry])) return;
      final status = e is DioException ? e.response?.statusCode : null;
      if (status != null && status >= 400 && status < 500) {
        // Payload refusé (422…) : le renvoyer échouerait de nouveau.
        await _rejectReturn(
          entry,
          'invalid_payload',
          'Server rejected: $status ${(e as DioException).response?.data}',
        );
        return;
      }
      await _queueRepository.incrementRetry(entry.id, 'Push failed: $e');
      _logger?.i('Return ${entry.entityId} push failed (will retry): $e');
      _stopIfUnreachable(e);
    }
  }

  /// Refus définitif d'un retour : statut « rejected » visible par le
  /// commerçant, remise en stock locale annulée, entrée retirée de l'envoi.
  Future<void> _rejectReturn(
    SyncQueueData entry,
    String code,
    String error,
  ) async {
    await _db.transaction(() async {
      await (_db.update(
        _db.saleReturns,
      )..where((r) => r.id.equals(entry.entityId))).write(
        SaleReturnsCompanion(
          syncStatus: const drift.Value('rejected'),
          rejectionCode: drift.Value(code),
        ),
      );
      final restocked = await (_db.select(
        _db.saleReturnItems,
      )..where((i) => i.returnId.equals(entry.entityId) & i.restocked)).get();
      for (final item in restocked) {
        await _db.customUpdate(
          'UPDATE products SET current_stock = current_stock - ? '
          'WHERE id = ? AND current_stock IS NOT NULL',
          variables: [
            drift.Variable.withInt(item.quantity),
            drift.Variable.withString(item.productId ?? ''),
          ],
          updates: {_db.products},
        );
      }
      await _queueRepository.markRejected(entry.id, '$code: $error');
    });
    _logger?.w('Return ${entry.entityId} rejected by server: $code $error');
  }

  // ---------------------------------------------------------------------
  // Sessions de caisse (api.md, « Sessions de caisse »). Une requête par
  // entrée : un refus n'en bloque pas d'autres. Les payloads en file portent
  // `session_id` pour construire l'URL ; il est retiré du corps.
  // ---------------------------------------------------------------------

  static const _queuedStatuses = ['pending', 'syncing', 'failed'];

  Future<void> _pushCashSessionOpen(SyncQueueData entry) async {
    await _queueRepository.markSyncing(entry.id);
    try {
      final body = CashSessionOpenRequestDto.fromJson(_cashBody(entry));
      await _cashRemote.openSession(body);
      await _db.transaction(() async {
        // Clôture encore en file : la session reste « pending » jusqu'à la
        // réponse du serveur à la clôture.
        if (!await _hasQueuedEntry('cash_session_close', entry.entityId)) {
          await _writeCashSession(
            entry.entityId,
            const CashSessionsCompanion(syncStatus: drift.Value('synced')),
          );
        }
        await _queueRepository.markSynced(entry.id);
      });
    } catch (e) {
      final code = await _definitiveCashError(e, [entry]);
      if (code == null) return;
      // CASH_SESSION_ALREADY_OPEN, IDEMPOTENCY_CONFLICT, VALIDATION_ERROR…
      await _rejectCashSession(entry, code);
      _logger?.w('Cash session ${entry.entityId} open rejected: $code');
    }
  }

  Future<void> _pushCashMovement(SyncQueueData entry) async {
    final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
    final sessionId = payload['session_id'] as String;
    if (await _isCashOpenRejected(sessionId)) {
      // La session n'existe pas côté serveur : le mouvement obtiendrait 404
      // indéfiniment.
      await _rejectCashMovement(entry, cashSessionOpenRejectedCode);
      return;
    }
    if (payload['type'] == 'cash_out' &&
        await _hasEarlierSessionOperations(sessionId, entry.id)) {
      // Le serveur verrait un solde incomplet et répondrait
      // INSUFFICIENT_CASH (refus définitif) : la sortie reste en attente, sans
      // essai compté, comme une clôture.
      _logger?.d('Cash out ${entry.entityId} waits for session operations');
      return;
    }
    await _queueRepository.markSyncing(entry.id);
    try {
      final body = CashMovementCreateRequestDto.fromJson(_cashBody(entry));
      await _cashRemote.createMovement(sessionId, body);
      await _db.transaction(() async {
        await _writeCashMovement(
          entry.entityId,
          const CashMovementsCompanion(syncStatus: drift.Value('synced')),
        );
        await _queueRepository.markSynced(entry.id);
      });
    } catch (e) {
      // 404 : l'ouverture n'est pas encore connue du serveur, réessayé.
      final code = await _definitiveCashError(e, [entry]);
      if (code == null) return;
      // INSUFFICIENT_CASH, CASH_SESSION_CLOSED, IDEMPOTENCY_CONFLICT… Le
      // mouvement refusé sort du solde théorique local.
      await _rejectCashMovement(entry, code);
    }
  }

  Future<void> _rejectCashMovement(SyncQueueData entry, String code) async {
    await _db.transaction(() async {
      await _writeCashMovement(
        entry.entityId,
        CashMovementsCompanion(
          syncStatus: const drift.Value('rejected'),
          rejectionCode: drift.Value(code),
        ),
      );
      await _queueRepository.markRejected(entry.id, code);
    });
    _logger?.w('Cash movement ${entry.entityId} rejected: $code');
  }

  /// Clôture : refusée si l'ouverture l'a été, retenue tant qu'une
  /// opération de la session attend, sinon envoyée.
  Future<void> _pushCloseEntry(SyncQueueData entry) async {
    // Avant l'attente : les ventes d'une session inconnue du serveur
    // échouent indéfiniment et la retiendraient pour toujours.
    if (await _isCashOpenRejected(entry.entityId)) {
      await _rejectCashSession(entry, cashSessionOpenRejectedCode);
      return;
    }
    if (await _hasUnsyncedSessionOperations(entry.entityId)) {
      // Reste en attente, sans essai compté.
      _logger?.d('Cash session ${entry.entityId} close waits');
      return;
    }
    await _pushCashSessionClose(await _repairCloseBeforeOpen(entry));
  }

  /// Vrai s'il reste en file (en attente, en cours ou en échec) l'ouverture
  /// de la session, ou une vente, un retour ou un mouvement qui s'y
  /// rattache.
  Future<bool> _hasUnsyncedSessionOperations(String sessionId) async {
    final row = await _db
        .customSelect(
          'SELECT EXISTS ('
          '  SELECT 1 FROM sync_queue q'
          "  WHERE q.status IN ('pending', 'syncing', 'failed') AND ("
          "    (q.entity_type = 'cash_session_open' AND q.entity_id = ?1)"
          "    OR (q.entity_type = 'sale' AND q.entity_id IN"
          '      (SELECT id FROM sales WHERE cash_session_id = ?1))'
          "    OR (q.entity_type = 'sale_return' AND q.entity_id IN"
          '      (SELECT id FROM sale_returns WHERE cash_session_id = ?1))'
          "    OR (q.entity_type = 'cash_movement' AND q.entity_id IN"
          '      (SELECT id FROM cash_movements WHERE session_id = ?1))'
          '  )'
          ') AS waiting',
          variables: [drift.Variable.withString(sessionId)],
          readsFrom: {
            _db.syncQueue,
            _db.sales,
            _db.saleReturns,
            _db.cashMovements,
          },
        )
        .getSingle();
    return row.read<bool>('waiting');
  }

  /// Vrai s'il reste en file (en attente, en cours ou en échec) une vente ou
  /// un retour de la session, ou un mouvement de la session mis en file avant
  /// l'entrée [queueId] : le solde du serveur ne les compte pas encore.
  Future<bool> _hasEarlierSessionOperations(
    String sessionId,
    int queueId,
  ) async {
    final row = await _db
        .customSelect(
          'SELECT EXISTS ('
          '  SELECT 1 FROM sync_queue q'
          "  WHERE q.status IN ('pending', 'syncing', 'failed') AND ("
          "    (q.entity_type = 'sale' AND q.entity_id IN"
          '      (SELECT id FROM sales WHERE cash_session_id = ?1))'
          "    OR (q.entity_type = 'sale_return' AND q.entity_id IN"
          '      (SELECT id FROM sale_returns WHERE cash_session_id = ?1))'
          "    OR (q.entity_type = 'cash_movement' AND q.id < ?2"
          '      AND q.entity_id IN'
          '      (SELECT id FROM cash_movements WHERE session_id = ?1))'
          '  )'
          ') AS waiting',
          variables: [
            drift.Variable.withString(sessionId),
            drift.Variable.withInt(queueId),
          ],
          readsFrom: {
            _db.syncQueue,
            _db.sales,
            _db.saleReturns,
            _db.cashMovements,
          },
        )
        .getSingle();
    return row.read<bool>('waiting');
  }

  /// Vrai si une entrée [entityType] de [entityId] reste à envoyer.
  Future<bool> _hasQueuedEntry(String entityType, String entityId) async {
    final rows =
        await (_db.select(_db.syncQueue)
              ..where((q) => q.entityType.equals(entityType))
              ..where((q) => q.entityId.equals(entityId))
              ..where((q) => q.status.isIn(_queuedStatuses)))
            .get();
    return rows.isNotEmpty;
  }

  /// Parmi [sessionIds], les sessions dont le serveur a refusé l'ouverture.
  ///
  /// Une vente ou un retour d'une telle session est envoyé sans
  /// `cash_session_id` (le serveur accepte les opérations hors caisse) : sinon
  /// il échouerait indéfiniment (« cash session not found »), et le chiffre
  /// d'affaires ne serait jamais enregistré. Seul le corps envoyé change : le
  /// payload en file, l'id (clé d'idempotence) et le `cash_session_id` local
  /// (trace de la caisse d'origine) restent intacts. Une ouverture en échec
  /// réseau ou serveur n'est pas `rejected` : ses opérations attendent.
  Future<Set<String>> _rejectedOpenSessionIds(
    Iterable<String?> sessionIds,
  ) async {
    final ids = sessionIds.nonNulls.toSet();
    if (ids.isEmpty) return const {};
    final rows =
        await (_db.select(_db.syncQueue)
              ..where((q) => q.entityType.equals('cash_session_open'))
              ..where((q) => q.entityId.isIn(ids))
              ..where((q) => q.status.equals('rejected')))
            .get();
    return {for (final row in rows) row.entityId};
  }

  /// Vrai si le serveur a refusé l'ouverture de la session : elle n'existe
  /// pas côté serveur.
  Future<bool> _isCashOpenRejected(String sessionId) async {
    final rows =
        await (_db.select(_db.syncQueue)
              ..where((q) => q.entityType.equals('cash_session_open'))
              ..where((q) => q.entityId.equals(sessionId))
              ..where((q) => q.status.equals('rejected')))
            .get();
    return rows.isNotEmpty;
  }

  /// `closed_at` en file et `opened_at` local de la session de [entry] ; null
  /// si la session ou l'horodatage manque.
  Future<({DateTime closedAt, DateTime openedAt})?> _closeTimes(
    SyncQueueData entry,
  ) async {
    final session = await (_db.select(
      _db.cashSessions,
    )..where((s) => s.id.equals(entry.entityId))).getSingleOrNull();
    final raw =
        (jsonDecode(entry.payload) as Map<String, dynamic>)['closed_at'];
    final closedAt = raw is String ? DateTime.tryParse(raw) : null;
    if (session == null || closedAt == null) return null;
    return (closedAt: closedAt, openedAt: session.openedAt);
  }

  /// Distingue, parmi les VALIDATION_ERROR sur `closed_at` (toujours
  /// définitives), la clôture antérieure à l'ouverture, refusée avec son
  /// propre motif. Vrai si `closed_at` en file précède l'`opened_at`
  /// enregistré par le serveur. Lecture impossible : faux, la clôture est
  /// refusée avec le motif générique.
  Future<bool> _closedBeforeServerOpen(SyncQueueData entry) async {
    try {
      final times = await _closeTimes(entry);
      final detail = await _cashRemote.getSession(entry.entityId);
      final serverOpenedAt = DateTime.parse(detail.session.openedAt);
      return times != null && times.closedAt.isBefore(serverOpenedAt);
    } catch (e) {
      _logger?.i('Cash session ${entry.entityId}: open time unreadable: $e');
      return false;
    }
  }

  /// Clôture mise en file par une version de l'app qui ne bornait pas
  /// `closed_at` : si l'horloge avait reculé, `closed_at` est antérieur à
  /// `opened_at` et le serveur la refuserait à chaque envoi. On la ramène à
  /// `opened_at`, dans le payload et la session locale, en une transaction.
  ///
  /// Sans risque pour l'idempotence : la clé reste l'id de la session (dans
  /// l'URL) et le serveur, qui refuse closed_at < opened_at avant toute
  /// écriture, n'a jamais enregistré cette clôture. Seule une entrée encore
  /// en attente ou en échec est modifiée, jamais une clôture acceptée
  /// (`synced`) ou refusée. Retourne l'entrée à envoyer.
  Future<SyncQueueData> _repairCloseBeforeOpen(SyncQueueData entry) async {
    final times = await _closeTimes(entry);
    if (times == null || !times.closedAt.isBefore(times.openedAt)) {
      return entry;
    }
    return _db.transaction(() async {
      final current = await (_db.select(
        _db.syncQueue,
      )..where((q) => q.id.equals(entry.id))).getSingle();
      if (!const {'pending', 'failed'}.contains(current.status)) {
        return current;
      }
      final payload = Map<String, dynamic>.from(
        jsonDecode(current.payload) as Map<String, dynamic>,
      )..['closed_at'] = times.openedAt.toUtc().toIso8601String();
      await (_db.update(_db.syncQueue)..where((q) => q.id.equals(entry.id)))
          .write(SyncQueueCompanion(payload: drift.Value(jsonEncode(payload))));
      await _writeCashSession(
        entry.entityId,
        CashSessionsCompanion(closedAt: drift.Value(times.openedAt)),
      );
      _logger?.w(
        'Cash session ${entry.entityId} close: closed_at before opened_at, '
        'repaired to opened_at',
      );
      return (_db.select(
        _db.syncQueue,
      )..where((q) => q.id.equals(entry.id))).getSingle();
    });
  }

  Future<void> _pushCashSessionClose(SyncQueueData entry) async {
    await _queueRepository.markSyncing(entry.id);
    final sessionId = entry.entityId;
    try {
      // Payload figé à la clôture locale : même closed_at à chaque retry.
      final body = CashSessionCloseRequestDto.fromJson(_cashBody(entry));
      final detail = await _cashRemote.closeSession(sessionId, body);
      await _db.transaction(() async {
        await _applyServerClosure(sessionId, detail);
        await _writeCashSession(
          sessionId,
          const CashSessionsCompanion(
            syncStatus: drift.Value('synced'),
            rejectionCode: drift.Value(null),
          ),
        );
        await _queueRepository.markSynced(entry.id);
      });
    } catch (e) {
      final error = _cashApiError(e);
      if (error != null &&
          error.statusCode == 409 &&
          error.code == 'CASH_SESSION_CLOSED') {
        await _alignOnServerClosure(entry, error.code);
        return;
      }
      if (error != null &&
          error.code == 'VALIDATION_ERROR' &&
          error.field == 'closed_at' &&
          await _closedBeforeServerOpen(entry)) {
        await _rejectCashSession(entry, cashClosedBeforeOpenedCode);
        _logger?.w(
          'Cash session $sessionId close rejected: closed_at before opened_at',
        );
        return;
      }
      final code = await _definitiveCashError(e, [entry]);
      if (code == null) return;
      // Le serveur a recalculé un autre solde et exige un commentaire : la
      // session reste ouverte côté serveur, le commerçant renvoie la clôture
      // avec un commentaire.
      final rejection =
          error?.code == 'VALIDATION_ERROR' && error?.field == 'closing_note'
          ? cashClosingNoteRequiredCode
          : code;
      await _rejectCashSession(entry, rejection);
      _logger?.w('Cash session $sessionId close rejected: $rejection');
    }
  }

  /// La session est déjà clôturée côté serveur avec d'autres valeurs : la
  /// clôture serveur fait foi pour le solde figé et l'écart, l'entrée est
  /// refusée et la session porte [code].
  Future<void> _alignOnServerClosure(SyncQueueData entry, String code) async {
    final sessionId = entry.entityId;
    try {
      final detail = await _cashRemote.getSession(sessionId);
      await _db.transaction(() async {
        await _applyServerClosure(sessionId, detail);
        await _rejectCashSession(entry, code);
      });
      _logger?.w('Cash session $sessionId already closed on server');
    } catch (e) {
      // Lecture impossible : la clôture est renvoyée au prochain cycle et
      // obtiendra de nouveau 409, puis cette lecture.
      if (await _keepIfSuspended(e, [entry])) return;
      await _queueRepository.incrementRetry(entry.id, 'Push failed: $e');
      _stopIfUnreachable(e);
    }
  }

  Future<void> _applyServerClosure(
    String sessionId,
    CashSessionDetailDto detail,
  ) => applyCashServerClosure(
    _db,
    sessionId,
    // Session clôturée : même montant figé dans la session et le résumé.
    expected: detail.session.expectedAmount ?? detail.summary.expectedAmount,
    discrepancy: detail.session.discrepancyAmount,
    serverRecalculated: detail.summary.serverRecalculated,
  );

  /// Refus définitif d'une ouverture ou d'une clôture : la session porte
  /// [code] et l'entrée sort de l'envoi.
  Future<void> _rejectCashSession(SyncQueueData entry, String code) {
    return _db.transaction(() async {
      await _writeCashSession(
        entry.entityId,
        CashSessionsCompanion(
          syncStatus: const drift.Value('rejected'),
          rejectionCode: drift.Value(code),
        ),
      );
      await _queueRepository.markRejected(entry.id, code);
    });
  }

  /// Corps JSON d'une requête de caisse : le payload en file sans
  /// `session_id`, qui ne sert qu'à l'URL.
  static Map<String, dynamic> _cashBody(SyncQueueData entry) =>
      Map<String, dynamic>.from(
        jsonDecode(entry.payload) as Map<String, dynamic>,
      )..remove('session_id');

  /// L'erreur API (statut, `code`, `field` du corps) portée par [error], null
  /// sans réponse HTTP (réseau) ou pour une autre exception.
  static ApiException? _cashApiError(Object error) {
    if (error is! DioException) return null;
    final status = error.response?.statusCode;
    if (status == null) return null;
    if (error.response?.data is! Map<String, dynamic>?) {
      return ApiException(
        statusCode: status,
        code: 'UNKNOWN',
        detail: '${error.response?.data}',
      );
    }
    final parsed = parseException(error);
    return parsed is ApiException ? parsed : null;
  }

  /// Traite l'échec d'une requête de caisse. Retourne le code du refus
  /// définitif (4xx), ou null après avoir laissé [entries] en attente :
  /// boutique suspendue (sans essai compté), réseau, 5xx, 404 (session pas
  /// encore connue du serveur), 401, 408 et 429 (essai compté).
  ///
  /// Une heure de téléphone en avance n'est plus refusée (phase 10 du
  /// backend : l'opération est enregistrée à l'heure du serveur) ; un
  /// VALIDATION_ERROR sur un horodatage (heure sans fuseau, clôture avant
  /// l'ouverture) est donc définitif comme les autres.
  Future<String?> _definitiveCashError(
    Object error,
    List<SyncQueueData> entries,
  ) async {
    if (await _keepIfSuspended(error, entries)) return null;
    final api = _cashApiError(error);
    if (api != null &&
        api.statusCode >= 400 &&
        api.statusCode < 500 &&
        !const {401, 404, 408, 429}.contains(api.statusCode)) {
      return api.code;
    }
    for (final entry in entries) {
      await _queueRepository.incrementRetry(entry.id, 'Push failed: $error');
    }
    _logger?.i('Cash push failed (will retry): $error');
    _stopIfUnreachable(error);
    return null;
  }

  Future<void> _writeCashSession(String id, CashSessionsCompanion values) =>
      (_db.update(
        _db.cashSessions,
      )..where((s) => s.id.equals(id))).write(values);

  Future<void> _writeCashMovement(String id, CashMovementsCompanion values) =>
      (_db.update(
        _db.cashMovements,
      )..where((m) => m.id.equals(id))).write(values);

  /// Envoie tous les changements de produits en attente au serveur.
  /// Synchro par état avec résolution de conflit (le serveur gagne).
  Future<void> pushPendingProductChanges() async {
    try {
      final entries = await _queueRepository.getEntriesByType('product');
      if (entries.isEmpty) {
        _logger?.d('No pending product changes to push');
        return;
      }

      // Catégories pas encore acceptées par le serveur (en file, ou en attente
      // de fusion après un conflit de nom) : un produit qui y fait référence
      // serait refusé (422) et marqué en échec définitif. On le garde en
      // attente jusqu'au cycle où sa catégorie est connue du serveur.
      final pendingCategoryIds = {
        for (final e in await _queueRepository.getEntriesByType('category'))
          e.entityId,
        for (final c in await (_db.select(
          _db.categories,
        )..where((c) => c.dirty.equals(true))).get())
          c.id,
      };

      for (final entry in entries) {
        final categoryId = _payloadCategoryId(entry);
        if (categoryId != null && pendingCategoryIds.contains(categoryId)) {
          _logger?.d(
            'Product ${entry.entityId} waits for category $categoryId',
          );
          continue;
        }
        await _pushProductChange(entry);
      }
    } on ConnectionException {
      rethrow;
    } catch (e, st) {
      _logger?.e('Push pending products failed', error: e, stackTrace: st);
    }
  }

  static String? _payloadCategoryId(SyncQueueData entry) {
    try {
      final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
      return payload['category_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Envoie les changements de catégories en attente (ADR-0008). À appeler
  /// avant [pushPendingProductChanges].
  Future<void> pushPendingCategoryChanges() async {
    try {
      final entries = await _queueRepository.getEntriesByType('category');
      for (final entry in entries) {
        await _pushCategoryChange(entry);
      }
    } on ConnectionException {
      rethrow;
    } catch (e, st) {
      _logger?.e('Push pending categories failed', error: e, stackTrace: st);
    }
  }

  Future<void> _pushCategoryChange(SyncQueueData entry) async {
    await _queueRepository.markSyncing(entry.id);
    try {
      final item = CategorySyncItemDto.fromJson(
        jsonDecode(entry.payload) as Map<String, dynamic>,
      );
      final response = await _remoteDataSource.pushCategory(item);
      await _handleCategoryResponse(entry, response);
    } catch (e) {
      if (await _keepIfSuspended(e, [entry])) return;
      // 409 : Dio lève une exception, la réponse porte l'état serveur.
      if (e is DioException && e.response?.statusCode == 409) {
        final data = e.response?.data;
        final response = data is Map<String, dynamic>
            ? CategorySyncResponseDto.fromJson(data)
            : const CategorySyncResponseDto(status: 'conflict');
        await _handleCategoryResponse(entry, response);
        return;
      }
      if (e is DioException &&
          e.response?.statusCode != null &&
          e.response!.statusCode! >= 400 &&
          e.response!.statusCode! < 500) {
        await _queueRepository.markRejected(
          entry.id,
          'Server rejected: ${e.response!.statusCode} ${e.response?.data}',
        );
        return;
      }
      await _queueRepository.incrementRetry(entry.id, 'Push failed: $e');
      _logger?.i('Category ${entry.entityId} push failed (will retry): $e');
      _stopIfUnreachable(e);
    }
  }

  Future<void> _handleCategoryResponse(
    SyncQueueData entry,
    CategorySyncResponseDto response,
  ) async {
    final serverState = response.serverState;
    if (response.status == 'conflict' && serverState != null) {
      // Le serveur a un état plus récent : il l'emporte.
      await _db
          .into(_db.categories)
          .insertOnConflictUpdate(
            CategoriesCompanion(
              id: drift.Value(serverState.id),
              name: drift.Value(serverState.name),
              dirty: const drift.Value(false),
              updatedAt: drift.Value(DateTime.parse(serverState.updatedAt)),
              deletedAt: drift.Value(
                serverState.deletedAt != null
                    ? DateTime.parse(serverState.deletedAt!)
                    : null,
              ),
            ),
          );
    } else if (response.status != 'conflict') {
      await (_db.update(_db.categories)
            ..where((c) => c.id.equals(entry.entityId)))
          .write(const CategoriesCompanion(dirty: drift.Value(false)));
    }
    // Conflit sans état serveur = nom déjà pris par une autre catégorie : la
    // catégorie locale reste marquée « dirty » et sera fusionnée avec celle du
    // serveur au prochain pull (voir PullService).
    await _queueRepository.markSynced(entry.id);
  }

  /// Envoie le changement d'un seul produit.
  Future<void> _pushProductChange(SyncQueueData entry) async {
    await _queueRepository.markSyncing(entry.id);

    try {
      final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
      ProductSyncItemDto productItem;
      try {
        final parsed = ProductSyncItemDto.fromJson(payload);
        // Réapplique normalizeBarcode pour que tout code-barres enregistré
        // avant l'ajout de la validation du format soit nettoyé avant
        // d'atteindre le serveur.
        productItem = parsed.copyWith(
          barcode: normalizeBarcode(parsed.barcode),
        );
      } catch (_) {
        // L'ancien payload utilisait des clés en camelCase — on le reconstruit
        // depuis l'état drift actuel.
        final product = await (_db.select(
          _db.products,
        )..where((p) => p.id.equals(entry.entityId))).getSingleOrNull();
        if (product == null) {
          await _queueRepository.markRejected(
            entry.id,
            'Legacy payload: product not found locally',
          );
          return;
        }
        productItem = ProductSyncItemDto(
          id: product.id,
          name: product.name,
          barcode: normalizeBarcode(product.barcode),
          sellingPrice: product.sellingPrice,
          purchasePrice: product.purchasePrice,
          currentStock: product.currentStock,
          minStock: product.minStock,
          categoryId: product.categoryId,
          clientUpdatedAt: product.updatedAt.toUtc().toIso8601String(),
          deleted: product.deletedAt != null,
        );
        _logger?.i('Product ${entry.entityId} payload repaired from drift');
      }

      final response = await _remoteDataSource.pushProduct(productItem);

      switch (response.status) {
        case 'created':
        case 'updated':
        case 'no_change':
        case 'deleted':
          // Tous les résultats hors conflit sont traités comme un succès
          await _queueRepository.markSynced(entry.id);
          _logger?.i(
            'Product ${entry.entityId} synced (status: ${response.status})',
          );
          break;
        case 'conflict':
          // La version serveur est plus récente ; on écrase la version locale
          // avec server_state
          if (response.serverState != null) {
            await _updateProductFromServerState(response.serverState!);
            _logger?.i(
              'Product ${entry.entityId} conflict resolved (server won)',
            );
          }
          await _queueRepository.markSynced(entry.id);
          break;
        default:
          _logger?.w(
            'Unknown product sync response status: ${response.status}',
          );
      }
    } catch (e) {
      if (await _keepIfSuspended(e, [entry])) return;
      // Conflit 409 : le serveur a un état plus récent ou en conflit.
      // On analyse le corps à la main car Dio lève une exception pour les
      // réponses non-2xx.
      if (e is DioException &&
          e.response?.statusCode == 409 &&
          e.response?.data is Map<String, dynamic>) {
        try {
          final conflictResponse = ProductSyncResponseDto.fromJson(
            e.response!.data as Map<String, dynamic>,
          );
          if (conflictResponse.serverState != null) {
            final storedPayload =
                jsonDecode(entry.payload) as Map<String, dynamic>;
            final clientUpdatedAt = DateTime.parse(
              storedPayload['client_updated_at'] as String,
            );
            final serverUpdatedAt = DateTime.parse(
              conflictResponse.serverState!.updatedAt,
            );

            if (serverUpdatedAt.isBefore(clientUpdatedAt)) {
              // Le client était plus récent (en horodatage) mais le code-barres
              // a été refusé car il est déjà utilisé par un autre produit.
              // On retire le code-barres et on réessaie pour conserver les
              // autres modifications.
              final sentBarcode = storedPayload['barcode'] as String?;
              if (sentBarcode != null) {
                final stripped = Map<String, dynamic>.from(storedPayload)
                  ..['barcode'] = null;
                await (_db.update(_db.products)
                      ..where((p) => p.id.equals(entry.entityId)))
                    .write(const ProductsCompanion(barcode: drift.Value(null)));
                await _queueRepository.resetWithPayload(
                  entry.id,
                  jsonEncode(stripped),
                );
                _logger?.w(
                  'Product ${entry.entityId}: barcode "$sentBarcode" '
                  'rejected (taken by another product) — stripped, will retry',
                );
              } else {
                // Pas de code-barres dans le payload mais toujours un conflit
                // d'horodatage.
                await _updateProductFromServerState(
                  conflictResponse.serverState!,
                );
                await _queueRepository.markSynced(entry.id);
                _logger?.w(
                  'Product ${entry.entityId}: unexpected barcode conflict '
                  '(no barcode in payload) — server state applied',
                );
              }
            } else {
              // Le serveur a vraiment une version plus récente — on l'accepte.
              await _updateProductFromServerState(
                conflictResponse.serverState!,
              );
              _logger?.i(
                'Product ${entry.entityId} conflict resolved (server won)',
              );
              await _queueRepository.markSynced(entry.id);
            }
          } else {
            // Pas de server_state = nouveau produit dont le code-barres est
            // pris par un autre produit.
            // On retire le code-barres et on réessaie pour que le produit soit
            // quand même créé.
            final storedPayload =
                jsonDecode(entry.payload) as Map<String, dynamic>;
            if (storedPayload['barcode'] != null) {
              final stripped = Map<String, dynamic>.from(storedPayload)
                ..['barcode'] = null;
              await (_db.update(_db.products)
                    ..where((p) => p.id.equals(entry.entityId)))
                  .write(const ProductsCompanion(barcode: drift.Value(null)));
              await _queueRepository.resetWithPayload(
                entry.id,
                jsonEncode(stripped),
              );
              _logger?.i(
                'Product ${entry.entityId} barcode conflict — stripped barcode, will retry',
              );
            } else {
              // Déjà sans code-barres et toujours 409 : la version supprimée
              // côté serveur gagne. On abandonne.
              _logger?.i(
                'Product ${entry.entityId} conflict — no server_state, dropping local change',
              );
              await _queueRepository.markSynced(entry.id);
            }
          }
          return;
        } catch (_) {
          // On passe à la logique de réessai si l'analyse échoue.
        }
      }

      // Erreurs client non réessayables (4xx) : on journalise et on marque comme
      // refusé définitivement.
      if (e is DioException &&
          e.response?.statusCode != null &&
          e.response!.statusCode! >= 400 &&
          e.response!.statusCode! < 500) {
        _logger?.w(
          'Product ${entry.entityId} rejected by server '
          '(${e.response!.statusCode}): ${e.response?.data} — marking rejected',
        );
        await _queueRepository.markRejected(
          entry.id,
          'Server rejected: ${e.response!.statusCode} ${e.response?.data}',
        );
        return;
      }

      // Erreur réseau / serveur : on incrémente le compteur d'essais.
      final reachedMax = await _queueRepository.incrementRetry(
        entry.id,
        'Push failed: $e',
      );
      if (reachedMax) {
        _logger?.w('Product ${entry.entityId} keeps failing: $e');
      } else {
        _logger?.i('Product ${entry.entityId} push failed (will retry): $e');
      }
      _stopIfUnreachable(e);
    }
  }

  /// Met à jour un produit local depuis l'état serveur (utilisé en résolution
  /// de conflit).
  Future<void> _updateProductFromServerState(ProductDto serverState) async {
    final deletedAt = serverState.deletedAt != null
        ? DateTime.parse(serverState.deletedAt!)
        : null;

    // min_stock n'est pas encore connu du backend, donc serverState.minStock
    // vaut toujours null — on se replie sur la valeur locale au lieu de
    // l'effacer.
    final current = await (_db.select(
      _db.products,
    )..where((p) => p.id.equals(serverState.id))).getSingleOrNull();

    await _db
        .update(_db.products)
        .replace(
          ProductsCompanion(
            id: drift.Value(serverState.id),
            name: drift.Value(serverState.name),
            barcode: drift.Value(normalizeBarcode(serverState.barcode)),
            sellingPrice: drift.Value(serverState.sellingPrice),
            purchasePrice: drift.Value(serverState.purchasePrice),
            currentStock: drift.Value(serverState.currentStock),
            minStock: drift.Value(serverState.minStock ?? current?.minStock),
            categoryId: drift.Value(serverState.categoryId),
            imageVersion: drift.Value(serverState.imageVersion),
            dirty: const drift.Value(false), // Mark clean after sync
            updatedAt: drift.Value(DateTime.parse(serverState.updatedAt)),
            deletedAt: drift.Value(deletedAt),
          ),
        );
  }
}
