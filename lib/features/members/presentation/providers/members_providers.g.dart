// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'members_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Membres de la boutique, lus sur le serveur (écran « Employés »).

@ProviderFor(storeMembers)
final storeMembersProvider = StoreMembersProvider._();

/// Membres de la boutique, lus sur le serveur (écran « Employés »).

final class StoreMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<StoreMember>>,
          List<StoreMember>,
          FutureOr<List<StoreMember>>
        >
    with
        $FutureModifier<List<StoreMember>>,
        $FutureProvider<List<StoreMember>> {
  /// Membres de la boutique, lus sur le serveur (écran « Employés »).
  StoreMembersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storeMembersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storeMembersHash();

  @$internal
  @override
  $FutureProviderElement<List<StoreMember>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<StoreMember>> create(Ref ref) {
    return storeMembers(ref);
  }
}

String _$storeMembersHash() => r'a3cf59a7ac2a23df974cdc2d4499f427aadebf28';

/// Écritures de l'écran « Employés ». `keepAlive` : la feuille qui
/// déclenche l'appel peut disparaître pendant la requête.
///
/// Chaque méthode lève [StepUpRequiredException] sans jeton valable (le
/// jeton refusé est oublié) : l'écran redemande le mot de passe.

@ProviderFor(MemberActions)
final memberActionsProvider = MemberActionsProvider._();

/// Écritures de l'écran « Employés ». `keepAlive` : la feuille qui
/// déclenche l'appel peut disparaître pendant la requête.
///
/// Chaque méthode lève [StepUpRequiredException] sans jeton valable (le
/// jeton refusé est oublié) : l'écran redemande le mot de passe.
final class MemberActionsProvider
    extends $NotifierProvider<MemberActions, void> {
  /// Écritures de l'écran « Employés ». `keepAlive` : la feuille qui
  /// déclenche l'appel peut disparaître pendant la requête.
  ///
  /// Chaque méthode lève [StepUpRequiredException] sans jeton valable (le
  /// jeton refusé est oublié) : l'écran redemande le mot de passe.
  MemberActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberActionsHash();

  @$internal
  @override
  MemberActions create() => MemberActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$memberActionsHash() => r'9821c453a989459336dea7cfb70d56f1f6279670';

/// Écritures de l'écran « Employés ». `keepAlive` : la feuille qui
/// déclenche l'appel peut disparaître pendant la requête.
///
/// Chaque méthode lève [StepUpRequiredException] sans jeton valable (le
/// jeton refusé est oublié) : l'écran redemande le mot de passe.

abstract class _$MemberActions extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
