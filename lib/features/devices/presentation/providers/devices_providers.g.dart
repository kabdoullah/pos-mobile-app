// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'devices_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Appareils de la boutique, lus sur le serveur (écran « Appareils »).

@ProviderFor(devices)
final devicesProvider = DevicesProvider._();

/// Appareils de la boutique, lus sur le serveur (écran « Appareils »).

final class DevicesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Device>>,
          List<Device>,
          FutureOr<List<Device>>
        >
    with $FutureModifier<List<Device>>, $FutureProvider<List<Device>> {
  /// Appareils de la boutique, lus sur le serveur (écran « Appareils »).
  DevicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'devicesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$devicesHash();

  @$internal
  @override
  $FutureProviderElement<List<Device>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Device>> create(Ref ref) {
    return devices(ref);
  }
}

String _$devicesHash() => r'746e04f1af669c5548e03a51615d11fd2e0716f0';

/// Jeton d'authentification renforcée, en mémoire seulement (jamais
/// stocké) : il permet d'enchaîner plusieurs révocations pendant ses 5
/// minutes. Oublié au changement de compte.

@ProviderFor(StepUpSession)
final stepUpSessionProvider = StepUpSessionProvider._();

/// Jeton d'authentification renforcée, en mémoire seulement (jamais
/// stocké) : il permet d'enchaîner plusieurs révocations pendant ses 5
/// minutes. Oublié au changement de compte.
final class StepUpSessionProvider
    extends $NotifierProvider<StepUpSession, StepUpToken?> {
  /// Jeton d'authentification renforcée, en mémoire seulement (jamais
  /// stocké) : il permet d'enchaîner plusieurs révocations pendant ses 5
  /// minutes. Oublié au changement de compte.
  StepUpSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stepUpSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stepUpSessionHash();

  @$internal
  @override
  StepUpSession create() => StepUpSession();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StepUpToken? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StepUpToken?>(value),
    );
  }
}

String _$stepUpSessionHash() => r'bd7505c2a276895092f63e1a2b3528e408c5c2d6';

/// Jeton d'authentification renforcée, en mémoire seulement (jamais
/// stocké) : il permet d'enchaîner plusieurs révocations pendant ses 5
/// minutes. Oublié au changement de compte.

abstract class _$StepUpSession extends $Notifier<StepUpToken?> {
  StepUpToken? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<StepUpToken?, StepUpToken?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StepUpToken?, StepUpToken?>,
              StepUpToken?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Écritures de l'écran « Appareils ». `keepAlive` : la feuille ou le
/// dialogue qui déclenche l'appel peut disparaître pendant la requête.

@ProviderFor(DeviceActions)
final deviceActionsProvider = DeviceActionsProvider._();

/// Écritures de l'écran « Appareils ». `keepAlive` : la feuille ou le
/// dialogue qui déclenche l'appel peut disparaître pendant la requête.
final class DeviceActionsProvider
    extends $NotifierProvider<DeviceActions, void> {
  /// Écritures de l'écran « Appareils ». `keepAlive` : la feuille ou le
  /// dialogue qui déclenche l'appel peut disparaître pendant la requête.
  DeviceActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceActionsHash();

  @$internal
  @override
  DeviceActions create() => DeviceActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$deviceActionsHash() => r'902838080ea9600368e2c34e4f1d4f103cf60817';

/// Écritures de l'écran « Appareils ». `keepAlive` : la feuille ou le
/// dialogue qui déclenche l'appel peut disparaître pendant la requête.

abstract class _$DeviceActions extends $Notifier<void> {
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
