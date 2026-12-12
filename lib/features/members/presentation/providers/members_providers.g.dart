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

/// Ventes du jour de [memberId] **enregistrées sur ce téléphone** (R1) :
/// le serveur seul connaît celles des autres appareils. Réémet à chaque
/// vente, se réabonne à minuit.

@ProviderFor(memberTodayStats)
final memberTodayStatsProvider = MemberTodayStatsFamily._();

/// Ventes du jour de [memberId] **enregistrées sur ce téléphone** (R1) :
/// le serveur seul connaît celles des autres appareils. Réémet à chaque
/// vente, se réabonne à minuit.

final class MemberTodayStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<DailyStats>,
          DailyStats,
          Stream<DailyStats>
        >
    with $FutureModifier<DailyStats>, $StreamProvider<DailyStats> {
  /// Ventes du jour de [memberId] **enregistrées sur ce téléphone** (R1) :
  /// le serveur seul connaît celles des autres appareils. Réémet à chaque
  /// vente, se réabonne à minuit.
  MemberTodayStatsProvider._({
    required MemberTodayStatsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'memberTodayStatsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$memberTodayStatsHash();

  @override
  String toString() {
    return r'memberTodayStatsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<DailyStats> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<DailyStats> create(Ref ref) {
    final argument = this.argument as String;
    return memberTodayStats(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MemberTodayStatsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$memberTodayStatsHash() => r'25fda922f10f938ff941591803f720d820bc14aa';

/// Ventes du jour de [memberId] **enregistrées sur ce téléphone** (R1) :
/// le serveur seul connaît celles des autres appareils. Réémet à chaque
/// vente, se réabonne à minuit.

final class MemberTodayStatsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<DailyStats>, String> {
  MemberTodayStatsFamily._()
    : super(
        retry: null,
        name: r'memberTodayStatsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Ventes du jour de [memberId] **enregistrées sur ce téléphone** (R1) :
  /// le serveur seul connaît celles des autres appareils. Réémet à chaque
  /// vente, se réabonne à minuit.

  MemberTodayStatsProvider call(String memberId) =>
      MemberTodayStatsProvider._(argument: memberId, from: this);

  @override
  String toString() => r'memberTodayStatsProvider';
}

/// Dernière vente de [memberId] sur tous les appareils, lue dans
/// l'activité du serveur (R2 : une ligne, en ligne, formule Business) ;
/// null s'il n'en a pas fait depuis [lastSaleLookback].

@ProviderFor(memberLastSale)
final memberLastSaleProvider = MemberLastSaleFamily._();

/// Dernière vente de [memberId] sur tous les appareils, lue dans
/// l'activité du serveur (R2 : une ligne, en ligne, formule Business) ;
/// null s'il n'en a pas fait depuis [lastSaleLookback].

final class MemberLastSaleProvider
    extends
        $FunctionalProvider<
          AsyncValue<ActivityItem?>,
          ActivityItem?,
          FutureOr<ActivityItem?>
        >
    with $FutureModifier<ActivityItem?>, $FutureProvider<ActivityItem?> {
  /// Dernière vente de [memberId] sur tous les appareils, lue dans
  /// l'activité du serveur (R2 : une ligne, en ligne, formule Business) ;
  /// null s'il n'en a pas fait depuis [lastSaleLookback].
  MemberLastSaleProvider._({
    required MemberLastSaleFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'memberLastSaleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$memberLastSaleHash();

  @override
  String toString() {
    return r'memberLastSaleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ActivityItem?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ActivityItem?> create(Ref ref) {
    final argument = this.argument as String;
    return memberLastSale(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MemberLastSaleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$memberLastSaleHash() => r'8142154319e469e42a95a10d6d76b0ed2cd293d7';

/// Dernière vente de [memberId] sur tous les appareils, lue dans
/// l'activité du serveur (R2 : une ligne, en ligne, formule Business) ;
/// null s'il n'en a pas fait depuis [lastSaleLookback].

final class MemberLastSaleFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ActivityItem?>, String> {
  MemberLastSaleFamily._()
    : super(
        retry: null,
        name: r'memberLastSaleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Dernière vente de [memberId] sur tous les appareils, lue dans
  /// l'activité du serveur (R2 : une ligne, en ligne, formule Business) ;
  /// null s'il n'en a pas fait depuis [lastSaleLookback].

  MemberLastSaleProvider call(String memberId) =>
      MemberLastSaleProvider._(argument: memberId, from: this);

  @override
  String toString() => r'memberLastSaleProvider';
}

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
