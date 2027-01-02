import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/device/device_descriptor.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/session/roster.dart';
import '../../../database/database_provider.dart';
import '../../../core/time/monotonic_clock.dart';
import '../data/datasources/member_pin_verifier_storage.dart';
import '../data/datasources/auth_remote_datasource.dart';
import '../data/datasources/stores_remote_datasource.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../data/repositories/roster_store_impl.dart';
import '../data/repositories/store_repository_impl.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/store_repository.dart';
import '../data/repositories/profile_repository_impl.dart';
import '../domain/repositories/profile_repository.dart';
import '../../../core/session/activity_log.dart';
import '../../../core/sync/offline_duration_guard.dart';
import '../../../core/sync/sync_providers.dart';
import '../../members/providers/members_di_providers.dart';

part 'auth_di_providers.g.dart';

/// Fournit la data source distante pour les appels API d'auth.
@riverpod
AuthRemoteDataSource authRemoteDataSource(Ref ref) {
  return AuthRemoteDataSource(ref.read(dioProvider));
}

/// Fournit la data source distante pour les appels API boutique.
@riverpod
StoresRemoteDataSource storesRemoteDataSource(Ref ref) {
  return StoresRemoteDataSource(ref.read(dioProvider));
}

/// Fournit l'implémentation du repository d'auth.
@riverpod
AuthRepository authRepository(Ref ref) {
  // Lus ici, pas dans les closures : ce provider est libéré dès sa lecture
  // par `Auth` (ref.read), et un `ref` libéré lève UnmountedRefException.
  // Hors ligne, le déverrouillage d'un employé échouait ainsi à chaque PIN.
  final offlineGuard = ref.read(offlineDurationGuardProvider);
  final activityLog = ref.read(activityLogProvider);
  final members = ref.read(membersRepositoryProvider);
  return AuthRepositoryImpl(
    dataSource: ref.read(authRemoteDataSourceProvider),
    tokenStorage: ref.read(secureTokenStorageProvider),
    pinStorage: ref.read(pinStorageProvider),
    sessionRefresher: ref.read(sessionRefresherProvider),
    deviceDescriptor: loadDeviceDescriptor,
    verifiers: MemberPinVerifierStorage(),
    monotonicClock: ref.read(monotonicClockProvider),
    isOfflineTooLong: offlineGuard.isBeyondLimit,
    onPinLocked: activityLog.pinLocked,
    onPinAccepted: (member) => members.recordPinSet(
      member.id,
      credentialVersion: member.credentialVersion,
    ),
  );
}

/// `ApplyRosterDelta` : membres reçus au refresh et au pull (phase 7a).
/// Surcharge `rosterStoreProvider` (core) dans `main.dart`.
@Riverpod(keepAlive: true)
RosterStore rosterStoreImpl(Ref ref) {
  // ignore: close_sinks — cycle de vie géré par authExpiredControllerProvider
  final ended = ref.watch(authExpiredControllerProvider);
  return RosterStoreImpl(
    db: ref.watch(databaseProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    verifiers: MemberPinVerifierStorage(),
    onSessionEnded: ended.add,
  );
}

/// Fournit le repository boutique (cache secure storage + `/stores/me`).
@riverpod
StoreRepository storeRepository(Ref ref) {
  return StoreRepositoryImpl(
    remoteDataSource: ref.read(storesRemoteDataSourceProvider),
    imageCache: ref.read(imageFileCacheProvider),
  );
}

/// Fournit le repository du profil (nom du vendeur, cache + `/users/me`).
@riverpod
ProfileRepository profileRepository(Ref ref) {
  return ProfileRepositoryImpl(
    remoteDataSource: ref.read(authRemoteDataSourceProvider),
  );
}
