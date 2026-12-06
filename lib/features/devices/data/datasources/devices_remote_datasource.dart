import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/device_dto.dart';

part 'devices_remote_datasource.g.dart';

/// Appareils enregistrés de la boutique (phase 3 Business).
@RestApi()
abstract class DevicesRemoteDataSource {
  /// Crée la data source.
  factory DevicesRemoteDataSource(Dio dio, {String baseUrl}) =
      _DevicesRemoteDataSource;

  /// Appareils de la boutique, actifs d'abord (propriétaire).
  @GET('/api/v1/devices')
  Future<List<DeviceDto>> listDevices();

  /// Révoque un appareil, avec un jeton d'authentification renforcée.
  @POST('/api/v1/devices/{id}/revoke')
  Future<DeviceDto> revoke(
    @Path('id') String id,
    @Header('X-Step-Up-Token') String stepUpToken,
  );

  /// Retire l'appareil qui fait la requête (204).
  @POST('/api/v1/devices/me/unenroll')
  Future<void> unenrollThisDevice();

  /// Mot de passe du compte → jeton de 5 minutes.
  @POST('/api/v1/auth/step-up')
  Future<StepUpResponseDto> stepUp(@Body() StepUpRequestDto request);
}
