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

/// Nom de l'auteur [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.

@ProviderFor(reviewAuthorName)
final reviewAuthorNameProvider = ReviewAuthorNameFamily._();

/// Nom de l'auteur [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.

final class ReviewAuthorNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// Nom de l'auteur [memberId] d'après le miroir local des membres
  /// (désactivés compris), null s'il est inconnu.
  ReviewAuthorNameProvider._({
    required ReviewAuthorNameFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'reviewAuthorNameProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reviewAuthorNameHash();

  @override
  String toString() {
    return r'reviewAuthorNameProvider'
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
    return reviewAuthorName(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ReviewAuthorNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reviewAuthorNameHash() => r'0d6d31eddf88684a1720e966f360ea2d2034e040';

/// Nom de l'auteur [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.

final class ReviewAuthorNameFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, String> {
  ReviewAuthorNameFamily._()
    : super(
        retry: null,
        name: r'reviewAuthorNameProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Nom de l'auteur [memberId] d'après le miroir local des membres
  /// (désactivés compris), null s'il est inconnu.

  ReviewAuthorNameProvider call(String memberId) =>
      ReviewAuthorNameProvider._(argument: memberId, from: this);

  @override
  String toString() => r'reviewAuthorNameProvider';
}
