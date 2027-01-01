// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_di_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Visites guidées déjà vues, sur l'appareil.

@ProviderFor(tourRepository)
final tourRepositoryProvider = TourRepositoryProvider._();

/// Visites guidées déjà vues, sur l'appareil.

final class TourRepositoryProvider
    extends $FunctionalProvider<TourRepository, TourRepository, TourRepository>
    with $Provider<TourRepository> {
  /// Visites guidées déjà vues, sur l'appareil.
  TourRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tourRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tourRepositoryHash();

  @$internal
  @override
  $ProviderElement<TourRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TourRepository create(Ref ref) {
    return tourRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TourRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TourRepository>(value),
    );
  }
}

String _$tourRepositoryHash() => r'7d52fd671e39d68ab50109318f7e0071127a97bb';
