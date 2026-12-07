import 'package:freezed_annotation/freezed_annotation.dart';

part 'member_dtos.freezed.dart';
part 'member_dtos.g.dart';

/// Membre (`MemberSummary`) : liste du propriétaire et delta des appareils.
@freezed
sealed class MemberSummaryDto with _$MemberSummaryDto {
  /// Crée le DTO.
  const factory MemberSummaryDto({
    required String id,
    @JsonKey(name: 'display_name') required String displayName,
    required String role,
    @JsonKey(name: 'is_active') required bool isActive,
    @JsonKey(name: 'disabled_reason') String? disabledReason,
    @JsonKey(name: 'activated_at') String? activatedAt,
    @JsonKey(name: 'pin_set') required bool pinSet,
    @JsonKey(name: 'credential_version') required int credentialVersion,
  }) = _MemberSummaryDto;

  /// Lit le JSON du serveur.
  factory MemberSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$MemberSummaryDtoFromJson(json);
}

/// Réponse de `POST /members` : le membre et son code d'activation.
@freezed
sealed class MemberCreatedDto with _$MemberCreatedDto {
  /// Crée le DTO.
  const factory MemberCreatedDto({
    required MemberSummaryDto member,
    @JsonKey(name: 'activation_code') required String activationCode,
    @JsonKey(name: 'expires_at') required String expiresAt,
  }) = _MemberCreatedDto;

  /// Lit le JSON du serveur.
  factory MemberCreatedDto.fromJson(Map<String, dynamic> json) =>
      _$MemberCreatedDtoFromJson(json);
}

/// Réponse de `POST /members/{id}/pin/reset`.
@freezed
sealed class ActivationCodeDto with _$ActivationCodeDto {
  /// Crée le DTO.
  const factory ActivationCodeDto({
    @JsonKey(name: 'member_id') required String memberId,
    @JsonKey(name: 'activation_code') required String activationCode,
    @JsonKey(name: 'expires_at') required String expiresAt,
  }) = _ActivationCodeDto;

  /// Lit le JSON du serveur.
  factory ActivationCodeDto.fromJson(Map<String, dynamic> json) =>
      _$ActivationCodeDtoFromJson(json);
}

/// Corps de `POST /members`.
@freezed
sealed class MemberCreateDto with _$MemberCreateDto {
  /// Crée le corps.
  const factory MemberCreateDto({
    @JsonKey(name: 'display_name') required String displayName,
    required String role,
  }) = _MemberCreateDto;

  /// Lit le JSON (tests).
  factory MemberCreateDto.fromJson(Map<String, dynamic> json) =>
      _$MemberCreateDtoFromJson(json);
}

/// Corps de `PATCH /members/{id}` : champs absents inchangés.
@freezed
sealed class MemberUpdateDto with _$MemberUpdateDto {
  /// Crée le corps.
  const factory MemberUpdateDto({
    @JsonKey(name: 'display_name', includeIfNull: false) String? displayName,
    @JsonKey(includeIfNull: false) String? role,
    @JsonKey(name: 'is_active', includeIfNull: false) bool? isActive,
  }) = _MemberUpdateDto;

  /// Lit le JSON (tests).
  factory MemberUpdateDto.fromJson(Map<String, dynamic> json) =>
      _$MemberUpdateDtoFromJson(json);
}
