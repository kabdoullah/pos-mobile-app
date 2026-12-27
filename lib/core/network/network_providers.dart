import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../device/device_descriptor.dart';
import '../../database/database_provider.dart';
import '../providers/connectivity_provider.dart';
import '../session/roster.dart';
import '../storage/pin_storage.dart';
import '../sync/device_sequence.dart';
import '../sync/offline_duration_guard.dart';
import '../storage/secure_token_storage.dart';
import '../storage/store_suspension_storage.dart';
import 'api_exception.dart';
import 'device_contact_interceptor.dart';
import 'dio_client.dart';
import 'dio_file_service.dart';
import 'refresh_interceptor.dart';
import 'session_refresher.dart';
import 'token_storage.dart';
import '../sync/sync_remote_datasource.dart';

part 'network_providers.g.dart';

/// Fournit l'implémentation de TokenStorage.
/// Doit être surchargé dans ProviderScope avant utilisation.
@Riverpod(keepAlive: true)
TokenStorage tokenStorage(Ref ref) {
  throw UnimplementedError(
    'Override tokenStorageProvider with SecureTokenStorage implementation',
  );
}

/// Diffuse la raison de la fin de session (session refusée, appareil
/// révoqué). La couche auth écoute ce flux et redirige vers l'écran de
/// connexion.
@Riverpod(keepAlive: true)
Raw<StreamController<SessionEndReason>> authExpiredController(Ref ref) {
  final controller = StreamController<SessionEndReason>.broadcast();
  ref.onDispose(controller.close);
  return controller;
}

/// Diffuse la suspension (contacts du support compris) quand le serveur
/// répond que la boutique est suspendue. La couche auth écoute ce flux et
/// bascule sur l'écran de suspension.
@Riverpod(keepAlive: true)
Raw<StreamController<StoreSuspendedException>> storeSuspendedController(
  Ref ref,
) {
  final controller = StreamController<StoreSuspendedException>.broadcast();
  ref.onDispose(controller.close);
  return controller;
}

/// Mémorise la suspension de la boutique entre deux lancements de l'app.
@Riverpod(keepAlive: true)
StoreSuspensionStorage storeSuspensionStorage(Ref ref) {
  return StoreSuspensionStorage();
}

/// En-têtes de contact de l'appareil (séquence, version des membres) et
/// `X-Min-Next-Seq` (phases 6a et 6b du backend).
@Riverpod(keepAlive: true)
DeviceContactInterceptor deviceContactInterceptor(Ref ref) {
  final tokens = ref.watch(tokenStorageProvider);
  final sequence = DeviceSequence(ref.watch(databaseProvider));
  return DeviceContactInterceptor(
    contact: () async {
      final deviceId = await tokens.getDeviceId();
      if (deviceId == null) return null;
      return (
        seqHead: await sequence.head(deviceId),
        rosterVersion: await sequence.rosterVersion(deviceId),
      );
    },
    onMinNextSeq: (min) async {
      final deviceId = await tokens.getDeviceId();
      if (deviceId != null) await sequence.raiseTo(deviceId, min);
    },
    onContact: () => ref.read(offlineDurationGuardProvider).recordContact(),
  );
}

/// Seul point de renouvellement de la session (secret d'appareil, ancien
/// refresh token, transition vers l'enregistrement de l'appareil).
@Riverpod(keepAlive: true)
SessionRefresher sessionRefresher(Ref ref) {
  // ignore: close_sinks
  final controller = ref.watch(authExpiredControllerProvider);
  return buildSessionRefresher(
    tokenStorage: ref.watch(tokenStorageProvider),
    deviceDescriptor: loadDeviceDescriptor,
    onOperatorSessionEnded: () =>
        controller.add(SessionEndReason.operatorEnded),
    deviceContact: ref.watch(deviceContactInterceptorProvider),
    onRoster: (json) async {
      final delta = RosterDelta.fromJson(json);
      if (delta != null) await ref.read(rosterStoreProvider).apply(delta);
    },
  );
}

/// Fournit une instance Dio configurée avec auth JWT, rafraîchissement et
/// gestion des erreurs.
@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final storage = ref.watch(tokenStorageProvider);
  // ignore: close_sinks
  final controller = ref.watch(authExpiredControllerProvider);
  // ignore: close_sinks
  final suspended = ref.watch(storeSuspendedControllerProvider);

  return buildDio(
    tokenStorage: storage,
    refresher: ref.watch(sessionRefresherProvider),
    onSessionEnded: controller.add,
    onStoreSuspended: suspended.add,
    // État encore inconnu (démarrage) : supposé en ligne.
    isOnline: () => ref.read(isOnlineProvider).value ?? true,
    deviceContact: ref.watch(deviceContactInterceptorProvider),
  );
}

/// Cache disque et mémoire des photos produit (`cached_network_image`),
/// téléchargées via le [Dio] authentifié. Clé = `product_<id>_<version>`.
@Riverpod(keepAlive: true)
BaseCacheManager imageCacheManager(Ref ref) {
  return CacheManager(
    Config(
      'productImages',
      stalePeriod: const Duration(days: 365),
      maxNrOfCacheObjects: 1000,
      fileService: DioFileService(ref.watch(dioProvider)),
    ),
  );
}

/// Fournit l'implémentation concrète SecureTokenStorage.
@Riverpod(keepAlive: true)
SecureTokenStorage secureTokenStorage(Ref ref) {
  return SecureTokenStorage();
}

/// Fournit le stockage du PIN pour sa gestion locale.
@Riverpod(keepAlive: true)
PinStorage pinStorage(Ref ref) {
  return PinStorage();
}

/// Fournit la data source distante de synchronisation.
@Riverpod(keepAlive: true)
SyncRemoteDataSource syncRemoteDataSource(Ref ref) {
  final dio = ref.watch(dioProvider);
  return SyncRemoteDataSource(dio);
}
