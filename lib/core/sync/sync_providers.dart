import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../database/database_provider.dart';
import '../network/network_providers.dart';
import '../storage/device_id_storage.dart';
import 'cash_session_restore.dart';
import 'cash_sync_remote_datasource.dart';
import 'local_data_reset_service.dart';
import 'pull_service.dart';
import 'push_service.dart';
import 'sync_queue_repository.dart';
import '../storage/image_file_cache.dart';
import '../session/current_operator.dart';
import '../session/roster.dart';
import 'rejected_operation.dart';

part 'sync_providers.g.dart';

/// Fournit le service de remise à zéro des données locales (wipe au changement
/// de store).
@riverpod
LocalDataResetService localDataResetService(Ref ref) {
  return LocalDataResetService(
    ref.read(databaseProvider),
    imageCache: ref.read(imageFileCacheProvider),
    imageCacheManager: ref.read(imageCacheManagerProvider),
  );
}

/// Fournit le service de récupération des changements.
@riverpod
PullService pullService(Ref ref) {
  return PullService(
    remoteDataSource: ref.read(syncRemoteDataSourceProvider),
    db: ref.read(databaseProvider),
    queueRepository: ref.read(syncQueueRepositoryProvider),
    logger: Logger(),
    rosterStore: ref.read(rosterStoreProvider),
  );
}

/// Fournit le repository de la file de synchro pour gérer les synchros en
/// attente.
@riverpod
SyncQueueRepository syncQueueRepository(Ref ref) {
  // Instances gardées en vie : lues plus tard, à chaque mise en file.
  final operator = ref.read(currentOperatorProvider.notifier);
  final tokens = ref.read(tokenStorageProvider);
  return SyncQueueRepository(
    db: ref.read(databaseProvider),
    currentOperator: () => operator.current,
    deviceId: tokens.getDeviceId,
  );
}

/// Fournit le service d'envoi des changements locaux au serveur.
@riverpod
PushService pushService(Ref ref) {
  return PushService(
    remoteDataSource: ref.read(syncRemoteDataSourceProvider),
    cashRemoteDataSource: ref.read(cashRegisterRemoteDataSourceProvider),
    queueRepository: ref.read(syncQueueRepositoryProvider),
    db: ref.read(databaseProvider),
    logger: Logger(),
  );
}

/// Nombre en direct des entrées de la file de synchro en attente ou en échec.
@riverpod
Stream<int> pendingSyncCount(Ref ref) {
  return ref.watch(syncQueueRepositoryProvider).watchPendingCount();
}

/// Entrées en attente ou en échec, par type, en direct.
@riverpod
Stream<Map<String, int>> pendingSyncByType(Ref ref) {
  return ref.watch(syncQueueRepositoryProvider).watchPendingByType();
}

/// Opérations refusées définitivement par le serveur, en direct.
@riverpod
Stream<List<RejectedOperation>> rejectedOperations(Ref ref) {
  return ref.watch(syncQueueRepositoryProvider).watchRejectedOperations();
}

/// Cache disque des images serveur (photos produit, logo).
@Riverpod(keepAlive: true)
ImageFileCache imageFileCache(Ref ref) => ImageFileCache();

/// Fournit la data source distante des sessions de caisse.
@Riverpod(keepAlive: true)
CashRegisterRemoteDataSource cashRegisterRemoteDataSource(Ref ref) {
  return CashRegisterRemoteDataSource(ref.watch(dioProvider));
}

/// Restaure les sessions de caisse de l'appareil après un pull complet.
@riverpod
CashSessionRestorer cashSessionRestorer(Ref ref) => CashSessionRestorer(
  db: ref.read(databaseProvider),
  remote: ref.read(cashRegisterRemoteDataSourceProvider),
  deviceIdStorage: DeviceIdStorage(),
);
