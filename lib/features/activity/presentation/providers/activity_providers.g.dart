// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// « Opérations à vérifier » : première page à l'ouverture, les suivantes
/// avec [loadMore].

@ProviderFor(OperationsToReview)
final operationsToReviewProvider = OperationsToReviewProvider._();

/// « Opérations à vérifier » : première page à l'ouverture, les suivantes
/// avec [loadMore].
final class OperationsToReviewProvider
    extends $AsyncNotifierProvider<OperationsToReview, ReviewList> {
  /// « Opérations à vérifier » : première page à l'ouverture, les suivantes
  /// avec [loadMore].
  OperationsToReviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'operationsToReviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$operationsToReviewHash();

  @$internal
  @override
  OperationsToReview create() => OperationsToReview();
}

String _$operationsToReviewHash() =>
    r'8bc69d4b749a4f161817bd80334a0cfea663ba0a';

/// « Opérations à vérifier » : première page à l'ouverture, les suivantes
/// avec [loadMore].

abstract class _$OperationsToReview extends $AsyncNotifier<ReviewList> {
  FutureOr<ReviewList> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ReviewList>, ReviewList>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ReviewList>, ReviewList>,
              AsyncValue<ReviewList>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Nombre d'opérations à vérifier pour le bandeau de « Équipe » : celles
/// de la première page, `more` s'il y en a d'autres. Null tant qu'il n'est
/// pas connu (chargement, hors ligne, erreur) : le bandeau se tait.

@ProviderFor(operationsToReviewCount)
final operationsToReviewCountProvider = OperationsToReviewCountProvider._();

/// Nombre d'opérations à vérifier pour le bandeau de « Équipe » : celles
/// de la première page, `more` s'il y en a d'autres. Null tant qu'il n'est
/// pas connu (chargement, hors ligne, erreur) : le bandeau se tait.

final class OperationsToReviewCountProvider
    extends
        $FunctionalProvider<
          ({int count, bool more})?,
          ({int count, bool more})?,
          ({int count, bool more})?
        >
    with $Provider<({int count, bool more})?> {
  /// Nombre d'opérations à vérifier pour le bandeau de « Équipe » : celles
  /// de la première page, `more` s'il y en a d'autres. Null tant qu'il n'est
  /// pas connu (chargement, hors ligne, erreur) : le bandeau se tait.
  OperationsToReviewCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'operationsToReviewCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$operationsToReviewCountHash();

  @$internal
  @override
  $ProviderElement<({int count, bool more})?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ({int count, bool more})? create(Ref ref) {
    return operationsToReviewCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int count, bool more})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({int count, bool more})?>(value),
    );
  }
}

String _$operationsToReviewCountHash() =>
    r'177b3097e22bf1c6ed6783f0890196f9175dc577';

/// Activité filtrée par [query] : première page à l'ouverture, les
/// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.

@ProviderFor(ActivityFeed)
final activityFeedProvider = ActivityFeedFamily._();

/// Activité filtrée par [query] : première page à l'ouverture, les
/// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.
final class ActivityFeedProvider
    extends $AsyncNotifierProvider<ActivityFeed, ActivityList> {
  /// Activité filtrée par [query] : première page à l'ouverture, les
  /// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.
  ActivityFeedProvider._({
    required ActivityFeedFamily super.from,
    required ActivityQuery super.argument,
  }) : super(
         retry: null,
         name: r'activityFeedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activityFeedHash();

  @override
  String toString() {
    return r'activityFeedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ActivityFeed create() => ActivityFeed();

  @override
  bool operator ==(Object other) {
    return other is ActivityFeedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activityFeedHash() => r'49163329c03ad3e3e4c637574206fedd3555c377';

/// Activité filtrée par [query] : première page à l'ouverture, les
/// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.

final class ActivityFeedFamily extends $Family
    with
        $ClassFamilyOverride<
          ActivityFeed,
          AsyncValue<ActivityList>,
          ActivityList,
          FutureOr<ActivityList>,
          ActivityQuery
        > {
  ActivityFeedFamily._()
    : super(
        retry: null,
        name: r'activityFeedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Activité filtrée par [query] : première page à l'ouverture, les
  /// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.

  ActivityFeedProvider call(ActivityQuery query) =>
      ActivityFeedProvider._(argument: query, from: this);

  @override
  String toString() => r'activityFeedProvider';
}

/// Activité filtrée par [query] : première page à l'ouverture, les
/// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.

abstract class _$ActivityFeed extends $AsyncNotifier<ActivityList> {
  late final _$args = ref.$arg as ActivityQuery;
  ActivityQuery get query => _$args;

  FutureOr<ActivityList> build(ActivityQuery query);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ActivityList>, ActivityList>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ActivityList>, ActivityList>,
              AsyncValue<ActivityList>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Nom du membre [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.

@ProviderFor(memberDisplayName)
final memberDisplayNameProvider = MemberDisplayNameFamily._();

/// Nom du membre [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.

final class MemberDisplayNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// Nom du membre [memberId] d'après le miroir local des membres
  /// (désactivés compris), null s'il est inconnu.
  MemberDisplayNameProvider._({
    required MemberDisplayNameFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'memberDisplayNameProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$memberDisplayNameHash();

  @override
  String toString() {
    return r'memberDisplayNameProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    final argument = this.argument as String;
    return memberDisplayName(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MemberDisplayNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$memberDisplayNameHash() => r'6757cf29dd4af2247edeafe347c2b866a9ced636';

/// Nom du membre [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.

final class MemberDisplayNameFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, String> {
  MemberDisplayNameFamily._()
    : super(
        retry: null,
        name: r'memberDisplayNameProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Nom du membre [memberId] d'après le miroir local des membres
  /// (désactivés compris), null s'il est inconnu.

  MemberDisplayNameProvider call(String memberId) =>
      MemberDisplayNameProvider._(argument: memberId, from: this);

  @override
  String toString() => r'memberDisplayNameProvider';
}
