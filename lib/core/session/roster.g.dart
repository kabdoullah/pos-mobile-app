// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'roster.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Implémentation fournie par la couche auth (surchargée dans `main.dart`,
/// comme le stockage des jetons).

@ProviderFor(rosterStore)
final rosterStoreProvider = RosterStoreProvider._();

/// Implémentation fournie par la couche auth (surchargée dans `main.dart`,
/// comme le stockage des jetons).

final class RosterStoreProvider
    extends $FunctionalProvider<RosterStore, RosterStore, RosterStore>
    with $Provider<RosterStore> {
  /// Implémentation fournie par la couche auth (surchargée dans `main.dart`,
  /// comme le stockage des jetons).
  RosterStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rosterStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rosterStoreHash();

  @$internal
  @override
  $ProviderElement<RosterStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RosterStore create(Ref ref) {
    return rosterStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RosterStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RosterStore>(value),
    );
  }
}

String _$rosterStoreHash() => r'a65e3be9c3a36698fb77bd8641742006a0213708';
