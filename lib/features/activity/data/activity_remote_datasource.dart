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

/// Ligne de `GET /activity`, telle que l'envoie le serveur.
class ActivityItemDto {
  /// Crée le DTO.
  const ActivityItemDto({
    required this.kind,
    required this.id,
    required this.at,
    this.eventType,
    this.memberId,
    this.targetMemberId,
    this.clientAt,
    this.attributionStatus,
    this.amount,
    this.details = const {},
  });

  /// Lit le JSON du serveur.
  factory ActivityItemDto.fromJson(Map<String, dynamic> json) =>
      ActivityItemDto(
        kind: json['kind'] as String,
        eventType: json['event_type'] as String?,
        id: json['id'] as String,
        memberId: json['member_id'] as String?,
        targetMemberId: json['target_member_id'] as String?,
        at: DateTime.parse(json['at'] as String),
        clientAt: switch (json['client_at']) {
          final String value => DateTime.parse(value),
          _ => null,
        },
        attributionStatus: json['attribution_status'] as String?,
        amount: json['amount'] as String?,
        details: switch (json['details']) {
          final Map<String, dynamic> value => value,
          _ => const {},
        },
      );

  /// `sale`, `return`, `cash_movement`, `cash_open`, `cash_close`,
  /// `stock_adjustment`, `event`.
  final String kind;

  /// Type d'un événement.
  final String? eventType;

  /// Identifiant.
  final String id;

  /// Auteur.
  final String? memberId;

  /// Membre visé.
  final String? targetMemberId;

  /// Heure du serveur.
  final DateTime at;

  /// Heure du téléphone.
  final DateTime? clientAt;

  /// `offline_window`, ou autre statut d'attribution.
  final String? attributionStatus;

  /// Montant en chaîne décimale.
  final String? amount;

  /// Détail propre à la nature.
  final Map<String, dynamic> details;
}

/// Page de `GET /activity`.
class ActivityPageDto {
  /// Crée le DTO.
  const ActivityPageDto({required this.items, this.nextCursor});

  /// Lit le JSON du serveur.
  factory ActivityPageDto.fromJson(Map<String, dynamic> json) =>
      ActivityPageDto(
        items: [
          for (final item in json['items'] as List<dynamic>? ?? const [])
            ActivityItemDto.fromJson(item as Map<String, dynamic>),
        ],
        nextCursor: (json['has_more'] as bool? ?? false)
            ? json['next_cursor'] as String?
            : null,
      );

  /// Lignes de la page.
  final List<ActivityItemDto> items;

  /// Curseur de la page suivante.
  final String? nextCursor;
}

/// Journal d'activité (backend, phases 6b et 9).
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

  /// Activité de la boutique, de la plus récente à la plus ancienne
  /// (`activity.view` et formule Business). [from] inclus, [to] exclu, en
  /// ISO 8601 ; [kinds] répété en `kind=…`.
  @GET('/api/v1/activity')
  Future<ActivityPageDto> activity(
    @Query('limit') int limit, {
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('member_id') String? memberId,
    @Query('kind') List<String>? kinds,
    @Query('cursor') String? cursor,
  });
}
