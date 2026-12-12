import '../entities/review_operation.dart';

/// Journal d'activité de la boutique, lu sur le serveur (en ligne).
abstract interface class ActivityRepository {
  /// Opérations à vérifier, par pages de [limit], à partir de [cursor]
  /// (null : la plus récente). Permission `activity.view`.
  Future<ReviewPage> operationsToReview({String? cursor, int limit = 50});
}
