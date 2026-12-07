// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_duration_guard.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Garde de la durée hors ligne (TD-9), partagé par l'intercepteur de
/// contact, le verrouillage de session et l'ouverture hors ligne.

@ProviderFor(offlineDurationGuard)
final offlineDurationGuardProvider = OfflineDurationGuardProvider._();

/// Garde de la durée hors ligne (TD-9), partagé par l'intercepteur de
/// contact, le verrouillage de session et l'ouverture hors ligne.

final class OfflineDurationGuardProvider
    extends
        $FunctionalProvider<
          OfflineDurationGuard,
          OfflineDurationGuard,
          OfflineDurationGuard
        >
    with $Provider<OfflineDurationGuard> {
  /// Garde de la durée hors ligne (TD-9), partagé par l'intercepteur de
  /// contact, le verrouillage de session et l'ouverture hors ligne.
  OfflineDurationGuardProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offlineDurationGuardProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offlineDurationGuardHash();

  @$internal
  @override
  $ProviderElement<OfflineDurationGuard> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OfflineDurationGuard create(Ref ref) {
    return offlineDurationGuard(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OfflineDurationGuard value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OfflineDurationGuard>(value),
    );
  }
}

String _$offlineDurationGuardHash() =>
    r'808f5dc669a1c5a2ef7dbfb528f8e0bb8528228e';
