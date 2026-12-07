import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/member_dtos.dart';

part 'members_remote_datasource.g.dart';

/// Membres de la boutique (propriétaire, phase 7a du backend). Toute
/// écriture exige un jeton d'authentification renforcée.
@RestApi()
abstract class MembersRemoteDataSource {
  /// Crée la data source.
  factory MembersRemoteDataSource(Dio dio, {String baseUrl}) =
      _MembersRemoteDataSource;

  /// Tous les membres, désactivés compris.
  @GET('/api/v1/members')
  Future<List<MemberSummaryDto>> listMembers();

  /// Ajoute un employé (gérant ou caissier).
  @POST('/api/v1/members')
  Future<MemberCreatedDto> createMember(
    @Body() MemberCreateDto body,
    @Header('X-Step-Up-Token') String stepUpToken,
  );

  /// Nouveau code d'activation ; efface le PIN de l'employé.
  @POST('/api/v1/members/{id}/pin/reset')
  Future<ActivationCodeDto> resetPin(
    @Path('id') String id,
    @Header('X-Step-Up-Token') String stepUpToken,
  );

  /// Renomme, change le rôle, désactive ou réactive.
  @PATCH('/api/v1/members/{id}')
  Future<MemberSummaryDto> updateMember(
    @Path('id') String id,
    @Body() MemberUpdateDto body,
    @Header('X-Step-Up-Token') String stepUpToken,
  );
}
