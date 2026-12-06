// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DeviceDto _$DeviceDtoFromJson(Map<String, dynamic> json) => _DeviceDto(
  id: json['id'] as String,
  name: json['name'] as String,
  platform: json['platform'] as String,
  appBuild: (json['app_build'] as num).toInt(),
  enrolledAt: DateTime.parse(json['enrolled_at'] as String),
  isCurrent: json['is_current'] as bool,
  lastSeenAt: json['last_seen_at'] == null
      ? null
      : DateTime.parse(json['last_seen_at'] as String),
  revokedAt: json['revoked_at'] == null
      ? null
      : DateTime.parse(json['revoked_at'] as String),
  revokeReason: json['revoke_reason'] as String?,
);

Map<String, dynamic> _$DeviceDtoToJson(_DeviceDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'platform': instance.platform,
      'app_build': instance.appBuild,
      'enrolled_at': instance.enrolledAt.toIso8601String(),
      'is_current': instance.isCurrent,
      'last_seen_at': instance.lastSeenAt?.toIso8601String(),
      'revoked_at': instance.revokedAt?.toIso8601String(),
      'revoke_reason': instance.revokeReason,
    };

_StepUpRequestDto _$StepUpRequestDtoFromJson(Map<String, dynamic> json) =>
    _StepUpRequestDto(password: json['password'] as String);

Map<String, dynamic> _$StepUpRequestDtoToJson(_StepUpRequestDto instance) =>
    <String, dynamic>{'password': instance.password};

_StepUpResponseDto _$StepUpResponseDtoFromJson(Map<String, dynamic> json) =>
    _StepUpResponseDto(
      stepUpToken: json['step_up_token'] as String,
      expiresIn: (json['expires_in'] as num).toInt(),
    );

Map<String, dynamic> _$StepUpResponseDtoToJson(_StepUpResponseDto instance) =>
    <String, dynamic>{
      'step_up_token': instance.stepUpToken,
      'expires_in': instance.expiresIn,
    };
