// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'operator_since_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Heure du dernier déverrouillage de la session en cours (« Caissier ·
/// depuis 13:40 » du menu utilisateur), null hors session. Un verrouillage
/// suivi d'un déverrouillage la remet à l'heure.
///
/// Gardé en vie dès le lancement (`app.dart`) pour voir chaque
/// déverrouillage, même quand l'accueil n'est pas affiché.

@ProviderFor(OperatorSince)
final operatorSinceProvider = OperatorSinceProvider._();

/// Heure du dernier déverrouillage de la session en cours (« Caissier ·
/// depuis 13:40 » du menu utilisateur), null hors session. Un verrouillage
/// suivi d'un déverrouillage la remet à l'heure.
///
/// Gardé en vie dès le lancement (`app.dart`) pour voir chaque
/// déverrouillage, même quand l'accueil n'est pas affiché.
final class OperatorSinceProvider
    extends $NotifierProvider<OperatorSince, DateTime?> {
  /// Heure du dernier déverrouillage de la session en cours (« Caissier ·
  /// depuis 13:40 » du menu utilisateur), null hors session. Un verrouillage
  /// suivi d'un déverrouillage la remet à l'heure.
  ///
  /// Gardé en vie dès le lancement (`app.dart`) pour voir chaque
  /// déverrouillage, même quand l'accueil n'est pas affiché.
  OperatorSinceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'operatorSinceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$operatorSinceHash();

  @$internal
  @override
  OperatorSince create() => OperatorSince();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }
}

String _$operatorSinceHash() => r'2c6d76a571924716dbcfc5dce1fcaa95b4b2f2cf';

/// Heure du dernier déverrouillage de la session en cours (« Caissier ·
/// depuis 13:40 » du menu utilisateur), null hors session. Un verrouillage
/// suivi d'un déverrouillage la remet à l'heure.
///
/// Gardé en vie dès le lancement (`app.dart`) pour voir chaque
/// déverrouillage, même quand l'accueil n'est pas affiché.

abstract class _$OperatorSince extends $Notifier<DateTime?> {
  DateTime? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateTime?, DateTime?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateTime?, DateTime?>,
              DateTime?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
