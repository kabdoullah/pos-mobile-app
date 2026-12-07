import 'package:drift/drift.dart' as drift;
import 'package:logger/logger.dart';

import '../../core/network/api_models/sync_changes_dto.dart';
import '../../database/app_database.dart';
import '../utils/barcode_utils.dart';
import 'sync_queue_repository.dart';
import 'sync_remote_datasource.dart';
import '../session/roster.dart';

/// Service qui récupère les changements du serveur et les écrit dans la base
/// drift locale.
class PullService {
  /// Constructeur.
  const PullService({
    required SyncRemoteDataSource remoteDataSource,
    required AppDatabase db,
    required SyncQueueRepository queueRepository,
    Logger? logger,
    RosterStore? rosterStore,
  }) : _remoteDataSource = remoteDataSource,
       _db = db,
       _queueRepository = queueRepository,
       _logger = logger,
       _rosterStore = rosterStore;

  final SyncRemoteDataSource _remoteDataSource;
  final AppDatabase _db;
  final SyncQueueRepository _queueRepository;
  final Logger? _logger;
  final RosterStore? _rosterStore;

  static const int _defaultLimit = 100;

  /// Récupère tous les changements du serveur et les écrit dans drift
  /// (idempotent).
  ///
  /// Retourne true si la récupération a réussi, false sinon. En cas de succès,
  /// met à jour la métadonnée last_pull_at.
  ///
  /// Quand [forceFullPull] vaut true, ignore [last_pull_at] et récupère tout le
  /// catalogue (since=null). À utiliser pour un rafraîchissement manuel, afin
  /// de récupérer les produits insérés côté serveur avec un horodatage
  /// antérieur à last_pull_at.
  Future<bool> pullChanges({bool forceFullPull = false}) async {
    try {
      final storage = SyncMetadataStorage(_db);
      final lastPullAt = forceFullPull ? null : await storage.getLastPullAt();
      final since = lastPullAt?.toIso8601String();

      _logger?.d('Starting pull. Full: $forceFullPull. Last pull: $lastPullAt');

      String? cursor;
      bool hasMore = true;
      String? serverTime;

      // Parcourt toutes les pages de résultats.
      while (hasMore) {
        _logger?.d('Fetching page. Cursor: $cursor');

        final response = await _remoteDataSource.getChanges(
          since: since,
          limit: _defaultLimit,
          cursor: cursor,
        );

        serverTime = response.serverTime;

        // Membres changés : appliqués avant tout le reste (phase 7a).
        if (cursor == null) {
          if (RosterDelta.fromJson(response.roster) case final delta?) {
            await _rosterStore?.apply(delta);
          }
        }

        // Catégories d'abord : un produit n'arrive jamais avant sa catégorie.
        if (response.categories.isNotEmpty) {
          await _db.batch((batch) {
            for (final dto in response.categories) {
              batch.insert(
                _db.categories,
                CategoriesCompanion(
                  id: drift.Value(dto.id),
                  name: drift.Value(dto.name),
                  dirty: const drift.Value(false),
                  updatedAt: drift.Value(DateTime.parse(dto.updatedAt)),
                  deletedAt: drift.Value(
                    dto.deletedAt != null
                        ? DateTime.parse(dto.deletedAt!)
                        : null,
                  ),
                ),
                mode: drift.InsertMode.insertOrReplace,
              );
            }
          });
        }

        // Upsert des produits (idempotent) — une seule transaction par lot.
        if (response.products.isNotEmpty) {
          // min_stock n'est pas encore connu du backend : il ne revient jamais
          // dans productDto.minStock, donc remplacer aveuglément la ligne à
          // chaque récupération effacerait silencieusement le seuil défini
          // localement. On conserve la valeur locale existante quand le serveur
          // n'en envoie pas.
          final existingMinStocks = <String, int?>{
            for (final row
                in await (_db.select(_db.products)..where(
                      (p) => p.id.isIn(response.products.map((p) => p.id)),
                    ))
                    .get())
              row.id: row.minStock,
          };

          await _db.batch((batch) {
            for (final productDto in response.products) {
              final deletedAt = productDto.deletedAt != null
                  ? DateTime.parse(productDto.deletedAt!)
                  : null;
              batch.insert(
                _db.products,
                ProductsCompanion(
                  id: drift.Value(productDto.id),
                  name: drift.Value(productDto.name),
                  barcode: drift.Value(normalizeBarcode(productDto.barcode)),
                  sellingPrice: drift.Value(productDto.sellingPrice),
                  purchasePrice: drift.Value(productDto.purchasePrice),
                  currentStock: drift.Value(productDto.currentStock),
                  minStock: drift.Value(
                    productDto.minStock ?? existingMinStocks[productDto.id],
                  ),
                  categoryId: drift.Value(productDto.categoryId),
                  imageVersion: drift.Value(productDto.imageVersion),
                  dirty: const drift.Value(false),
                  updatedAt: drift.Value(DateTime.parse(productDto.updatedAt)),
                  deletedAt: drift.Value(deletedAt),
                ),
                mode: drift.InsertMode.insertOrReplace,
              );
            }
          });
        }

        // Upsert des ventes (idempotent, append-only) — une seule transaction
        // par lot.
        if (response.sales.isNotEmpty) {
          final saleOrigins = await _localSaleSessionIds([
            for (final s in response.sales)
              if (s.cashSessionId == null) s.id,
          ]);
          await _db.batch((batch) {
            for (final saleDto in response.sales) {
              batch.insert(
                _db.sales,
                SalesCompanion(
                  id: drift.Value(saleDto.id),
                  receiptNumber: drift.Value(saleDto.receiptNumber ?? 0),
                  totalAmount: drift.Value(saleDto.totalAmount),
                  vatAmount: drift.Value(saleDto.vatAmount),
                  paymentMethod: drift.Value(saleDto.paymentMethod),
                  createdAt: drift.Value(DateTime.parse(saleDto.createdAt)),
                  discountType: drift.Value(saleDto.discountType),
                  discountValue: drift.Value(saleDto.discountValue),
                  discountAmount: drift.Value(saleDto.discountAmount),
                  cashAmount: drift.Value(saleDto.cashAmount),
                  mobileMoneyAmount: drift.Value(saleDto.mobileMoneyAmount),
                  cashSessionId: drift.Value(
                    saleDto.cashSessionId ?? saleOrigins[saleDto.id],
                  ),
                  performedByMemberId: drift.Value(saleDto.performedByMemberId),
                ),
                mode: drift.InsertMode.insertOrReplace,
              );
              // Lignes de la vente : le détail et la réimpression fonctionnent
              // aussi pour une vente faite sur un autre appareil. La version
              // serveur remplace les lignes locales (vente immuable) : une
              // vente mise en file par une ancienne version de l'app avait des
              // ids de ligne locaux que le serveur n'a pas repris.
              batch.deleteWhere(
                _db.saleItems,
                (t) => t.saleId.equals(saleDto.id),
              );
              for (final item in saleDto.items) {
                batch.insert(
                  _db.saleItems,
                  SaleItemsCompanion(
                    id: drift.Value(item.id),
                    saleId: drift.Value(saleDto.id),
                    // Produit supprimé côté serveur : pas d'id, le nom suffit.
                    productId: drift.Value(item.productId ?? ''),
                    productName: drift.Value(item.productNameAtSale),
                    unitPrice: drift.Value(item.unitPriceAtSale),
                    quantity: drift.Value(item.quantity),
                    lineTotal: drift.Value(item.lineTotal),
                    purchaseUnitPrice: drift.Value(item.purchasePriceAtSale),
                    discountType: drift.Value(item.discountType),
                    discountValue: drift.Value(item.discountValue),
                    discountAmount: drift.Value(item.discountAmount),
                  ),
                );
              }
            }
          });
        }

        // Retours (ADR-0010) : la version serveur fait foi, un retour local
        // accepté par le serveur passe en « synced » avec son numéro.
        if (response.returns.isNotEmpty) {
          final returnOrigins = await _localReturnSessionIds([
            for (final r in response.returns)
              if (r.cashSessionId == null) r.id,
          ]);
          await _db.batch((batch) {
            for (final dto in response.returns) {
              batch.insert(
                _db.saleReturns,
                SaleReturnsCompanion.insert(
                  id: dto.id,
                  saleId: dto.saleId,
                  returnNumber: drift.Value(dto.returnNumber ?? 0),
                  reason: dto.reason,
                  note: drift.Value(dto.note),
                  refundMethod: dto.refundMethod,
                  refundAmount: dto.refundAmount,
                  createdAt: DateTime.parse(dto.createdAt),
                  syncStatus: const drift.Value('synced'),
                  rejectionCode: const drift.Value(null),
                  cashSessionId: drift.Value(
                    dto.cashSessionId ?? returnOrigins[dto.id],
                  ),
                  // La ligne est remplacée : l'auteur doit être réécrit.
                  performedByMemberId: drift.Value(dto.performedByMemberId),
                ),
                mode: drift.InsertMode.insertOrReplace,
              );
              batch.deleteWhere(
                _db.saleReturnItems,
                (t) => t.returnId.equals(dto.id),
              );
              for (final item in dto.items) {
                batch.insert(
                  _db.saleReturnItems,
                  SaleReturnItemsCompanion.insert(
                    id: item.id,
                    returnId: dto.id,
                    saleItemId: item.saleItemId,
                    productId: drift.Value(item.productId),
                    quantity: item.quantity,
                    condition: item.condition,
                    restocked: item.restocked,
                    refundAmount: item.refundAmount,
                  ),
                );
              }
            }
          });
        }

        // Vérification de la pagination.
        hasMore = response.hasMore;
        cursor = response.nextCursor;
      }

      await _mergeDuplicateCategories();

      // Met à jour les métadonnées seulement si la récupération s'est terminée
      // avec succès.
      if (serverTime != null) {
        final timestamp = DateTime.parse(serverTime);
        await storage.setLastPullAt(timestamp);
        _logger?.d('Pull completed. Server time: $serverTime');
      }

      return true;
    } catch (e, st) {
      _logger?.e('Pull failed', error: e, stackTrace: st);
      return false;
    }
  }

  /// Fusionne une catégorie créée localement (encore « dirty ») avec une
  /// catégorie serveur de même nom, casse ignorée — cas de deux téléphones
  /// hors ligne qui créent chacun « Boissons ». Le serveur a refusé la copie
  /// locale (nom déjà pris) : ses produits passent sur la catégorie serveur et
  /// sont renvoyés, puis la copie locale est supprimée.
  Future<void> _mergeDuplicateCategories() async {
    final active = await (_db.select(
      _db.categories,
    )..where((c) => c.deletedAt.isNull())).get();
    final byName = <String, List<Category>>{};
    for (final category in active) {
      byName.putIfAbsent(category.name.toLowerCase(), () => []).add(category);
    }

    for (final group in byName.values) {
      final server = group.where((c) => !c.dirty).toList();
      final locals = group.where((c) => c.dirty).toList();
      if (server.isEmpty || locals.isEmpty) continue;
      final target = server.first;

      for (final local in locals) {
        final products = await (_db.select(
          _db.products,
        )..where((p) => p.categoryId.equals(local.id))).get();
        final now = DateTime.now();
        for (final product in products) {
          await (_db.update(
            _db.products,
          )..where((p) => p.id.equals(product.id))).write(
            ProductsCompanion(
              categoryId: drift.Value(target.id),
              dirty: const drift.Value(true),
              updatedAt: drift.Value(now),
            ),
          );
          // Les envois en attente de ce produit portent l'ancienne catégorie.
          await _queueRepository.supersedePendingEntries('product', product.id);
          await _queueRepository.enqueueProductChange(
            productId: product.id,
            productPayload: ProductSyncItemDto(
              id: product.id,
              name: product.name,
              barcode: product.barcode,
              sellingPrice: product.sellingPrice,
              purchasePrice: product.purchasePrice,
              currentStock: product.currentStock,
              minStock: product.minStock,
              categoryId: target.id,
              clientUpdatedAt: now.toUtc().toIso8601String(),
              deleted: product.deletedAt != null,
            ).toJson(),
          );
        }
        await _queueRepository.supersedePendingEntries('category', local.id);
        await (_db.delete(
          _db.categories,
        )..where((c) => c.id.equals(local.id))).go();
        _logger?.i('Category ${local.id} merged into ${target.id}');
      }
    }
  }

  /// Caisse d'origine locale des ventes [ids] que le serveur renvoie sans
  /// session. Le serveur ne réattribue jamais une opération : c'est une vente
  /// envoyée sans `cash_session_id` parce que l'ouverture de sa caisse a été
  /// refusée. Le rattachement d'origine reste visible localement (audit).
  Future<Map<String, String>> _localSaleSessionIds(List<String> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await (_db.select(
      _db.sales,
    )..where((t) => t.id.isIn(ids) & t.cashSessionId.isNotNull())).get();
    return {for (final r in rows) r.id: r.cashSessionId!};
  }

  /// Comme [_localSaleSessionIds], pour les retours.
  Future<Map<String, String>> _localReturnSessionIds(List<String> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await (_db.select(
      _db.saleReturns,
    )..where((t) => t.id.isIn(ids) & t.cashSessionId.isNotNull())).get();
    return {for (final r in rows) r.id: r.cashSessionId!};
  }
}

/// Gère les métadonnées de synchro (horodatage du dernier pull) stockées dans
/// drift.
class SyncMetadataStorage {
  /// Constructeur.
  const SyncMetadataStorage(this._db);

  final AppDatabase _db;

  /// Clé de stockage de l'horodatage du dernier pull.
  static const String _lastPullKey = 'last_pull_at';

  /// Clé du store actuellement actif dans la DB locale.
  static const String _activeStoreKey = 'active_store_id';

  /// Lit l'id du store actif. Null si jamais défini (DB fraîche/wipée).
  Future<String?> getActiveStoreId() async {
    final record = await (_db.select(
      _db.syncMetadata,
    )..where((t) => t.key.equals(_activeStoreKey))).getSingleOrNull();
    return record?.value;
  }

  /// Persiste l'id du store actif (après un wipe, pour le nouveau store).
  Future<void> setActiveStoreId(String storeId) async {
    await _db
        .into(_db.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion(
            key: const drift.Value(_activeStoreKey),
            value: drift.Value(storeId),
            updatedAt: drift.Value(DateTime.now()),
          ),
        );
  }

  /// Lit l'horodatage du dernier pull. Retourne null si aucun pull n'a eu lieu.
  Future<DateTime?> getLastPullAt() async {
    final record = await (_db.select(
      _db.syncMetadata,
    )..where((t) => t.key.equals(_lastPullKey))).getSingleOrNull();

    if (record == null) return null;
    return DateTime.parse(record.value);
  }

  /// Enregistre l'horodatage du dernier pull (server_time de la réponse de
  /// synchro).
  Future<void> setLastPullAt(DateTime timestamp) async {
    await _db
        .into(_db.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion(
            key: const drift.Value(_lastPullKey),
            value: drift.Value(timestamp.toIso8601String()),
            updatedAt: drift.Value(DateTime.now()),
          ),
        );
  }

  /// Efface toutes les métadonnées de synchro (utilisé en test ou pour une
  /// remise à zéro).
  Future<void> clear() async {
    await (_db.delete(_db.syncMetadata)).go();
  }
}
