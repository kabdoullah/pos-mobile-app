// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'monotonic_clock.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Horloge monotone de l'app (surchargée dans les tests).

@ProviderFor(monotonicClock)
final monotonicClockProvider = MonotonicClockProvider._();

/// Horloge monotone de l'app (surchargée dans les tests).

final class MonotonicClockProvider
    extends $FunctionalProvider<MonotonicClock, MonotonicClock, MonotonicClock>
    with $Provider<MonotonicClock> {
  /// Horloge monotone de l'app (surchargée dans les tests).
  MonotonicClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'monotonicClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$monotonicClockHash();

  @$internal
  @override
  $ProviderElement<MonotonicClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MonotonicClock create(Ref ref) {
    return monotonicClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MonotonicClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MonotonicClock>(value),
    );
  }
}

String _$monotonicClockHash() => r'ae0f1a287f0f42d1598a3fdccad085b18044b095';
