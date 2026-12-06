// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'current_operator.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Membre au nom duquel les opérations sont créées, tant que la session est
/// déverrouillée. Écrit par la couche auth (déverrouillage, verrouillage,
/// changement de compte), lu par la file de synchronisation au moment de
/// figer l'auteur.

@ProviderFor(CurrentOperator)
final currentOperatorProvider = CurrentOperatorProvider._();

/// Membre au nom duquel les opérations sont créées, tant que la session est
/// déverrouillée. Écrit par la couche auth (déverrouillage, verrouillage,
/// changement de compte), lu par la file de synchronisation au moment de
/// figer l'auteur.
final class CurrentOperatorProvider
    extends $NotifierProvider<CurrentOperator, Operator?> {
  /// Membre au nom duquel les opérations sont créées, tant que la session est
  /// déverrouillée. Écrit par la couche auth (déverrouillage, verrouillage,
  /// changement de compte), lu par la file de synchronisation au moment de
  /// figer l'auteur.
  CurrentOperatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentOperatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentOperatorHash();

  @$internal
  @override
  CurrentOperator create() => CurrentOperator();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Operator? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Operator?>(value),
    );
  }
}

String _$currentOperatorHash() => r'c8690f7af21508e73158abd2e446a59f962b499b';

/// Membre au nom duquel les opérations sont créées, tant que la session est
/// déverrouillée. Écrit par la couche auth (déverrouillage, verrouillage,
/// changement de compte), lu par la file de synchronisation au moment de
/// figer l'auteur.

abstract class _$CurrentOperator extends $Notifier<Operator?> {
  Operator? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Operator?, Operator?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Operator?, Operator?>,
              Operator?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
