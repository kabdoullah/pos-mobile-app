import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../../../core/network/api_models/category_dto.dart';
import '../../../../core/network/api_models/sale_return_dto.dart';
import '../../../../core/network/api_models/sync_changes_dto.dart';
import '../../../../core/network/api_models/sync_responses_dto.dart';
import '../network/auth_interceptor.dart';

part 'sync_remote_datasource.g.dart';

/// Data source distante pour les opérations de synchro.
@RestApi()
abstract class SyncRemoteDataSource {
  /// Crée une instance SyncRemoteDataSource.
  factory SyncRemoteDataSource(Dio dio, {String baseUrl}) =
      _SyncRemoteDataSource;

  /// Récupère les changements (produits et ventes) depuis un horodatage donné.
  /// Endpoint : GET /api/v1/sync/changes
  @GET('/api/v1/sync/changes')
  Future<SyncChangesDto> getChanges({
    @Query('since') String? since,
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// Envoie un lot de ventes au serveur (synchro par événements avec
  /// idempotence).
  /// Endpoint : POST /api/v1/sync/sales
  @Extra(deviceTokenExtra)
  @POST('/api/v1/sync/sales')
  Future<SalesSyncBatchResponseDto> pushSales(
    @Body() SalesSyncBatchRequestDto batch,
  );

  /// Envoie des retours clients (ADR-0010), après les ventes. Idempotent par
  /// UUID ; un refus métier est définitif (`rejected` + `error_code`).
  /// Endpoint : POST /api/v1/sync/returns
  @Extra(deviceTokenExtra)
  @POST('/api/v1/sync/returns')
  Future<ReturnsSyncBatchResponseDto> pushReturns(
    @Body() ReturnsSyncBatchRequestDto batch,
  );

  /// Envoie les événements de l'appareil (phase 9), après les ventes,
  /// retours et opérations de caisse. Idempotent par UUID ; un refus
  /// d'auteur est définitif (`rejected` + `error_code`).
  /// Endpoint : POST /api/v1/sync/activity
  @Extra(deviceTokenExtra)
  @POST('/api/v1/sync/activity')
  Future<ActivitySyncBatchResponseDto> pushActivity(
    @Body() ActivitySyncBatchRequestDto batch,
  );

  /// Envoie l'état d'une catégorie (synchro par état, ADR-0008). À appeler
  /// avant les produits : un produit dont la catégorie est inconnue du serveur
  /// est refusé.
  /// Endpoint : PUT /api/v1/sync/categories
  @PUT('/api/v1/sync/categories')
  Future<CategorySyncResponseDto> pushCategory(
    @Body() CategorySyncItemDto category,
  );

  /// Envoie le changement d'un seul produit au serveur (synchro par état).
  /// Endpoint : PUT /api/v1/sync/products
  @PUT('/api/v1/sync/products')
  Future<ProductSyncResponseDto> pushProduct(
    @Body() ProductSyncItemDto product,
  );
}
