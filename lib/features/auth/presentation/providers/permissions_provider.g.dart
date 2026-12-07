// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permissions_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Permissions de l'opérateur courant, lues de son profil (dernière liste
/// connue hors ligne ; le serveur fait autorité).
///
/// Propriétaire et ancien jeton sans membre : toutes. Hors session : aucune.
/// Les écrans consultent ce provider (ou `RequirePermission`) et ne
/// comparent jamais les rôles eux-mêmes.

@ProviderFor(permissions)
final permissionsProvider = PermissionsProvider._();

/// Permissions de l'opérateur courant, lues de son profil (dernière liste
/// connue hors ligne ; le serveur fait autorité).
///
/// Propriétaire et ancien jeton sans membre : toutes. Hors session : aucune.
/// Les écrans consultent ce provider (ou `RequirePermission`) et ne
/// comparent jamais les rôles eux-mêmes.

final class PermissionsProvider
    extends
        $FunctionalProvider<
          OperatorPermissions,
          OperatorPermissions,
          OperatorPermissions
        >
    with $Provider<OperatorPermissions> {
  /// Permissions de l'opérateur courant, lues de son profil (dernière liste
  /// connue hors ligne ; le serveur fait autorité).
  ///
  /// Propriétaire et ancien jeton sans membre : toutes. Hors session : aucune.
  /// Les écrans consultent ce provider (ou `RequirePermission`) et ne
  /// comparent jamais les rôles eux-mêmes.
  PermissionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionsHash();

  @$internal
  @override
  $ProviderElement<OperatorPermissions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OperatorPermissions create(Ref ref) {
    return permissions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OperatorPermissions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OperatorPermissions>(value),
    );
  }
}

String _$permissionsHash() => r'09d3496a348f61130d34a28a84badd83540e1994';

/// Ventes visibles par l'opérateur courant (TD-6) : null = toutes
/// (`sales.view_all`) ; sinon l'id du membre, dont seules les ventes du
/// jour sont montrées (caissier : `sales.view_own`).

@ProviderFor(salesScope)
final salesScopeProvider = SalesScopeProvider._();

/// Ventes visibles par l'opérateur courant (TD-6) : null = toutes
/// (`sales.view_all`) ; sinon l'id du membre, dont seules les ventes du
/// jour sont montrées (caissier : `sales.view_own`).

final class SalesScopeProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Ventes visibles par l'opérateur courant (TD-6) : null = toutes
  /// (`sales.view_all`) ; sinon l'id du membre, dont seules les ventes du
  /// jour sont montrées (caissier : `sales.view_own`).
  SalesScopeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'salesScopeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$salesScopeHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return salesScope(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$salesScopeHash() => r'fec8d2f1b8ff64e8cecd718973ef9032210231a9';
