import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' as drift;
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';
import '../session/operation_author.dart';
import 'device_sequence.dart';
import 'rejected_operation.dart';

/// Repository de gestion de la file de synchro (table SyncQueue).
class SyncQueueRepository {
  /// Constructeur. [currentOperator] et [deviceId] servent à figer l'auteur
  /// des opérations (phase 6a du backend) ; sans eux, aucune enveloppe.
  SyncQueueRepository({
    required AppDatabase db,
    Operator? Function()? currentOperator,
    Future<String?> Function()? deviceId,
  }) : _db = db,
       _currentOperator = currentOperator,
       _deviceId = deviceId,
       _sequence = DeviceSequence(db);

  final AppDatabase _db;
  final Operator? Function()? _currentOperator;
  final Future<String?> Function()? _deviceId;
  final DeviceSequence _sequence;

  /// Colonne de l'auteur sur la table locale de chaque type d'opération.
  static const _authorColumns = {
    'sale': ('sales', 'performed_by_member_id'),
    'sale_return': ('sale_returns', 'performed_by_member_id'),
    'cash_movement': ('cash_movements', 'performed_by_member_id'),
    'cash_session_open': ('cash_sessions', 'opened_by_member_id'),
    'cash_session_close': ('cash_sessions', 'closed_by_member_id'),
  };

  static const int _maxRetries = 5;

  /// Nombre en direct des entrées restant à synchroniser (en attente, ou en
  /// échec en attente de nouvel essai).
  Stream<int> watchPendingCount() {
    return (_db.select(_db.syncQueue)
          ..where((row) => row.status.isIn(['pending', 'failed'])))
        .watch()
        .map((rows) => rows.length);
  }

  /// Même file, comptée par type d'entrée (`sale`, `cash_movement`…), en
  /// direct.
  Stream<Map<String, int>> watchPendingByType() {
    return (_db.select(_db.syncQueue)
          ..where((row) => row.status.isIn(['pending', 'failed'])))
        .watch()
        .map((rows) {
          final counts = <String, int>{};
          for (final row in rows) {
            counts.update(row.entityType, (n) => n + 1, ifAbsent: () => 1);
          }
          return counts;
        });
  }

  /// Même nombre, lu maintenant : juste après une synchro, le flux de
  /// [watchPendingCount] peut encore donner l'ancien.
  Future<int> pendingCount() async => (await (_db.select(
    _db.syncQueue,
  )..where((row) => row.status.isIn(['pending', 'failed']))).get()).length;

  /// Opérations refusées définitivement (ventes, retours, caisse), de la
  /// plus récente à la plus ancienne.
  Stream<List<RejectedOperation>> watchRejectedOperations() {
    return (_db.select(_db.syncQueue)
          ..where((t) => t.entityType.isIn(operationTypes))
          ..where((t) => t.status.equals('rejected'))
          ..orderBy([
            (t) => drift.OrderingTerm(
              expression: t.id,
              mode: drift.OrderingMode.desc,
            ),
          ]))
        .watch()
        .map((rows) => rows.map(RejectedOperation.fromQueue).toList());
  }

  /// Ajoute une vente à la file de synchro.
  /// Retourne l'ID de l'entrée dans la file.
  Future<int> enqueueSale({
    required String saleId,
    required Map<String, dynamic> salePayload,
  }) => _enqueue('sale', saleId, salePayload);

  /// Ajoute un retour client à la file de synchro (ADR-0010).
  Future<int> enqueueReturn({
    required String returnId,
    required Map<String, dynamic> returnPayload,
  }) => _enqueue('sale_return', returnId, returnPayload);

  /// Ajoute l'ouverture d'une session de caisse à la file de synchro.
  Future<int> enqueueCashSessionOpen({
    required String sessionId,
    required Map<String, dynamic> payload,
  }) => _enqueue('cash_session_open', sessionId, payload);

  /// Ajoute un mouvement d'espèces à la file de synchro.
  Future<int> enqueueCashMovement({
    required String movementId,
    required Map<String, dynamic> payload,
  }) => _enqueue('cash_movement', movementId, payload);

  /// Ajoute la clôture d'une session de caisse à la file de synchro. Le
  /// payload est figé ici : chaque retry renvoie exactement le même
  /// `closed_at`.
  Future<int> enqueueCashSessionClose({
    required String sessionId,
    required Map<String, dynamic> payload,
  }) => _enqueue('cash_session_close', sessionId, payload);

  /// Met en file l'événement d'appareil [eventType] (`POST /sync/activity`,
  /// phase 9), avec sa séquence et son auteur, comme une opération.
  /// L'auteur est [authorMemberId] (niveau `device` s'il n'est pas
  /// l'opérateur courant), sinon l'opérateur courant. Sans auteur ni appareil
  /// enregistré, rien n'est mis en file (le serveur exige l'auteur) : null.
  Future<int?> enqueueActivityEvent({
    required String eventType,
    Map<String, Object?> details = const {},
    String? authorMemberId,
  }) async {
    final current = _currentOperator?.call();
    final Operator? author = authorMemberId == null
        ? current
        : (
            memberId: authorMemberId,
            level: current?.memberId == authorMemberId
                ? current!.level
                : AuthLevel.device,
          );
    if (author == null || await _deviceId?.call() == null) return null;
    final id = const Uuid().v4();
    return _enqueue(activityEventType, id, {
      'id': id,
      'event_type': eventType,
      'occurred_at': clock.now().toUtc().toIso8601String(),
      if (details.isNotEmpty) 'details': details,
    }, by: author);
  }

  /// Membre [memberId] qui prend la main : `operator_switched` mis en file
  /// s'il n'est pas le dernier opérateur de l'appareil (gardé dans
  /// [DeviceState], donc aussi après un redémarrage), avec
  /// `from_member_id` = ce dernier opérateur, absent au premier choix.
  /// Retourne true si l'événement est en file.
  Future<bool> enqueueOperatorSwitch(String memberId) async {
    final deviceId = await _deviceId?.call();
    if (deviceId == null) return false;
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.deviceState,
      )..where((d) => d.deviceId.equals(deviceId))).getSingleOrNull();
      final previous = row?.lastOperatorMemberId;
      if (previous == memberId) return false;
      final queued = await enqueueActivityEvent(
        eventType: 'operator_switched',
        details: {'from_member_id': ?previous},
        authorMemberId: memberId,
      );
      if (queued == null) return false;
      // La ligne existe : la séquence vient d'être allouée.
      await (_db.update(
        _db.deviceState,
      )..where((d) => d.deviceId.equals(deviceId))).write(
        DeviceStateCompanion(lastOperatorMemberId: drift.Value(memberId)),
      );
      return true;
    });
  }

  /// Met une opération attribuable en file. Dans la transaction de
  /// l'appelant : séquence allouée, enveloppe `author` figée dans la charge
  /// utile, auteur noté sur la ligne locale. L'auteur est [by], sinon
  /// l'opérateur courant. Sans opérateur ni appareil enregistré (ancien PIN
  /// sans profil), l'opération part sans enveloppe : le serveur l'accepte
  /// tant que la boutique n'a qu'un membre.
  Future<int> _enqueue(
    String entityType,
    String entityId,
    Map<String, dynamic> payload, {
    Operator? by,
  }) async {
    final operator = by ?? _currentOperator?.call();
    final deviceId = await _deviceId?.call();
    return _db.transaction(() async {
      OperationAuthor? author;
      final columns = _authorColumns[entityType];
      if (operator != null && deviceId != null) {
        author = OperationAuthor(
          memberId: operator.memberId,
          deviceId: deviceId,
          deviceSeq: await _sequence.allocate(deviceId),
          authLevel: operator.level,
        );
      }
      if (author != null && columns != null) {
        final (table, column) = columns;
        await _db.customUpdate(
          'UPDATE $table SET $column = ? WHERE id = ?',
          variables: [
            drift.Variable.withString(author.memberId),
            drift.Variable.withString(entityId),
          ],
          updates: {
            for (final t in _db.allTables)
              if (t.actualTableName == table) t,
          },
        );
      }
      return _db
          .into(_db.syncQueue)
          .insert(
            SyncQueueCompanion(
              entityType: drift.Value(entityType),
              entityId: drift.Value(entityId),
              payload: drift.Value(
                jsonEncode({...payload, 'author': ?author?.toJson()}),
              ),
              status: const drift.Value('pending'),
              createdAt: drift.Value(DateTime.now()),
              deviceSeq: drift.Value(author?.deviceSeq),
            ),
          );
    });
  }

  /// Ajoute un changement de produit à la file de synchro.
  /// Retourne l'ID de l'entrée dans la file.
  Future<int> enqueueProductChange({
    required String productId,
    required Map<String, dynamic> productPayload,
  }) async {
    final result = await _db
        .into(_db.syncQueue)
        .insert(
          SyncQueueCompanion(
            entityType: const drift.Value('product'),
            entityId: drift.Value(productId),
            payload: drift.Value(jsonEncode(productPayload)),
            status: const drift.Value('pending'),
            createdAt: drift.Value(DateTime.now()),
          ),
        );
    return result;
  }

  /// Ajoute un changement de catégorie à la file de synchro (ADR-0008).
  Future<int> enqueueCategoryChange({
    required String categoryId,
    required Map<String, dynamic> categoryPayload,
  }) {
    return _db
        .into(_db.syncQueue)
        .insert(
          SyncQueueCompanion(
            entityType: const drift.Value('category'),
            entityId: drift.Value(categoryId),
            payload: drift.Value(jsonEncode(categoryPayload)),
            status: const drift.Value('pending'),
            createdAt: drift.Value(DateTime.now()),
          ),
        );
  }

  /// Récupère les entrées en attente ou en échec, dans la limite indiquée.
  Future<List<SyncQueueData>> getPendingEntries({
    int limit = 50,
    List<String> entityTypes = const ['sale', 'product'],
  }) async {
    final entries =
        await (_db.select(_db.syncQueue)
              ..where((t) => t.status.isIn(['pending', 'failed']))
              ..where((t) => t.entityType.isIn(entityTypes))
              ..orderBy([(t) => drift.OrderingTerm(expression: t.createdAt)])
              ..limit(limit))
            .get();
    return entries;
  }

  /// Marque plusieurs entrées de la file comme en cours de synchro en une seule
  /// opération DB.
  Future<void> markSyncingBatch(List<int> ids) async {
    if (ids.isEmpty) return;
    final now = DateTime.now();
    await (_db.update(_db.syncQueue)..where((t) => t.id.isIn(ids))).write(
      SyncQueueCompanion(
        status: const drift.Value('syncing'),
        lastAttemptAt: drift.Value(now),
      ),
    );
  }

  /// Marque une entrée de la file comme en cours de synchro.
  Future<bool> markSyncing(int id) async {
    final rowsAffected =
        await (_db.update(_db.syncQueue)..where((t) => t.id.equals(id))).write(
          SyncQueueCompanion(
            status: const drift.Value('syncing'),
            lastAttemptAt: drift.Value(DateTime.now()),
          ),
        );
    return rowsAffected > 0;
  }

  /// Marque une entrée de la file comme synchronisée avec succès.
  Future<bool> markSynced(int id) async {
    final rowsAffected =
        await (_db.update(_db.syncQueue)..where((t) => t.id.equals(id))).write(
          SyncQueueCompanion(
            status: const drift.Value('synced'),
            lastAttemptAt: drift.Value(DateTime.now()),
          ),
        );
    return rowsAffected > 0;
  }

  /// Marque une entrée comme refusée définitivement (erreur 4xx du serveur,
  /// payload irrécupérable). Contrairement à « failed », elle n'est plus jamais
  /// renvoyée ni remise en attente au démarrage, et ne compte plus comme en
  /// attente.
  Future<bool> markRejected(int id, String error) async {
    final rowsAffected =
        await (_db.update(_db.syncQueue)..where((t) => t.id.equals(id))).write(
          SyncQueueCompanion(
            status: const drift.Value('rejected'),
            lastError: drift.Value(error),
            lastAttemptAt: drift.Value(DateTime.now()),
          ),
        );
    return rowsAffected > 0;
  }

  /// Remet des entrées en attente sans compter d'essai (boutique suspendue :
  /// le refus est temporaire, elles repartiront à la réactivation).
  Future<void> releaseToPending(List<int> ids) async {
    if (ids.isEmpty) return;
    await (_db.update(_db.syncQueue)..where((t) => t.id.isIn(ids))).write(
      const SyncQueueCompanion(
        status: drift.Value('pending'),
        lastError: drift.Value('STORE_SUSPENDED'),
      ),
    );
  }

  /// Enregistre un essai raté passager (réseau, 5xx) : incrémente le compteur
  /// et garde [error]. À partir de [_maxRetries] essais, l'entrée passe en
  /// « failed » (toujours réessayée, mais signalée comme en échec).
  ///
  /// Retourne true si le seuil est atteint.
  Future<bool> incrementRetry(int id, String error) async {
    final entry = await (_db.select(
      _db.syncQueue,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (entry == null) return false;

    final newRetryCount = entry.retryCount + 1;
    final reachedMax = newRetryCount >= _maxRetries;

    await (_db.update(_db.syncQueue)..where((t) => t.id.equals(id))).write(
      SyncQueueCompanion(
        retryCount: drift.Value(newRetryCount),
        status: drift.Value(reachedMax ? 'failed' : 'pending'),
        lastError: drift.Value(error),
        lastAttemptAt: drift.Value(DateTime.now()),
      ),
    );
    return reachedMax;
  }

  /// Purge les entrées synchronisées depuis plus de 7 jours.
  Future<int> purgeSynced() async {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return (_db.delete(_db.syncQueue)..where(
          (t) =>
              t.status.equals('synced') &
              t.createdAt.isSmallerThanValue(sevenDaysAgo),
        ))
        .go();
  }

  /// Efface toutes les entrées (pour les tests).
  Future<int> clear() async {
    return (_db.delete(_db.syncQueue)).go();
  }

  /// Remet en attente les entrées en échec et celles bloquées en cours de
  /// synchro.
  /// Une entrée reste bloquée en cours de synchro quand l'app plante entre
  /// markSyncing et markSynced/incrementRetry. Les entrées refusées (« rejected »)
  /// ne sont pas concernées : le serveur les refuserait de nouveau.
  Future<int> resetFailedEntries() async {
    return (_db.update(
      _db.syncQueue,
    )..where((t) => t.status.isIn(['failed', 'syncing']))).write(
      const SyncQueueCompanion(
        status: drift.Value('pending'),
        retryCount: drift.Value(0),
      ),
    );
  }

  /// Remet une entrée de la file en attente avec un payload mis à jour.
  Future<bool> resetWithPayload(int id, String newPayload) async {
    final rowsAffected =
        await (_db.update(_db.syncQueue)..where((t) => t.id.equals(id))).write(
          SyncQueueCompanion(
            status: const drift.Value('pending'),
            payload: drift.Value(newPayload),
            retryCount: const drift.Value(0),
            lastError: const drift.Value(null),
          ),
        );
    return rowsAffected > 0;
  }

  /// Retire de l'envoi les entrées en attente/en échec d'une entité, rendues
  /// obsolètes par un état plus récent (ex. fusion de catégories au pull).
  Future<int> supersedePendingEntries(String entityType, String entityId) {
    return (_db.update(_db.syncQueue)
          ..where((t) => t.entityType.equals(entityType))
          ..where((t) => t.entityId.equals(entityId))
          ..where((t) => t.status.isIn(['pending', 'failed'])))
        .write(const SyncQueueCompanion(status: drift.Value('synced')));
  }

  /// Récupère toutes les entrées en attente/en échec d'un type d'entité.
  /// Type d'entrée d'un événement d'appareil (phase 9).
  static const activityEventType = 'activity_event';

  /// Types d'opérations attribuables, envoyés dans l'ordre de création
  /// (les événements d'appareil après les autres, dans `PushService`).
  static const operationTypes = [
    'sale',
    'sale_return',
    'cash_session_open',
    'cash_movement',
    'cash_session_close',
    activityEventType,
  ];

  /// Opérations (ventes, retours, caisse) à envoyer, dans l'ordre de leur
  /// création : celui de `device_seq`, allouée dans la même transaction que
  /// l'entrée de file (les entrées antérieures, sans séquence, sont plus
  /// anciennes).
  Future<List<SyncQueueData>> getPendingOperations() {
    return (_db.select(_db.syncQueue)
          ..where((t) => t.entityType.isIn(operationTypes))
          ..where((t) => t.status.isIn(['pending', 'failed']))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.id)]))
        .get();
  }

  /// Statut actuel de l'entrée [id], ou null si elle n'existe plus.
  Future<String?> statusOf(int id) async => (await (_db.select(
    _db.syncQueue,
  )..where((t) => t.id.equals(id))).getSingleOrNull())?.status;

  /// Entrées en attente ou en échec du type [entityType], de la plus
  /// ancienne à la plus récente.
  Future<List<SyncQueueData>> getEntriesByType(String entityType) async {
    return (_db.select(_db.syncQueue)
          ..where((t) => t.entityType.equals(entityType))
          ..where((t) => t.status.isIn(['pending', 'failed']))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.createdAt)]))
        .get();
  }
}
