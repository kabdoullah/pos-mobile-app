// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fournit le service de remise à zéro des données locales (wipe au changement
/// de store).

@ProviderFor(localDataResetService)
final localDataResetServiceProvider = LocalDataResetServiceProvider._();

/// Fournit le service de remise à zéro des données locales (wipe au changement
/// de store).

final class LocalDataResetServiceProvider
    extends
        $FunctionalProvider<
          LocalDataResetService,
          LocalDataResetService,
          LocalDataResetService
        >
    with $Provider<LocalDataResetService> {
  /// Fournit le service de remise à zéro des données locales (wipe au changement
  /// de store).
  LocalDataResetServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localDataResetServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localDataResetServiceHash();

  @$internal
  @override
  $ProviderElement<LocalDataResetService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalDataResetService create(Ref ref) {
    return localDataResetService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalDataResetService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalDataResetService>(value),
    );
  }
}

String _$localDataResetServiceHash() =>
    r'514fa9a361ea1d3571b25772fc8789f7467dcbbf';

/// Fournit le service de récupération des changements.

@ProviderFor(pullService)
final pullServiceProvider = PullServiceProvider._();

/// Fournit le service de récupération des changements.

final class PullServiceProvider
    extends $FunctionalProvider<PullService, PullService, PullService>
    with $Provider<PullService> {
  /// Fournit le service de récupération des changements.
  PullServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pullServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pullServiceHash();

  @$internal
  @override
  $ProviderElement<PullService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PullService create(Ref ref) {
    return pullService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PullService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PullService>(value),
    );
  }
}

String _$pullServiceHash() => r'3948c12e683483388a70a934ed5c1d4716cbb247';

/// Fournit le repository de la file de synchro pour gérer les synchros en
/// attente.

@ProviderFor(syncQueueRepository)
final syncQueueRepositoryProvider = SyncQueueRepositoryProvider._();

/// Fournit le repository de la file de synchro pour gérer les synchros en
/// attente.

final class SyncQueueRepositoryProvider
    extends
        $FunctionalProvider<
          SyncQueueRepository,
          SyncQueueRepository,
          SyncQueueRepository
        >
    with $Provider<SyncQueueRepository> {
  /// Fournit le repository de la file de synchro pour gérer les synchros en
  /// attente.
  SyncQueueRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncQueueRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncQueueRepositoryHash();

  @$internal
  @override
  $ProviderElement<SyncQueueRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SyncQueueRepository create(Ref ref) {
    return syncQueueRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncQueueRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncQueueRepository>(value),
    );
  }
}

String _$syncQueueRepositoryHash() =>
    r'6b1ec8309b0be54b5ebec3236901e024b58713fe';

/// Fournit le service d'envoi des changements locaux au serveur.

@ProviderFor(pushService)
final pushServiceProvider = PushServiceProvider._();

/// Fournit le service d'envoi des changements locaux au serveur.

final class PushServiceProvider
    extends $FunctionalProvider<PushService, PushService, PushService>
    with $Provider<PushService> {
  /// Fournit le service d'envoi des changements locaux au serveur.
  PushServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushServiceHash();

  @$internal
  @override
  $ProviderElement<PushService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushService create(Ref ref) {
    return pushService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushService>(value),
    );
  }
}

String _$pushServiceHash() => r'f72de0c6fc4bad9044006975edac815218b24029';

/// Nombre en direct des entrées de la file de synchro en attente ou en échec.

@ProviderFor(pendingSyncCount)
final pendingSyncCountProvider = PendingSyncCountProvider._();

/// Nombre en direct des entrées de la file de synchro en attente ou en échec.

final class PendingSyncCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Nombre en direct des entrées de la file de synchro en attente ou en échec.
  PendingSyncCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingSyncCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingSyncCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return pendingSyncCount(ref);
  }
}

String _$pendingSyncCountHash() => r'a6617ec5e24f5f95dc116e73f4ab768576e2c0f8';

/// Entrées en attente ou en échec, par type, en direct.

@ProviderFor(pendingSyncByType)
final pendingSyncByTypeProvider = PendingSyncByTypeProvider._();

/// Entrées en attente ou en échec, par type, en direct.

final class PendingSyncByTypeProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          Stream<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $StreamProvider<Map<String, int>> {
  /// Entrées en attente ou en échec, par type, en direct.
  PendingSyncByTypeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingSyncByTypeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingSyncByTypeHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, int>> create(Ref ref) {
    return pendingSyncByType(ref);
  }
}

String _$pendingSyncByTypeHash() => r'aaa2ed03edbc722bda221a5f7870434d4ee480f5';

/// Opérations refusées définitivement par le serveur, en direct.

@ProviderFor(rejectedOperations)
final rejectedOperationsProvider = RejectedOperationsProvider._();

/// Opérations refusées définitivement par le serveur, en direct.

final class RejectedOperationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RejectedOperation>>,
          List<RejectedOperation>,
          Stream<List<RejectedOperation>>
        >
    with
        $FutureModifier<List<RejectedOperation>>,
        $StreamProvider<List<RejectedOperation>> {
  /// Opérations refusées définitivement par le serveur, en direct.
  RejectedOperationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rejectedOperationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rejectedOperationsHash();

  @$internal
  @override
  $StreamProviderElement<List<RejectedOperation>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<RejectedOperation>> create(Ref ref) {
    return rejectedOperations(ref);
  }
}

String _$rejectedOperationsHash() =>
    r'9070822c265bef8bb97f9d140d2f0959731b9010';

/// Cache disque des images serveur (photos produit, logo).

@ProviderFor(imageFileCache)
final imageFileCacheProvider = ImageFileCacheProvider._();

/// Cache disque des images serveur (photos produit, logo).

final class ImageFileCacheProvider
    extends $FunctionalProvider<ImageFileCache, ImageFileCache, ImageFileCache>
    with $Provider<ImageFileCache> {
  /// Cache disque des images serveur (photos produit, logo).
  ImageFileCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'imageFileCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$imageFileCacheHash();

  @$internal
  @override
  $ProviderElement<ImageFileCache> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ImageFileCache create(Ref ref) {
    return imageFileCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ImageFileCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ImageFileCache>(value),
    );
  }
}

String _$imageFileCacheHash() => r'd9c0a6ae678a0275ab4ab4fcabf671b348646cb5';

/// Fournit la data source distante des sessions de caisse.

@ProviderFor(cashRegisterRemoteDataSource)
final cashRegisterRemoteDataSourceProvider =
    CashRegisterRemoteDataSourceProvider._();

/// Fournit la data source distante des sessions de caisse.

final class CashRegisterRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          CashRegisterRemoteDataSource,
          CashRegisterRemoteDataSource,
          CashRegisterRemoteDataSource
        >
    with $Provider<CashRegisterRemoteDataSource> {
  /// Fournit la data source distante des sessions de caisse.
  CashRegisterRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cashRegisterRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cashRegisterRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<CashRegisterRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CashRegisterRemoteDataSource create(Ref ref) {
    return cashRegisterRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CashRegisterRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CashRegisterRemoteDataSource>(value),
    );
  }
}

String _$cashRegisterRemoteDataSourceHash() =>
    r'5e046c76e42eb417ee7a05e0c13ebbbd4b3d7ab3';

/// Restaure les sessions de caisse de l'appareil après un pull complet.

@ProviderFor(cashSessionRestorer)
final cashSessionRestorerProvider = CashSessionRestorerProvider._();

/// Restaure les sessions de caisse de l'appareil après un pull complet.

final class CashSessionRestorerProvider
    extends
        $FunctionalProvider<
          CashSessionRestorer,
          CashSessionRestorer,
          CashSessionRestorer
        >
    with $Provider<CashSessionRestorer> {
  /// Restaure les sessions de caisse de l'appareil après un pull complet.
  CashSessionRestorerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cashSessionRestorerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cashSessionRestorerHash();

  @$internal
  @override
  $ProviderElement<CashSessionRestorer> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CashSessionRestorer create(Ref ref) {
    return cashSessionRestorer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CashSessionRestorer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CashSessionRestorer>(value),
    );
  }
}

String _$cashSessionRestorerHash() =>
    r'd64d74600945ee87ab3dd874c091531254c56d33';
