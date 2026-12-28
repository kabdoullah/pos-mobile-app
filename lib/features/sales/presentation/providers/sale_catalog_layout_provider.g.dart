// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sale_catalog_layout_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Affichage choisi sur l'appareil (bouton Liste / Grille de l'en-tête),
/// gardé pour les prochaines ventes. Grille pour qui n'a jamais choisi.

@ProviderFor(SaleCatalogLayoutPreference)
final saleCatalogLayoutPreferenceProvider =
    SaleCatalogLayoutPreferenceProvider._();

/// Affichage choisi sur l'appareil (bouton Liste / Grille de l'en-tête),
/// gardé pour les prochaines ventes. Grille pour qui n'a jamais choisi.
final class SaleCatalogLayoutPreferenceProvider
    extends
        $AsyncNotifierProvider<SaleCatalogLayoutPreference, SaleCatalogLayout> {
  /// Affichage choisi sur l'appareil (bouton Liste / Grille de l'en-tête),
  /// gardé pour les prochaines ventes. Grille pour qui n'a jamais choisi.
  SaleCatalogLayoutPreferenceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'saleCatalogLayoutPreferenceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$saleCatalogLayoutPreferenceHash();

  @$internal
  @override
  SaleCatalogLayoutPreference create() => SaleCatalogLayoutPreference();
}

String _$saleCatalogLayoutPreferenceHash() =>
    r'45bd92867381fe4fed0d6d5a57212c76431ec806';

/// Affichage choisi sur l'appareil (bouton Liste / Grille de l'en-tête),
/// gardé pour les prochaines ventes. Grille pour qui n'a jamais choisi.

abstract class _$SaleCatalogLayoutPreference
    extends $AsyncNotifier<SaleCatalogLayout> {
  FutureOr<SaleCatalogLayout> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<SaleCatalogLayout>, SaleCatalogLayout>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SaleCatalogLayout>, SaleCatalogLayout>,
              AsyncValue<SaleCatalogLayout>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
