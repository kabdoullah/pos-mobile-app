// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seen_tours_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Personne qui tient l'appareil : le membre déverrouillé, ou le compte s'il
/// n'a pas encore d'équipe. `null` hors session.

@ProviderFor(tourPerson)
final tourPersonProvider = TourPersonProvider._();

/// Personne qui tient l'appareil : le membre déverrouillé, ou le compte s'il
/// n'a pas encore d'équipe. `null` hors session.

final class TourPersonProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Personne qui tient l'appareil : le membre déverrouillé, ou le compte s'il
  /// n'a pas encore d'équipe. `null` hors session.
  TourPersonProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tourPersonProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tourPersonHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return tourPerson(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$tourPersonHash() => r'14eb521d1cdf28fc1bf22c5d45fc3fea95778e07';

/// Visites déjà vues par la personne qui tient l'appareil. Hors session, ou si
/// l'appareil ne sait pas répondre, toutes : aucune visite ne s'ouvre.

@ProviderFor(SeenTours)
final seenToursProvider = SeenToursProvider._();

/// Visites déjà vues par la personne qui tient l'appareil. Hors session, ou si
/// l'appareil ne sait pas répondre, toutes : aucune visite ne s'ouvre.
final class SeenToursProvider
    extends $AsyncNotifierProvider<SeenTours, Set<Tour>> {
  /// Visites déjà vues par la personne qui tient l'appareil. Hors session, ou si
  /// l'appareil ne sait pas répondre, toutes : aucune visite ne s'ouvre.
  SeenToursProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seenToursProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seenToursHash();

  @$internal
  @override
  SeenTours create() => SeenTours();
}

String _$seenToursHash() => r'f411663ea01d5a97d0780a36a04bf1c7c5a361b7';

/// Visites déjà vues par la personne qui tient l'appareil. Hors session, ou si
/// l'appareil ne sait pas répondre, toutes : aucune visite ne s'ouvre.

abstract class _$SeenTours extends $AsyncNotifier<Set<Tour>> {
  FutureOr<Set<Tour>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Set<Tour>>, Set<Tour>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Set<Tour>>, Set<Tour>>,
              AsyncValue<Set<Tour>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
