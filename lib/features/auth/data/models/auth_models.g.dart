// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RegisterRequestDto _$RegisterRequestDtoFromJson(Map<String, dynamic> json) =>
    _RegisterRequestDto(
      phoneNumber: json['phone_number'] as String,
      password: json['password'] as String,
      email: json['email'] as String,
    );

Map<String, dynamic> _$RegisterRequestDtoToJson(_RegisterRequestDto instance) =>
    <String, dynamic>{
      'phone_number': instance.phoneNumber,
      'password': instance.password,
      'email': instance.email,
    };

_RegisterResponseDto _$RegisterResponseDtoFromJson(Map<String, dynamic> json) =>
    _RegisterResponseDto(
      userId: json['user_id'] as String,
      phoneNumber: json['phone_number'] as String,
      message: json['message'] as String,
    );

Map<String, dynamic> _$RegisterResponseDtoToJson(
  _RegisterResponseDto instance,
) => <String, dynamic>{
  'user_id': instance.userId,
  'phone_number': instance.phoneNumber,
  'message': instance.message,
};

_LoginRequestDto _$LoginRequestDtoFromJson(Map<String, dynamic> json) =>
    _LoginRequestDto(
      phoneNumber: json['phone_number'] as String,
      password: json['password'] as String,
      device: (json['device'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as Object),
      ),
    );

Map<String, dynamic> _$LoginRequestDtoToJson(_LoginRequestDto instance) =>
    <String, dynamic>{
      'phone_number': instance.phoneNumber,
      'password': instance.password,
      'device': ?instance.device,
    };

_TokenResponseDto _$TokenResponseDtoFromJson(Map<String, dynamic> json) =>
    _TokenResponseDto(
      accessToken: json['access_token'] as String,
      tokenType: json['token_type'] as String,
      expiresIn: (json['expires_in'] as num).toInt(),
      refreshToken: json['refresh_token'] as String?,
      deviceId: json['device_id'] as String?,
      deviceRefresh: json['device_refresh'] as String?,
      firstPinToken: json['first_pin_token'] as String?,
    );

Map<String, dynamic> _$TokenResponseDtoToJson(_TokenResponseDto instance) =>
    <String, dynamic>{
      'access_token': instance.accessToken,
      'token_type': instance.tokenType,
      'expires_in': instance.expiresIn,
      'refresh_token': instance.refreshToken,
      'device_id': instance.deviceId,
      'device_refresh': instance.deviceRefresh,
      'first_pin_token': instance.firstPinToken,
    };

_MemberDto _$MemberDtoFromJson(Map<String, dynamic> json) => _MemberDto(
  id: json['id'] as String,
  displayName: json['display_name'] as String,
  role: json['role'] as String,
  credentialVersion: (json['credential_version'] as num).toInt(),
  pinSet: json['pin_set'] as bool,
  permissions:
      (json['permissions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
);

Map<String, dynamic> _$MemberDtoToJson(_MemberDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'display_name': instance.displayName,
      'role': instance.role,
      'credential_version': instance.credentialVersion,
      'pin_set': instance.pinSet,
      'permissions': instance.permissions,
    };

_OperatorTokenDto _$OperatorTokenDtoFromJson(Map<String, dynamic> json) =>
    _OperatorTokenDto(
      accessToken: json['access_token'] as String,
      member: MemberDto.fromJson(json['member'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$OperatorTokenDtoToJson(_OperatorTokenDto instance) =>
    <String, dynamic>{
      'access_token': instance.accessToken,
      'member': instance.member,
    };

_OperatorLoginRequestDto _$OperatorLoginRequestDtoFromJson(
  Map<String, dynamic> json,
) => _OperatorLoginRequestDto(
  memberId: json['member_id'] as String,
  pin: json['pin'] as String,
);

Map<String, dynamic> _$OperatorLoginRequestDtoToJson(
  _OperatorLoginRequestDto instance,
) => <String, dynamic>{'member_id': instance.memberId, 'pin': instance.pin};

_ActivateRequestDto _$ActivateRequestDtoFromJson(Map<String, dynamic> json) =>
    _ActivateRequestDto(
      memberId: json['member_id'] as String,
      activationCode: json['activation_code'] as String,
      pin: json['pin'] as String,
    );

Map<String, dynamic> _$ActivateRequestDtoToJson(_ActivateRequestDto instance) =>
    <String, dynamic>{
      'member_id': instance.memberId,
      'activation_code': instance.activationCode,
      'pin': instance.pin,
    };

_PinInitializeRequestDto _$PinInitializeRequestDtoFromJson(
  Map<String, dynamic> json,
) => _PinInitializeRequestDto(pin: json['pin'] as String);

Map<String, dynamic> _$PinInitializeRequestDtoToJson(
  _PinInitializeRequestDto instance,
) => <String, dynamic>{'pin': instance.pin};

_PinChangeRequestDto _$PinChangeRequestDtoFromJson(Map<String, dynamic> json) =>
    _PinChangeRequestDto(
      newPin: json['new_pin'] as String,
      currentPin: json['current_pin'] as String?,
    );

Map<String, dynamic> _$PinChangeRequestDtoToJson(
  _PinChangeRequestDto instance,
) => <String, dynamic>{
  'new_pin': instance.newPin,
  'current_pin': ?instance.currentPin,
};

_ForgotPasswordRequestDto _$ForgotPasswordRequestDtoFromJson(
  Map<String, dynamic> json,
) => _ForgotPasswordRequestDto(email: json['email'] as String);

Map<String, dynamic> _$ForgotPasswordRequestDtoToJson(
  _ForgotPasswordRequestDto instance,
) => <String, dynamic>{'email': instance.email};

_ResetPasswordRequestDto _$ResetPasswordRequestDtoFromJson(
  Map<String, dynamic> json,
) => _ResetPasswordRequestDto(
  token: json['token'] as String,
  newPassword: json['new_password'] as String,
);

Map<String, dynamic> _$ResetPasswordRequestDtoToJson(
  _ResetPasswordRequestDto instance,
) => <String, dynamic>{
  'token': instance.token,
  'new_password': instance.newPassword,
};

_UserMeDto _$UserMeDtoFromJson(Map<String, dynamic> json) => _UserMeDto(
  id: json['id'] as String,
  phoneNumber: json['phone_number'] as String,
  email: json['email'] as String?,
  displayName: json['display_name'] as String?,
  emailVerifiedAt: json['email_verified_at'] == null
      ? null
      : DateTime.parse(json['email_verified_at'] as String),
);

Map<String, dynamic> _$UserMeDtoToJson(_UserMeDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'phone_number': instance.phoneNumber,
      'email': instance.email,
      'display_name': instance.displayName,
      'email_verified_at': instance.emailVerifiedAt?.toIso8601String(),
    };

_SupportContactDto _$SupportContactDtoFromJson(Map<String, dynamic> json) =>
    _SupportContactDto(
      supportContact: json['support_contact'] as String?,
      supportWhatsApp: json['support_whatsapp'] as String?,
    );

Map<String, dynamic> _$SupportContactDtoToJson(_SupportContactDto instance) =>
    <String, dynamic>{
      'support_contact': instance.supportContact,
      'support_whatsapp': instance.supportWhatsApp,
    };

_UserMeUpdateDto _$UserMeUpdateDtoFromJson(Map<String, dynamic> json) =>
    _UserMeUpdateDto(displayName: json['display_name'] as String?);

Map<String, dynamic> _$UserMeUpdateDtoToJson(_UserMeUpdateDto instance) =>
    <String, dynamic>{'display_name': instance.displayName};

_UpdateEmailRequestDto _$UpdateEmailRequestDtoFromJson(
  Map<String, dynamic> json,
) => _UpdateEmailRequestDto(
  email: json['email'] as String,
  password: json['password'] as String,
);

Map<String, dynamic> _$UpdateEmailRequestDtoToJson(
  _UpdateEmailRequestDto instance,
) => <String, dynamic>{'email': instance.email, 'password': instance.password};

_DeleteAccountRequestDto _$DeleteAccountRequestDtoFromJson(
  Map<String, dynamic> json,
) => _DeleteAccountRequestDto(password: json['password'] as String);

Map<String, dynamic> _$DeleteAccountRequestDtoToJson(
  _DeleteAccountRequestDto instance,
) => <String, dynamic>{'password': instance.password};
