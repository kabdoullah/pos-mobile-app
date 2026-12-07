import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../domain/entities/activity_item.dart';
import '../domain/entities/review_operation.dart';
import '../domain/repositories/activity_repository.dart';
import 'activity_remote_datasource.dart';

/// Implémentation de [ActivityRepository] par l'API.
class ActivityRepositoryImpl implements ActivityRepository {
  /// Crée le dépôt.
  ActivityRepositoryImpl({required ActivityRemoteDataSource remote})
    : _remote = remote;

  final ActivityRemoteDataSource _remote;

  @override
  Future<ReviewPage> operationsToReview({
    String? cursor,
    int limit = 50,
  }) async {
    final page = await _call(
      () => _remote.operationsToReview(limit, cursor: cursor),
    );
    return ReviewPage(
      items: [
        for (final dto in page.items)
          if (ReviewOperationKind.fromKey(dto.kind) case final kind?)
            ReviewOperation(
              kind: kind,
              id: dto.id,
              memberId: dto.memberId,
              createdAt: dto.createdAt.toUtc(),
              receivedAt: dto.receivedAt.toUtc(),
              amount: switch (dto.amount) {
                final amount? => Decimal.parse(amount),
                null => null,
              },
            ),
      ],
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<ActivityFeedPage> activity(
    ActivityQuery query, {
    String? cursor,
    int limit = 50,
  }) async {
    final page = await _call(
      () => _remote.activity(
        limit,
        from: query.from.toUtc().toIso8601String(),
        to: query.to.toUtc().toIso8601String(),
        memberId: query.memberId,
        kinds: query.kinds.isEmpty
            ? null
            : [for (final kind in query.kinds) kind.key],
        cursor: cursor,
      ),
    );
    return ActivityFeedPage(
      items: [
        for (final dto in page.items)
          if (ActivityKind.fromKey(dto.kind) case final kind?)
            ActivityItem(
              kind: kind,
              eventType: dto.eventType,
              id: dto.id,
              memberId: dto.memberId,
              targetMemberId: dto.targetMemberId,
              at: dto.at.toUtc(),
              clientAt: dto.clientAt?.toUtc(),
              amount: switch (dto.amount) {
                final amount? => Decimal.parse(amount),
                null => null,
              },
              toReview: dto.attributionStatus == 'offline_window',
              details: dto.details,
            ),
      ],
      nextCursor: page.nextCursor,
    );
  }

  /// Appel au serveur ; une erreur devient une exception typée.
  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      // Exception déjà convertie par un intercepteur : la garder telle quelle.
      final wrapped = e.error;
      if (wrapped is NetworkException) throw wrapped;
      throw parseException(e);
    }
  }
}
