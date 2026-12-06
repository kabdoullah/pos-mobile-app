import 'package:freezed_annotation/freezed_annotation.dart';

part 'device_dto.freezed.dart';
part 'device_dto.g.dart';

/// Appareil enregistré (`GET /api/v1/devices`, `POST /devices/{id}/revoke`).
@freezed
sealed class DeviceDto with _$DeviceDto {
  /// Crée un [DeviceDto].
  const factory DeviceDto({
    required String id,
    required String name,
    required String platform,
    @JsonKey(name: 'app_build') required int appBuild,
    @JsonKey(name: 'enrolled_at') required DateTime enrolledAt,
    @JsonKey(name: 'is_current') required bool isCurrent,
    @JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,
    @JsonKey(name: 'revoked_at') DateTime? revokedAt,
    @JsonKey(name: 'revoke_reason') String? revokeReason,
  }) = _DeviceDto;

  factory DeviceDto.fromJson(Map<String, dynamic> json) =>
      _$DeviceDtoFromJson(json);
}

/// Authentification renforcée : `POST /api/v1/auth/step-up`.
@freezed
sealed class StepUpRequestDto with _$StepUpRequestDto {
  /// Crée un [StepUpRequestDto].
  const factory StepUpRequestDto({required String password}) =
      _StepUpRequestDto;

  factory StepUpRequestDto.fromJson(Map<String, dynamic> json) =>
      _$StepUpRequestDtoFromJson(json);
}

/// Jeton d'authentification renforcée et sa durée de validité (secondes).
@freezed
sealed class StepUpResponseDto with _$StepUpResponseDto {
  /// Crée un [StepUpResponseDto].
  const factory StepUpResponseDto({
    @JsonKey(name: 'step_up_token') required String stepUpToken,
    @JsonKey(name: 'expires_in') required int expiresIn,
  }) = _StepUpResponseDto;

  factory StepUpResponseDto.fromJson(Map<String, dynamic> json) =>
      _$StepUpResponseDtoFromJson(json);
}
