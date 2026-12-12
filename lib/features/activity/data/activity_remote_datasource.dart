import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'activity_remote_datasource.g.dart';

/// Opération à vérifier, telle que l'envoie le serveur.
class ReviewOperationDto {
  /// Crée le DTO.
  const ReviewOperationDto({
    required this.kind,
    required this.id,
    required this.createdAt,
    required this.receivedAt,
    this.memberId,
    this.amount,
  });

  /// Lit le JSON du serveur.
  factory ReviewOperationDto.fromJson(Map<String, dynamic> json) =>
      ReviewOperationDto(
        kind: json['kind'] as String,
        id: json['id'] as String,
        memberId: json['member_id'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        receivedAt: DateTime.parse(json['received_at'] as String),
        amount: json['amount'] as String?,
      );

  /// `sale`, `return`, `cash_movement`, `cash_open`, `cash_close`.
  final String kind;

  /// Identifiant (de la session pour l'ouverture et la clôture).
  final String id;

  /// Auteur.
  final String? memberId;

  /// Heure du téléphone.
  final DateTime createdAt;

  /// Heure de réception par le serveur.
  final DateTime receivedAt;

  /// Montant en chaîne décimale.
  final String? amount;
}

/// Page de `GET /operations/to-review`.
class ReviewPageDto {
  /// Crée le DTO.
  const ReviewPageDto({required this.items, this.nextCursor});

  /// Lit le JSON du serveur.
  factory ReviewPageDto.fromJson(Map<String, dynamic> json) => ReviewPageDto(
    items: [
      for (final item in json['items'] as List<dynamic>? ?? const [])
        ReviewOperationDto.fromJson(item as Map<String, dynamic>),
    ],
    // `has_more` à faux : pas de page suivante, même avec un curseur.
    nextCursor: (json['has_more'] as bool? ?? false)
        ? json['next_cursor'] as String?
        : null,
  );

  /// Opérations de la page.
  final List<ReviewOperationDto> items;

  /// Curseur de la page suivante.
  final String? nextCursor;
}

/// Journal d'activité (backend, phase 6b).
@RestApi()
abstract class ActivityRemoteDataSource {
  /// Crée la data source.
  factory ActivityRemoteDataSource(Dio dio, {String baseUrl}) =
      _ActivityRemoteDataSource;

  /// Opérations à vérifier, de la plus récemment reçue à la plus ancienne.
  @GET('/api/v1/operations/to-review')
  Future<ReviewPageDto> operationsToReview(
    @Query('limit') int limit, {
    @Query('cursor') String? cursor,
  });
}
