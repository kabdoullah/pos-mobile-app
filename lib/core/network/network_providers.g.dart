// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fournit l'implémentation de TokenStorage.
/// Doit être surchargé dans ProviderScope avant utilisation.

@ProviderFor(tokenStorage)
final tokenStorageProvider = TokenStorageProvider._();

/// Fournit l'implémentation de TokenStorage.
/// Doit être surchargé dans ProviderScope avant utilisation.

final class TokenStorageProvider
    extends $FunctionalProvider<TokenStorage, TokenStorage, TokenStorage>
    with $Provider<TokenStorage> {
  /// Fournit l'implémentation de TokenStorage.
  /// Doit être surchargé dans ProviderScope avant utilisation.
  TokenStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tokenStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tokenStorageHash();

  @$internal
  @override
  $ProviderElement<TokenStorage> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TokenStorage create(Ref ref) {
    return tokenStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TokenStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TokenStorage>(value),
    );
  }
}

String _$tokenStorageHash() => r'933c687bf82b887d80dad2bef492738452d67578';

/// Diffuse la raison de la fin de session (session refusée, appareil
/// révoqué). La couche auth écoute ce flux et redirige vers l'écran de
/// connexion.

@ProviderFor(authExpiredController)
final authExpiredControllerProvider = AuthExpiredControllerProvider._();

/// Diffuse la raison de la fin de session (session refusée, appareil
/// révoqué). La couche auth écoute ce flux et redirige vers l'écran de
/// connexion.

final class AuthExpiredControllerProvider
    extends
        $FunctionalProvider<
          Raw<StreamController<SessionEndReason>>,
          Raw<StreamController<SessionEndReason>>,
          Raw<StreamController<SessionEndReason>>
        >
    with $Provider<Raw<StreamController<SessionEndReason>>> {
  /// Diffuse la raison de la fin de session (session refusée, appareil
  /// révoqué). La couche auth écoute ce flux et redirige vers l'écran de
  /// connexion.
  AuthExpiredControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authExpiredControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authExpiredControllerHash();

  @$internal
  @override
  $ProviderElement<Raw<StreamController<SessionEndReason>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Raw<StreamController<SessionEndReason>> create(Ref ref) {
    return authExpiredController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Raw<StreamController<SessionEndReason>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Raw<StreamController<SessionEndReason>>>(value),
    );
  }
}

String _$authExpiredControllerHash() =>
    r'c71ba6a608d817253ebd2e88af20170a5b692e22';

/// Diffuse la suspension (contacts du support compris) quand le serveur
/// répond que la boutique est suspendue. La couche auth écoute ce flux et
/// bascule sur l'écran de suspension.

@ProviderFor(storeSuspendedController)
final storeSuspendedControllerProvider = StoreSuspendedControllerProvider._();

/// Diffuse la suspension (contacts du support compris) quand le serveur
/// répond que la boutique est suspendue. La couche auth écoute ce flux et
/// bascule sur l'écran de suspension.

final class StoreSuspendedControllerProvider
    extends
        $FunctionalProvider<
          Raw<StreamController<StoreSuspendedException>>,
          Raw<StreamController<StoreSuspendedException>>,
          Raw<StreamController<StoreSuspendedException>>
        >
    with $Provider<Raw<StreamController<StoreSuspendedException>>> {
  /// Diffuse la suspension (contacts du support compris) quand le serveur
  /// répond que la boutique est suspendue. La couche auth écoute ce flux et
  /// bascule sur l'écran de suspension.
  StoreSuspendedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storeSuspendedControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storeSuspendedControllerHash();

  @$internal
  @override
  $ProviderElement<Raw<StreamController<StoreSuspendedException>>>
  $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  Raw<StreamController<StoreSuspendedException>> create(Ref ref) {
    return storeSuspendedController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    Raw<StreamController<StoreSuspendedException>> value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Raw<StreamController<StoreSuspendedException>>>(
            value,
          ),
    );
  }
}

String _$storeSuspendedControllerHash() =>
    r'1a52673b735cf0844ee330a3eb0fdbd97bb53103';

/// Mémorise la suspension de la boutique entre deux lancements de l'app.

@ProviderFor(storeSuspensionStorage)
final storeSuspensionStorageProvider = StoreSuspensionStorageProvider._();

/// Mémorise la suspension de la boutique entre deux lancements de l'app.

final class StoreSuspensionStorageProvider
    extends
        $FunctionalProvider<
          StoreSuspensionStorage,
          StoreSuspensionStorage,
          StoreSuspensionStorage
        >
    with $Provider<StoreSuspensionStorage> {
  /// Mémorise la suspension de la boutique entre deux lancements de l'app.
  StoreSuspensionStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storeSuspensionStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storeSuspensionStorageHash();

  @$internal
  @override
  $ProviderElement<StoreSuspensionStorage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StoreSuspensionStorage create(Ref ref) {
    return storeSuspensionStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoreSuspensionStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoreSuspensionStorage>(value),
    );
  }
}

String _$storeSuspensionStorageHash() =>
    r'e92e7b9e20d7548ade3d622e980465456d82cad3';

/// En-têtes de contact de l'appareil (séquence, version des membres) et
/// `X-Min-Next-Seq` (phases 6a et 6b du backend).

@ProviderFor(deviceContactInterceptor)
final deviceContactInterceptorProvider = DeviceContactInterceptorProvider._();

/// En-têtes de contact de l'appareil (séquence, version des membres) et
/// `X-Min-Next-Seq` (phases 6a et 6b du backend).

final class DeviceContactInterceptorProvider
    extends
        $FunctionalProvider<
          DeviceContactInterceptor,
          DeviceContactInterceptor,
          DeviceContactInterceptor
        >
    with $Provider<DeviceContactInterceptor> {
  /// En-têtes de contact de l'appareil (séquence, version des membres) et
  /// `X-Min-Next-Seq` (phases 6a et 6b du backend).
  DeviceContactInterceptorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceContactInterceptorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceContactInterceptorHash();

  @$internal
  @override
  $ProviderElement<DeviceContactInterceptor> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeviceContactInterceptor create(Ref ref) {
    return deviceContactInterceptor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceContactInterceptor value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceContactInterceptor>(value),
    );
  }
}

String _$deviceContactInterceptorHash() =>
    r'7ae60fe69bd009a4983bfd529940206147c961aa';

/// Seul point de renouvellement de la session (secret d'appareil, ancien
/// refresh token, transition vers l'enregistrement de l'appareil).

@ProviderFor(sessionRefresher)
final sessionRefresherProvider = SessionRefresherProvider._();

/// Seul point de renouvellement de la session (secret d'appareil, ancien
/// refresh token, transition vers l'enregistrement de l'appareil).

final class SessionRefresherProvider
    extends
        $FunctionalProvider<
          SessionRefresher,
          SessionRefresher,
          SessionRefresher
        >
    with $Provider<SessionRefresher> {
  /// Seul point de renouvellement de la session (secret d'appareil, ancien
  /// refresh token, transition vers l'enregistrement de l'appareil).
  SessionRefresherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionRefresherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionRefresherHash();

  @$internal
  @override
  $ProviderElement<SessionRefresher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionRefresher create(Ref ref) {
    return sessionRefresher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionRefresher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionRefresher>(value),
    );
  }
}

String _$sessionRefresherHash() => r'2d2c2ddeea0a0b72d26df23afa64255ccc6edd83';

/// Fournit une instance Dio configurée avec auth JWT, rafraîchissement et
/// gestion des erreurs.

@ProviderFor(dio)
final dioProvider = DioProvider._();

/// Fournit une instance Dio configurée avec auth JWT, rafraîchissement et
/// gestion des erreurs.

final class DioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  /// Fournit une instance Dio configurée avec auth JWT, rafraîchissement et
  /// gestion des erreurs.
  DioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return dio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$dioHash() => r'9a7652eb900b702bc76c59792936df9546b9e4a7';

/// Cache disque et mémoire des photos produit (`cached_network_image`),
/// téléchargées via le [Dio] authentifié. Clé = `product_<id>_<version>`.

@ProviderFor(imageCacheManager)
final imageCacheManagerProvider = ImageCacheManagerProvider._();

/// Cache disque et mémoire des photos produit (`cached_network_image`),
/// téléchargées via le [Dio] authentifié. Clé = `product_<id>_<version>`.

final class ImageCacheManagerProvider
    extends
        $FunctionalProvider<
          BaseCacheManager,
          BaseCacheManager,
          BaseCacheManager
        >
    with $Provider<BaseCacheManager> {
  /// Cache disque et mémoire des photos produit (`cached_network_image`),
  /// téléchargées via le [Dio] authentifié. Clé = `product_<id>_<version>`.
  ImageCacheManagerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'imageCacheManagerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$imageCacheManagerHash();

  @$internal
  @override
  $ProviderElement<BaseCacheManager> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BaseCacheManager create(Ref ref) {
    return imageCacheManager(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BaseCacheManager value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BaseCacheManager>(value),
    );
  }
}

String _$imageCacheManagerHash() => r'303dfd8714c883bea41b82081cbf0af6e94dd2e0';

/// Fournit l'implémentation concrète SecureTokenStorage.

@ProviderFor(secureTokenStorage)
final secureTokenStorageProvider = SecureTokenStorageProvider._();

/// Fournit l'implémentation concrète SecureTokenStorage.

final class SecureTokenStorageProvider
    extends
        $FunctionalProvider<
          SecureTokenStorage,
          SecureTokenStorage,
          SecureTokenStorage
        >
    with $Provider<SecureTokenStorage> {
  /// Fournit l'implémentation concrète SecureTokenStorage.
  SecureTokenStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secureTokenStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secureTokenStorageHash();

  @$internal
  @override
  $ProviderElement<SecureTokenStorage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SecureTokenStorage create(Ref ref) {
    return secureTokenStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecureTokenStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecureTokenStorage>(value),
    );
  }
}

String _$secureTokenStorageHash() =>
    r'ec2a6ab4973e2476db2619c692e149e324a2cdab';

/// Fournit le stockage du PIN pour sa gestion locale.

@ProviderFor(pinStorage)
final pinStorageProvider = PinStorageProvider._();

/// Fournit le stockage du PIN pour sa gestion locale.

final class PinStorageProvider
    extends $FunctionalProvider<PinStorage, PinStorage, PinStorage>
    with $Provider<PinStorage> {
  /// Fournit le stockage du PIN pour sa gestion locale.
  PinStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinStorageHash();

  @$internal
  @override
  $ProviderElement<PinStorage> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PinStorage create(Ref ref) {
    return pinStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PinStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PinStorage>(value),
    );
  }
}

String _$pinStorageHash() => r'9f259f5997e15fd7bf1ca60f0c1274d81f375634';

/// Fournit la data source distante de synchronisation.

@ProviderFor(syncRemoteDataSource)
final syncRemoteDataSourceProvider = SyncRemoteDataSourceProvider._();

/// Fournit la data source distante de synchronisation.

final class SyncRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          SyncRemoteDataSource,
          SyncRemoteDataSource,
          SyncRemoteDataSource
        >
    with $Provider<SyncRemoteDataSource> {
  /// Fournit la data source distante de synchronisation.
  SyncRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<SyncRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SyncRemoteDataSource create(Ref ref) {
    return syncRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncRemoteDataSource>(value),
    );
  }
}

String _$syncRemoteDataSourceHash() =>
    r'af7dbac468911e380f9f49ddfd2ceafeb54d1176';
