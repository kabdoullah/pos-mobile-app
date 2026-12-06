import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_models.freezed.dart';
part 'auth_models.g.dart';

/// Payload de requête pour l'inscription.
@freezed
sealed class RegisterRequestDto with _$RegisterRequestDto {
  /// Crée un RegisterRequestDto.
  const factory RegisterRequestDto({
    @JsonKey(name: 'phone_number') required String phoneNumber,
    required String password,
    required String email,
  }) = _RegisterRequestDto;

  factory RegisterRequestDto.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestDtoFromJson(json);
}

/// Réponse après une inscription réussie.
@freezed
sealed class RegisterResponseDto with _$RegisterResponseDto {
  /// Crée un RegisterResponseDto.
  const factory RegisterResponseDto({
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'phone_number') required String phoneNumber,
    required String message,
  }) = _RegisterResponseDto;

  factory RegisterResponseDto.fromJson(Map<String, dynamic> json) =>
      _$RegisterResponseDtoFromJson(json);
}

/// Payload de requête pour la connexion.
@freezed
sealed class LoginRequestDto with _$LoginRequestDto {
  /// Crée un LoginRequestDto.
  const factory LoginRequestDto({
    @JsonKey(name: 'phone_number') required String phoneNumber,
    required String password,

    /// Objet `device` (voir `DeviceDescriptor.toJson`) : enregistre cette
    /// installation comme appareil de la boutique. Absent, le serveur répond
    /// avec une session historique (refresh token).
    @JsonKey(includeIfNull: false) Map<String, Object>? device,
  }) = _LoginRequestDto;

  factory LoginRequestDto.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestDtoFromJson(json);
}

/// Réponse de connexion : access token, puis soit le secret d'un appareil
/// enregistré (`device_id`, `device_refresh`), soit un refresh token
/// historique.
@freezed
sealed class TokenResponseDto with _$TokenResponseDto {
  /// Crée un TokenResponseDto.
  const factory TokenResponseDto({
    @JsonKey(name: 'access_token') required String accessToken,
    @JsonKey(name: 'token_type') required String tokenType,
    @JsonKey(name: 'expires_in') required int expiresIn,
    @JsonKey(name: 'refresh_token') String? refreshToken,
    @JsonKey(name: 'device_id') String? deviceId,
    @JsonKey(name: 'device_refresh') String? deviceRefresh,
  }) = _TokenResponseDto;

  factory TokenResponseDto.fromJson(Map<String, dynamic> json) =>
      _$TokenResponseDtoFromJson(json);
}

/// Payload de requête pour une demande de réinitialisation du mot de passe.
@freezed
sealed class ForgotPasswordRequestDto with _$ForgotPasswordRequestDto {
  /// Crée un ForgotPasswordRequestDto.
  const factory ForgotPasswordRequestDto({required String email}) =
      _ForgotPasswordRequestDto;

  factory ForgotPasswordRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ForgotPasswordRequestDtoFromJson(json);
}

/// Payload de requête pour confirmer la réinitialisation du mot de passe.
@freezed
sealed class ResetPasswordRequestDto with _$ResetPasswordRequestDto {
  /// Crée un ResetPasswordRequestDto.
  const factory ResetPasswordRequestDto({
    required String token,
    @JsonKey(name: 'new_password') required String newPassword,
  }) = _ResetPasswordRequestDto;

  factory ResetPasswordRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ResetPasswordRequestDtoFromJson(json);
}

/// Profil de l'utilisateur connecté (GET/PATCH /api/v1/users/me).
@freezed
sealed class UserMeDto with _$UserMeDto {
  /// Crée un [UserMeDto].
  const factory UserMeDto({
    required String id,
    @JsonKey(name: 'phone_number') required String phoneNumber,
    String? email,
    @JsonKey(name: 'display_name') String? displayName,
    @JsonKey(name: 'email_verified_at') DateTime? emailVerifiedAt,
  }) = _UserMeDto;

  factory UserMeDto.fromJson(Map<String, dynamic> json) =>
      _$UserMeDtoFromJson(json);
}

/// Coordonnées du support (`GET /api/v1/support`, public).
@freezed
sealed class SupportContactDto with _$SupportContactDto {
  /// Crée un [SupportContactDto].
  const factory SupportContactDto({
    @JsonKey(name: 'support_contact') String? supportContact,
    @JsonKey(name: 'support_whatsapp') String? supportWhatsApp,
  }) = _SupportContactDto;

  factory SupportContactDto.fromJson(Map<String, dynamic> json) =>
      _$SupportContactDtoFromJson(json);
}

/// Mise à jour du profil ; `display_name` null ou vide = retiré du reçu.
@freezed
sealed class UserMeUpdateDto with _$UserMeUpdateDto {
  /// Crée un [UserMeUpdateDto].
  const factory UserMeUpdateDto({
    @JsonKey(name: 'display_name') String? displayName,
  }) = _UserMeUpdateDto;

  factory UserMeUpdateDto.fromJson(Map<String, dynamic> json) =>
      _$UserMeUpdateDtoFromJson(json);
}

/// Ajout ou correction de l'email du compte ; le mot de passe est revérifié.
@freezed
sealed class UpdateEmailRequestDto with _$UpdateEmailRequestDto {
  /// Crée un [UpdateEmailRequestDto].
  const factory UpdateEmailRequestDto({
    required String email,
    required String password,
  }) = _UpdateEmailRequestDto;

  factory UpdateEmailRequestDto.fromJson(Map<String, dynamic> json) =>
      _$UpdateEmailRequestDtoFromJson(json);
}

/// Suppression du compte (ADR-0011) : le mot de passe est revérifié.
@freezed
sealed class DeleteAccountRequestDto with _$DeleteAccountRequestDto {
  /// Crée un [DeleteAccountRequestDto].
  const factory DeleteAccountRequestDto({required String password}) =
      _DeleteAccountRequestDto;

  factory DeleteAccountRequestDto.fromJson(Map<String, dynamic> json) =>
      _$DeleteAccountRequestDtoFromJson(json);
}
