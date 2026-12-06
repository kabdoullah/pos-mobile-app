import 'package:clock/clock.dart';
import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/device.dart';
import '../../domain/repositories/device_repository.dart';
import '../datasources/devices_remote_datasource.dart';
import '../models/device_dto.dart';

/// Implémentation de [DeviceRepository] par l'API.
class DeviceRepositoryImpl implements DeviceRepository {
  /// Crée le dépôt.
  DeviceRepositoryImpl({required DevicesRemoteDataSource remote})
    : _remote = remote;

  final DevicesRemoteDataSource _remote;

  @override
  Future<List<Device>> listDevices() =>
      _guard(() async => (await _remote.listDevices()).map(_toDomain).toList());

  @override
  Future<StepUpToken> stepUp(String password) => _guard(() async {
    final dto = await _remote.stepUp(StepUpRequestDto(password: password));
    return StepUpToken(
      value: dto.stepUpToken,
      expiresAt: clock.now().add(Duration(seconds: dto.expiresIn)),
    );
  });

  @override
  Future<Device> revoke(String deviceId, {required String stepUpToken}) =>
      _guard(
        () async => _toDomain(await _remote.revoke(deviceId, stepUpToken)),
      );

  @override
  Future<void> unenrollThisDevice() => _guard(_remote.unenrollThisDevice);

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      // Exception déjà convertie par un intercepteur (renouvellement refusé,
      // appareil révoqué) : la garder telle quelle.
      final wrapped = e.error;
      if (wrapped is NetworkException) throw wrapped;
      throw parseException(e);
    }
  }

  static Device _toDomain(DeviceDto dto) => Device(
    id: dto.id,
    name: dto.name,
    platform: dto.platform,
    appBuild: dto.appBuild,
    enrolledAt: dto.enrolledAt,
    isCurrent: dto.isCurrent,
    lastSeenAt: dto.lastSeenAt,
    revokedAt: dto.revokedAt,
    revokeReason: switch (dto.revokeReason) {
      final key? => DeviceRevokeReason.fromKey(key),
      null => null,
    },
  );
}
