// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MemberSummaryDto {

 String get id;@JsonKey(name: 'display_name') String get displayName; String get role;@JsonKey(name: 'is_active') bool get isActive;@JsonKey(name: 'disabled_reason') String? get disabledReason;@JsonKey(name: 'activated_at') String? get activatedAt;@JsonKey(name: 'pin_set') bool get pinSet;@JsonKey(name: 'credential_version') int get credentialVersion;
/// Create a copy of MemberSummaryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberSummaryDtoCopyWith<MemberSummaryDto> get copyWith => _$MemberSummaryDtoCopyWithImpl<MemberSummaryDto>(this as MemberSummaryDto, _$identity);

  /// Serializes this MemberSummaryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberSummaryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.disabledReason, disabledReason) || other.disabledReason == disabledReason)&&(identical(other.activatedAt, activatedAt) || other.activatedAt == activatedAt)&&(identical(other.pinSet, pinSet) || other.pinSet == pinSet)&&(identical(other.credentialVersion, credentialVersion) || other.credentialVersion == credentialVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,displayName,role,isActive,disabledReason,activatedAt,pinSet,credentialVersion);

@override
String toString() {
  return 'MemberSummaryDto(id: $id, displayName: $displayName, role: $role, isActive: $isActive, disabledReason: $disabledReason, activatedAt: $activatedAt, pinSet: $pinSet, credentialVersion: $credentialVersion)';
}


}

/// @nodoc
abstract mixin class $MemberSummaryDtoCopyWith<$Res>  {
  factory $MemberSummaryDtoCopyWith(MemberSummaryDto value, $Res Function(MemberSummaryDto) _then) = _$MemberSummaryDtoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'display_name') String displayName, String role,@JsonKey(name: 'is_active') bool isActive,@JsonKey(name: 'disabled_reason') String? disabledReason,@JsonKey(name: 'activated_at') String? activatedAt,@JsonKey(name: 'pin_set') bool pinSet,@JsonKey(name: 'credential_version') int credentialVersion
});




}
/// @nodoc
class _$MemberSummaryDtoCopyWithImpl<$Res>
    implements $MemberSummaryDtoCopyWith<$Res> {
  _$MemberSummaryDtoCopyWithImpl(this._self, this._then);

  final MemberSummaryDto _self;
  final $Res Function(MemberSummaryDto) _then;

/// Create a copy of MemberSummaryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? displayName = null,Object? role = null,Object? isActive = null,Object? disabledReason = freezed,Object? activatedAt = freezed,Object? pinSet = null,Object? credentialVersion = null,}) {
  return _then(MemberSummaryDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,disabledReason: freezed == disabledReason ? _self.disabledReason : disabledReason // ignore: cast_nullable_to_non_nullable
as String?,activatedAt: freezed == activatedAt ? _self.activatedAt : activatedAt // ignore: cast_nullable_to_non_nullable
as String?,pinSet: null == pinSet ? _self.pinSet : pinSet // ignore: cast_nullable_to_non_nullable
as bool,credentialVersion: null == credentialVersion ? _self.credentialVersion : credentialVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberSummaryDto].
extension MemberSummaryDtoPatterns on MemberSummaryDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberSummaryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberSummaryDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberSummaryDto value)  $default,){
final _that = this;
switch (_that) {
case _MemberSummaryDto():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberSummaryDto value)?  $default,){
final _that = this;
switch (_that) {
case _MemberSummaryDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'display_name')  String displayName,  String role, @JsonKey(name: 'is_active')  bool isActive, @JsonKey(name: 'disabled_reason')  String? disabledReason, @JsonKey(name: 'activated_at')  String? activatedAt, @JsonKey(name: 'pin_set')  bool pinSet, @JsonKey(name: 'credential_version')  int credentialVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberSummaryDto() when $default != null:
return $default(_that.id,_that.displayName,_that.role,_that.isActive,_that.disabledReason,_that.activatedAt,_that.pinSet,_that.credentialVersion);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'display_name')  String displayName,  String role, @JsonKey(name: 'is_active')  bool isActive, @JsonKey(name: 'disabled_reason')  String? disabledReason, @JsonKey(name: 'activated_at')  String? activatedAt, @JsonKey(name: 'pin_set')  bool pinSet, @JsonKey(name: 'credential_version')  int credentialVersion)  $default,) {final _that = this;
switch (_that) {
case _MemberSummaryDto():
return $default(_that.id,_that.displayName,_that.role,_that.isActive,_that.disabledReason,_that.activatedAt,_that.pinSet,_that.credentialVersion);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'display_name')  String displayName,  String role, @JsonKey(name: 'is_active')  bool isActive, @JsonKey(name: 'disabled_reason')  String? disabledReason, @JsonKey(name: 'activated_at')  String? activatedAt, @JsonKey(name: 'pin_set')  bool pinSet, @JsonKey(name: 'credential_version')  int credentialVersion)?  $default,) {final _that = this;
switch (_that) {
case _MemberSummaryDto() when $default != null:
return $default(_that.id,_that.displayName,_that.role,_that.isActive,_that.disabledReason,_that.activatedAt,_that.pinSet,_that.credentialVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MemberSummaryDto implements MemberSummaryDto {
  const _MemberSummaryDto({required this.id, @JsonKey(name: 'display_name') required this.displayName, required this.role, @JsonKey(name: 'is_active') required this.isActive, @JsonKey(name: 'disabled_reason') this.disabledReason, @JsonKey(name: 'activated_at') this.activatedAt, @JsonKey(name: 'pin_set') required this.pinSet, @JsonKey(name: 'credential_version') required this.credentialVersion});
  factory _MemberSummaryDto.fromJson(Map<String, dynamic> json) => _$MemberSummaryDtoFromJson(json);

@override final  String id;
@override@JsonKey(name: 'display_name') final  String displayName;
@override final  String role;
@override@JsonKey(name: 'is_active') final  bool isActive;
@override@JsonKey(name: 'disabled_reason') final  String? disabledReason;
@override@JsonKey(name: 'activated_at') final  String? activatedAt;
@override@JsonKey(name: 'pin_set') final  bool pinSet;
@override@JsonKey(name: 'credential_version') final  int credentialVersion;

/// Create a copy of MemberSummaryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberSummaryDtoCopyWith<_MemberSummaryDto> get copyWith => __$MemberSummaryDtoCopyWithImpl<_MemberSummaryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MemberSummaryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberSummaryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.disabledReason, disabledReason) || other.disabledReason == disabledReason)&&(identical(other.activatedAt, activatedAt) || other.activatedAt == activatedAt)&&(identical(other.pinSet, pinSet) || other.pinSet == pinSet)&&(identical(other.credentialVersion, credentialVersion) || other.credentialVersion == credentialVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,displayName,role,isActive,disabledReason,activatedAt,pinSet,credentialVersion);

@override
String toString() {
  return 'MemberSummaryDto(id: $id, displayName: $displayName, role: $role, isActive: $isActive, disabledReason: $disabledReason, activatedAt: $activatedAt, pinSet: $pinSet, credentialVersion: $credentialVersion)';
}


}

/// @nodoc
abstract mixin class _$MemberSummaryDtoCopyWith<$Res> implements $MemberSummaryDtoCopyWith<$Res> {
  factory _$MemberSummaryDtoCopyWith(_MemberSummaryDto value, $Res Function(_MemberSummaryDto) _then) = __$MemberSummaryDtoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'display_name') String displayName, String role,@JsonKey(name: 'is_active') bool isActive,@JsonKey(name: 'disabled_reason') String? disabledReason,@JsonKey(name: 'activated_at') String? activatedAt,@JsonKey(name: 'pin_set') bool pinSet,@JsonKey(name: 'credential_version') int credentialVersion
});




}
/// @nodoc
class __$MemberSummaryDtoCopyWithImpl<$Res>
    implements _$MemberSummaryDtoCopyWith<$Res> {
  __$MemberSummaryDtoCopyWithImpl(this._self, this._then);

  final _MemberSummaryDto _self;
  final $Res Function(_MemberSummaryDto) _then;

/// Create a copy of MemberSummaryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? displayName = null,Object? role = null,Object? isActive = null,Object? disabledReason = freezed,Object? activatedAt = freezed,Object? pinSet = null,Object? credentialVersion = null,}) {
  return _then(_MemberSummaryDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,disabledReason: freezed == disabledReason ? _self.disabledReason : disabledReason // ignore: cast_nullable_to_non_nullable
as String?,activatedAt: freezed == activatedAt ? _self.activatedAt : activatedAt // ignore: cast_nullable_to_non_nullable
as String?,pinSet: null == pinSet ? _self.pinSet : pinSet // ignore: cast_nullable_to_non_nullable
as bool,credentialVersion: null == credentialVersion ? _self.credentialVersion : credentialVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$MemberCreatedDto {

 MemberSummaryDto get member;@JsonKey(name: 'activation_code') String get activationCode;@JsonKey(name: 'expires_at') String get expiresAt;
/// Create a copy of MemberCreatedDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberCreatedDtoCopyWith<MemberCreatedDto> get copyWith => _$MemberCreatedDtoCopyWithImpl<MemberCreatedDto>(this as MemberCreatedDto, _$identity);

  /// Serializes this MemberCreatedDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberCreatedDto&&(identical(other.member, member) || other.member == member)&&(identical(other.activationCode, activationCode) || other.activationCode == activationCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,member,activationCode,expiresAt);

@override
String toString() {
  return 'MemberCreatedDto(member: $member, activationCode: $activationCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $MemberCreatedDtoCopyWith<$Res>  {
  factory $MemberCreatedDtoCopyWith(MemberCreatedDto value, $Res Function(MemberCreatedDto) _then) = _$MemberCreatedDtoCopyWithImpl;
@useResult
$Res call({
 MemberSummaryDto member,@JsonKey(name: 'activation_code') String activationCode,@JsonKey(name: 'expires_at') String expiresAt
});


$MemberSummaryDtoCopyWith<$Res> get member;

}
/// @nodoc
class _$MemberCreatedDtoCopyWithImpl<$Res>
    implements $MemberCreatedDtoCopyWith<$Res> {
  _$MemberCreatedDtoCopyWithImpl(this._self, this._then);

  final MemberCreatedDto _self;
  final $Res Function(MemberCreatedDto) _then;

/// Create a copy of MemberCreatedDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? member = null,Object? activationCode = null,Object? expiresAt = null,}) {
  return _then(MemberCreatedDto(
member: null == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as MemberSummaryDto,activationCode: null == activationCode ? _self.activationCode : activationCode // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of MemberCreatedDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberSummaryDtoCopyWith<$Res> get member {
  
  return $MemberSummaryDtoCopyWith<$Res>(_self.member, (value) {
    return _then(_self.copyWith(member: value));
  });
}
}


/// Adds pattern-matching-related methods to [MemberCreatedDto].
extension MemberCreatedDtoPatterns on MemberCreatedDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberCreatedDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberCreatedDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberCreatedDto value)  $default,){
final _that = this;
switch (_that) {
case _MemberCreatedDto():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberCreatedDto value)?  $default,){
final _that = this;
switch (_that) {
case _MemberCreatedDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( MemberSummaryDto member, @JsonKey(name: 'activation_code')  String activationCode, @JsonKey(name: 'expires_at')  String expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberCreatedDto() when $default != null:
return $default(_that.member,_that.activationCode,_that.expiresAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( MemberSummaryDto member, @JsonKey(name: 'activation_code')  String activationCode, @JsonKey(name: 'expires_at')  String expiresAt)  $default,) {final _that = this;
switch (_that) {
case _MemberCreatedDto():
return $default(_that.member,_that.activationCode,_that.expiresAt);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( MemberSummaryDto member, @JsonKey(name: 'activation_code')  String activationCode, @JsonKey(name: 'expires_at')  String expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _MemberCreatedDto() when $default != null:
return $default(_that.member,_that.activationCode,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MemberCreatedDto implements MemberCreatedDto {
  const _MemberCreatedDto({required this.member, @JsonKey(name: 'activation_code') required this.activationCode, @JsonKey(name: 'expires_at') required this.expiresAt});
  factory _MemberCreatedDto.fromJson(Map<String, dynamic> json) => _$MemberCreatedDtoFromJson(json);

@override final  MemberSummaryDto member;
@override@JsonKey(name: 'activation_code') final  String activationCode;
@override@JsonKey(name: 'expires_at') final  String expiresAt;

/// Create a copy of MemberCreatedDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberCreatedDtoCopyWith<_MemberCreatedDto> get copyWith => __$MemberCreatedDtoCopyWithImpl<_MemberCreatedDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MemberCreatedDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberCreatedDto&&(identical(other.member, member) || other.member == member)&&(identical(other.activationCode, activationCode) || other.activationCode == activationCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,member,activationCode,expiresAt);

@override
String toString() {
  return 'MemberCreatedDto(member: $member, activationCode: $activationCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$MemberCreatedDtoCopyWith<$Res> implements $MemberCreatedDtoCopyWith<$Res> {
  factory _$MemberCreatedDtoCopyWith(_MemberCreatedDto value, $Res Function(_MemberCreatedDto) _then) = __$MemberCreatedDtoCopyWithImpl;
@override @useResult
$Res call({
 MemberSummaryDto member,@JsonKey(name: 'activation_code') String activationCode,@JsonKey(name: 'expires_at') String expiresAt
});


@override $MemberSummaryDtoCopyWith<$Res> get member;

}
/// @nodoc
class __$MemberCreatedDtoCopyWithImpl<$Res>
    implements _$MemberCreatedDtoCopyWith<$Res> {
  __$MemberCreatedDtoCopyWithImpl(this._self, this._then);

  final _MemberCreatedDto _self;
  final $Res Function(_MemberCreatedDto) _then;

/// Create a copy of MemberCreatedDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? member = null,Object? activationCode = null,Object? expiresAt = null,}) {
  return _then(_MemberCreatedDto(
member: null == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as MemberSummaryDto,activationCode: null == activationCode ? _self.activationCode : activationCode // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of MemberCreatedDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberSummaryDtoCopyWith<$Res> get member {
  
  return $MemberSummaryDtoCopyWith<$Res>(_self.member, (value) {
    return _then(_self.copyWith(member: value));
  });
}
}


/// @nodoc
mixin _$ActivationCodeDto {

@JsonKey(name: 'member_id') String get memberId;@JsonKey(name: 'activation_code') String get activationCode;@JsonKey(name: 'expires_at') String get expiresAt;
/// Create a copy of ActivationCodeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivationCodeDtoCopyWith<ActivationCodeDto> get copyWith => _$ActivationCodeDtoCopyWithImpl<ActivationCodeDto>(this as ActivationCodeDto, _$identity);

  /// Serializes this ActivationCodeDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivationCodeDto&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.activationCode, activationCode) || other.activationCode == activationCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,activationCode,expiresAt);

@override
String toString() {
  return 'ActivationCodeDto(memberId: $memberId, activationCode: $activationCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $ActivationCodeDtoCopyWith<$Res>  {
  factory $ActivationCodeDtoCopyWith(ActivationCodeDto value, $Res Function(ActivationCodeDto) _then) = _$ActivationCodeDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'member_id') String memberId,@JsonKey(name: 'activation_code') String activationCode,@JsonKey(name: 'expires_at') String expiresAt
});




}
/// @nodoc
class _$ActivationCodeDtoCopyWithImpl<$Res>
    implements $ActivationCodeDtoCopyWith<$Res> {
  _$ActivationCodeDtoCopyWithImpl(this._self, this._then);

  final ActivationCodeDto _self;
  final $Res Function(ActivationCodeDto) _then;

/// Create a copy of ActivationCodeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? activationCode = null,Object? expiresAt = null,}) {
  return _then(ActivationCodeDto(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,activationCode: null == activationCode ? _self.activationCode : activationCode // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivationCodeDto].
extension ActivationCodeDtoPatterns on ActivationCodeDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivationCodeDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivationCodeDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivationCodeDto value)  $default,){
final _that = this;
switch (_that) {
case _ActivationCodeDto():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivationCodeDto value)?  $default,){
final _that = this;
switch (_that) {
case _ActivationCodeDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'member_id')  String memberId, @JsonKey(name: 'activation_code')  String activationCode, @JsonKey(name: 'expires_at')  String expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivationCodeDto() when $default != null:
return $default(_that.memberId,_that.activationCode,_that.expiresAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'member_id')  String memberId, @JsonKey(name: 'activation_code')  String activationCode, @JsonKey(name: 'expires_at')  String expiresAt)  $default,) {final _that = this;
switch (_that) {
case _ActivationCodeDto():
return $default(_that.memberId,_that.activationCode,_that.expiresAt);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'member_id')  String memberId, @JsonKey(name: 'activation_code')  String activationCode, @JsonKey(name: 'expires_at')  String expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _ActivationCodeDto() when $default != null:
return $default(_that.memberId,_that.activationCode,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ActivationCodeDto implements ActivationCodeDto {
  const _ActivationCodeDto({@JsonKey(name: 'member_id') required this.memberId, @JsonKey(name: 'activation_code') required this.activationCode, @JsonKey(name: 'expires_at') required this.expiresAt});
  factory _ActivationCodeDto.fromJson(Map<String, dynamic> json) => _$ActivationCodeDtoFromJson(json);

@override@JsonKey(name: 'member_id') final  String memberId;
@override@JsonKey(name: 'activation_code') final  String activationCode;
@override@JsonKey(name: 'expires_at') final  String expiresAt;

/// Create a copy of ActivationCodeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivationCodeDtoCopyWith<_ActivationCodeDto> get copyWith => __$ActivationCodeDtoCopyWithImpl<_ActivationCodeDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActivationCodeDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivationCodeDto&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.activationCode, activationCode) || other.activationCode == activationCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,activationCode,expiresAt);

@override
String toString() {
  return 'ActivationCodeDto(memberId: $memberId, activationCode: $activationCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$ActivationCodeDtoCopyWith<$Res> implements $ActivationCodeDtoCopyWith<$Res> {
  factory _$ActivationCodeDtoCopyWith(_ActivationCodeDto value, $Res Function(_ActivationCodeDto) _then) = __$ActivationCodeDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'member_id') String memberId,@JsonKey(name: 'activation_code') String activationCode,@JsonKey(name: 'expires_at') String expiresAt
});




}
/// @nodoc
class __$ActivationCodeDtoCopyWithImpl<$Res>
    implements _$ActivationCodeDtoCopyWith<$Res> {
  __$ActivationCodeDtoCopyWithImpl(this._self, this._then);

  final _ActivationCodeDto _self;
  final $Res Function(_ActivationCodeDto) _then;

/// Create a copy of ActivationCodeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? activationCode = null,Object? expiresAt = null,}) {
  return _then(_ActivationCodeDto(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,activationCode: null == activationCode ? _self.activationCode : activationCode // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MemberCreateDto {

@JsonKey(name: 'display_name') String get displayName; String get role;
/// Create a copy of MemberCreateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberCreateDtoCopyWith<MemberCreateDto> get copyWith => _$MemberCreateDtoCopyWithImpl<MemberCreateDto>(this as MemberCreateDto, _$identity);

  /// Serializes this MemberCreateDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberCreateDto&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName,role);

@override
String toString() {
  return 'MemberCreateDto(displayName: $displayName, role: $role)';
}


}

/// @nodoc
abstract mixin class $MemberCreateDtoCopyWith<$Res>  {
  factory $MemberCreateDtoCopyWith(MemberCreateDto value, $Res Function(MemberCreateDto) _then) = _$MemberCreateDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'display_name') String displayName, String role
});




}
/// @nodoc
class _$MemberCreateDtoCopyWithImpl<$Res>
    implements $MemberCreateDtoCopyWith<$Res> {
  _$MemberCreateDtoCopyWithImpl(this._self, this._then);

  final MemberCreateDto _self;
  final $Res Function(MemberCreateDto) _then;

/// Create a copy of MemberCreateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? displayName = null,Object? role = null,}) {
  return _then(MemberCreateDto(
displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberCreateDto].
extension MemberCreateDtoPatterns on MemberCreateDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberCreateDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberCreateDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberCreateDto value)  $default,){
final _that = this;
switch (_that) {
case _MemberCreateDto():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberCreateDto value)?  $default,){
final _that = this;
switch (_that) {
case _MemberCreateDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'display_name')  String displayName,  String role)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberCreateDto() when $default != null:
return $default(_that.displayName,_that.role);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'display_name')  String displayName,  String role)  $default,) {final _that = this;
switch (_that) {
case _MemberCreateDto():
return $default(_that.displayName,_that.role);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'display_name')  String displayName,  String role)?  $default,) {final _that = this;
switch (_that) {
case _MemberCreateDto() when $default != null:
return $default(_that.displayName,_that.role);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MemberCreateDto implements MemberCreateDto {
  const _MemberCreateDto({@JsonKey(name: 'display_name') required this.displayName, required this.role});
  factory _MemberCreateDto.fromJson(Map<String, dynamic> json) => _$MemberCreateDtoFromJson(json);

@override@JsonKey(name: 'display_name') final  String displayName;
@override final  String role;

/// Create a copy of MemberCreateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberCreateDtoCopyWith<_MemberCreateDto> get copyWith => __$MemberCreateDtoCopyWithImpl<_MemberCreateDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MemberCreateDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberCreateDto&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName,role);

@override
String toString() {
  return 'MemberCreateDto(displayName: $displayName, role: $role)';
}


}

/// @nodoc
abstract mixin class _$MemberCreateDtoCopyWith<$Res> implements $MemberCreateDtoCopyWith<$Res> {
  factory _$MemberCreateDtoCopyWith(_MemberCreateDto value, $Res Function(_MemberCreateDto) _then) = __$MemberCreateDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'display_name') String displayName, String role
});




}
/// @nodoc
class __$MemberCreateDtoCopyWithImpl<$Res>
    implements _$MemberCreateDtoCopyWith<$Res> {
  __$MemberCreateDtoCopyWithImpl(this._self, this._then);

  final _MemberCreateDto _self;
  final $Res Function(_MemberCreateDto) _then;

/// Create a copy of MemberCreateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? displayName = null,Object? role = null,}) {
  return _then(_MemberCreateDto(
displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MemberUpdateDto {

@JsonKey(name: 'display_name', includeIfNull: false) String? get displayName;@JsonKey(includeIfNull: false) String? get role;@JsonKey(name: 'is_active', includeIfNull: false) bool? get isActive;
/// Create a copy of MemberUpdateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberUpdateDtoCopyWith<MemberUpdateDto> get copyWith => _$MemberUpdateDtoCopyWithImpl<MemberUpdateDto>(this as MemberUpdateDto, _$identity);

  /// Serializes this MemberUpdateDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberUpdateDto&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName,role,isActive);

@override
String toString() {
  return 'MemberUpdateDto(displayName: $displayName, role: $role, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class $MemberUpdateDtoCopyWith<$Res>  {
  factory $MemberUpdateDtoCopyWith(MemberUpdateDto value, $Res Function(MemberUpdateDto) _then) = _$MemberUpdateDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'display_name', includeIfNull: false) String? displayName,@JsonKey(includeIfNull: false) String? role,@JsonKey(name: 'is_active', includeIfNull: false) bool? isActive
});




}
/// @nodoc
class _$MemberUpdateDtoCopyWithImpl<$Res>
    implements $MemberUpdateDtoCopyWith<$Res> {
  _$MemberUpdateDtoCopyWithImpl(this._self, this._then);

  final MemberUpdateDto _self;
  final $Res Function(MemberUpdateDto) _then;

/// Create a copy of MemberUpdateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? displayName = freezed,Object? role = freezed,Object? isActive = freezed,}) {
  return _then(MemberUpdateDto(
displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,isActive: freezed == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberUpdateDto].
extension MemberUpdateDtoPatterns on MemberUpdateDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberUpdateDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberUpdateDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberUpdateDto value)  $default,){
final _that = this;
switch (_that) {
case _MemberUpdateDto():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberUpdateDto value)?  $default,){
final _that = this;
switch (_that) {
case _MemberUpdateDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'display_name', includeIfNull: false)  String? displayName, @JsonKey(includeIfNull: false)  String? role, @JsonKey(name: 'is_active', includeIfNull: false)  bool? isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberUpdateDto() when $default != null:
return $default(_that.displayName,_that.role,_that.isActive);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'display_name', includeIfNull: false)  String? displayName, @JsonKey(includeIfNull: false)  String? role, @JsonKey(name: 'is_active', includeIfNull: false)  bool? isActive)  $default,) {final _that = this;
switch (_that) {
case _MemberUpdateDto():
return $default(_that.displayName,_that.role,_that.isActive);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'display_name', includeIfNull: false)  String? displayName, @JsonKey(includeIfNull: false)  String? role, @JsonKey(name: 'is_active', includeIfNull: false)  bool? isActive)?  $default,) {final _that = this;
switch (_that) {
case _MemberUpdateDto() when $default != null:
return $default(_that.displayName,_that.role,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MemberUpdateDto implements MemberUpdateDto {
  const _MemberUpdateDto({@JsonKey(name: 'display_name', includeIfNull: false) this.displayName, @JsonKey(includeIfNull: false) this.role, @JsonKey(name: 'is_active', includeIfNull: false) this.isActive});
  factory _MemberUpdateDto.fromJson(Map<String, dynamic> json) => _$MemberUpdateDtoFromJson(json);

@override@JsonKey(name: 'display_name', includeIfNull: false) final  String? displayName;
@override@JsonKey(includeIfNull: false) final  String? role;
@override@JsonKey(name: 'is_active', includeIfNull: false) final  bool? isActive;

/// Create a copy of MemberUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberUpdateDtoCopyWith<_MemberUpdateDto> get copyWith => __$MemberUpdateDtoCopyWithImpl<_MemberUpdateDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MemberUpdateDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberUpdateDto&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName,role,isActive);

@override
String toString() {
  return 'MemberUpdateDto(displayName: $displayName, role: $role, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$MemberUpdateDtoCopyWith<$Res> implements $MemberUpdateDtoCopyWith<$Res> {
  factory _$MemberUpdateDtoCopyWith(_MemberUpdateDto value, $Res Function(_MemberUpdateDto) _then) = __$MemberUpdateDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'display_name', includeIfNull: false) String? displayName,@JsonKey(includeIfNull: false) String? role,@JsonKey(name: 'is_active', includeIfNull: false) bool? isActive
});




}
/// @nodoc
class __$MemberUpdateDtoCopyWithImpl<$Res>
    implements _$MemberUpdateDtoCopyWith<$Res> {
  __$MemberUpdateDtoCopyWithImpl(this._self, this._then);

  final _MemberUpdateDto _self;
  final $Res Function(_MemberUpdateDto) _then;

/// Create a copy of MemberUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? displayName = freezed,Object? role = freezed,Object? isActive = freezed,}) {
  return _then(_MemberUpdateDto(
displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,isActive: freezed == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}

// dart format on
