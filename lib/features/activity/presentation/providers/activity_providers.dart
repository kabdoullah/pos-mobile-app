import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/activity_item.dart';
import '../../domain/entities/review_operation.dart';
import '../../../members/providers/members_di_providers.dart';
import '../../providers/activity_di_providers.dart';

part 'activity_providers.g.dart';

/// Liste chargée : opérations des pages lues, curseur de la suivante.
typedef ReviewList = ({List<ReviewOperation> items, String? nextCursor});

/// « Opérations à vérifier » : première page à l'ouverture, les suivantes
/// avec [loadMore].
@riverpod
class OperationsToReview extends _$OperationsToReview {
  bool _loadingMore = false;

  @override
  Future<ReviewList> build() async {
    final page = await ref
        .read(activityRepositoryProvider)
        .operationsToReview();
    return (items: page.items, nextCursor: page.nextCursor);
  }

  /// Ajoute la page suivante. Un échec laisse la liste telle quelle et
  /// remonte l'erreur à l'écran.
  Future<void> loadMore() async {
    final current = state.value;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(activityRepositoryProvider)
          .operationsToReview(cursor: cursor);
      if (!ref.mounted) return;
      state = AsyncData((
        items: [...current.items, ...page.items],
        nextCursor: page.nextCursor,
      ));
    } finally {
      _loadingMore = false;
    }
  }
}

/// Nombre d'opérations à vérifier pour le bandeau de « Équipe » : celles
/// de la première page, `more` s'il y en a d'autres. Null tant qu'il n'est
/// pas connu (chargement, hors ligne, erreur) : le bandeau se tait.
@riverpod
({int count, bool more})? operationsToReviewCount(Ref ref) {
  final list = ref.watch(operationsToReviewProvider).value;
  if (list == null) return null;
  return (count: list.items.length, more: list.nextCursor != null);
}

/// Activité chargée : lignes des pages lues, curseur de la suivante.
typedef ActivityList = ({List<ActivityItem> items, String? nextCursor});

/// Activité filtrée par [query] : première page à l'ouverture, les
/// suivantes avec [loadMore]. Un nouveau filtre est une autre instance.
@riverpod
class ActivityFeed extends _$ActivityFeed {
  bool _loadingMore = false;

  @override
  Future<ActivityList> build(ActivityQuery query) async {
    final page = await ref.read(activityRepositoryProvider).activity(query);
    return (items: page.items, nextCursor: page.nextCursor);
  }

  /// Ajoute la page suivante. Un échec laisse la liste telle quelle et
  /// remonte l'erreur à l'écran.
  Future<void> loadMore() async {
    final current = state.value;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(activityRepositoryProvider)
          .activity(query, cursor: cursor);
      if (!ref.mounted) return;
      state = AsyncData((
        items: [...current.items, ...page.items],
        nextCursor: page.nextCursor,
      ));
    } finally {
      _loadingMore = false;
    }
  }
}

/// Nom du membre [memberId] d'après le miroir local des membres
/// (désactivés compris), null s'il est inconnu.
@riverpod
Future<String?> memberDisplayName(Ref ref, String memberId) async =>
    (await ref.read(membersRepositoryProvider).findLocal(memberId))
        ?.displayName;
