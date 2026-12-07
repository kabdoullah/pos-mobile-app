// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MemberSummaryDto _$MemberSummaryDtoFromJson(Map<String, dynamic> json) =>
    _MemberSummaryDto(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      role: json['role'] as String,
      isActive: json['is_active'] as bool,
      disabledReason: json['disabled_reason'] as String?,
      activatedAt: json['activated_at'] as String?,
      pinSet: json['pin_set'] as bool,
      credentialVersion: (json['credential_version'] as num).toInt(),
    );

Map<String, dynamic> _$MemberSummaryDtoToJson(_MemberSummaryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'display_name': instance.displayName,
      'role': instance.role,
      'is_active': instance.isActive,
      'disabled_reason': instance.disabledReason,
      'activated_at': instance.activatedAt,
      'pin_set': instance.pinSet,
      'credential_version': instance.credentialVersion,
    };

_MemberCreatedDto _$MemberCreatedDtoFromJson(Map<String, dynamic> json) =>
    _MemberCreatedDto(
      member: MemberSummaryDto.fromJson(json['member'] as Map<String, dynamic>),
      activationCode: json['activation_code'] as String,
      expiresAt: json['expires_at'] as String,
    );

Map<String, dynamic> _$MemberCreatedDtoToJson(_MemberCreatedDto instance) =>
    <String, dynamic>{
      'member': instance.member,
      'activation_code': instance.activationCode,
      'expires_at': instance.expiresAt,
    };

_ActivationCodeDto _$ActivationCodeDtoFromJson(Map<String, dynamic> json) =>
    _ActivationCodeDto(
      memberId: json['member_id'] as String,
      activationCode: json['activation_code'] as String,
      expiresAt: json['expires_at'] as String,
    );

Map<String, dynamic> _$ActivationCodeDtoToJson(_ActivationCodeDto instance) =>
    <String, dynamic>{
      'member_id': instance.memberId,
      'activation_code': instance.activationCode,
      'expires_at': instance.expiresAt,
    };

_MemberCreateDto _$MemberCreateDtoFromJson(Map<String, dynamic> json) =>
    _MemberCreateDto(
      displayName: json['display_name'] as String,
      role: json['role'] as String,
    );

Map<String, dynamic> _$MemberCreateDtoToJson(_MemberCreateDto instance) =>
    <String, dynamic>{
      'display_name': instance.displayName,
      'role': instance.role,
    };

_MemberUpdateDto _$MemberUpdateDtoFromJson(Map<String, dynamic> json) =>
    _MemberUpdateDto(
      displayName: json['display_name'] as String?,
      role: json['role'] as String?,
      isActive: json['is_active'] as bool?,
    );

Map<String, dynamic> _$MemberUpdateDtoToJson(_MemberUpdateDto instance) =>
    <String, dynamic>{
      'display_name': ?instance.displayName,
      'role': ?instance.role,
      'is_active': ?instance.isActive,
    };
