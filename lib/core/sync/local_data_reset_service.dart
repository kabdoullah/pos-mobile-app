import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../database/app_database.dart';
import '../storage/image_file_cache.dart';

/// Efface toutes les données métier locales (drift).
/// Appelé au changement de commerçant pour éviter la fuite cross-tenant.
class LocalDataResetService {
  /// Crée le service avec l'instance drift.
  const LocalDataResetService(
    this._db, {
    ImageFileCache? imageCache,
    BaseCacheManager? imageCacheManager,
  }) : _imageCache = imageCache,
       _imageCacheManager = imageCacheManager;

  final AppDatabase _db;
  final ImageFileCache? _imageCache;
  final BaseCacheManager? _imageCacheManager;

  /// Supprime produits, catégories, ventes et leurs lignes, retours et leurs
  /// lignes, mouvements, comptages et sessions de caisse, file de sync et metadata.
  /// Transaction unique : tout ou rien.
  Future<void> wipeBusinessData() async {
    await _db.transaction(() async {
      await _db.delete(_db.saleReturnItems).go();
      await _db.delete(_db.saleReturns).go();
      await _db.delete(_db.saleItems).go();
      await _db.delete(_db.sales).go();
      await _db.delete(_db.cashMovements).go();
      await _db.delete(_db.cashCountLines).go();
      await _db.delete(_db.cashSessions).go();
      await _db.delete(_db.products).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.syncQueue).go();
      await _db.delete(_db.syncMetadata).go();
      await _db.delete(_db.members).go();
      await _db.delete(_db.activityEvents).go();
      // DeviceState est gardée : la séquence d'un enregistrement d'appareil
      // ne revient jamais en arrière (phase 6a du backend).
    });
    // Photos et logo du compte précédent.
    await _imageCache?.clear();
    await _imageCacheManager?.emptyCache();
  }
}
