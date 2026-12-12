import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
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
    final ReviewPageDto page;
    try {
      page = await _remote.operationsToReview(limit, cursor: cursor);
    } on DioException catch (e) {
      // Exception déjà convertie par un intercepteur : la garder telle quelle.
      final wrapped = e.error;
      if (wrapped is NetworkException) throw wrapped;
      throw parseException(e);
    }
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
}
