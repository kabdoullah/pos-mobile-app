// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DeviceDto {

 String get id; String get name; String get platform;@JsonKey(name: 'app_build') int get appBuild;@JsonKey(name: 'enrolled_at') DateTime get enrolledAt;@JsonKey(name: 'is_current') bool get isCurrent;@JsonKey(name: 'last_seen_at') DateTime? get lastSeenAt;@JsonKey(name: 'revoked_at') DateTime? get revokedAt;@JsonKey(name: 'revoke_reason') String? get revokeReason;
/// Create a copy of DeviceDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceDtoCopyWith<DeviceDto> get copyWith => _$DeviceDtoCopyWithImpl<DeviceDto>(this as DeviceDto, _$identity);

  /// Serializes this DeviceDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceDto&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.appBuild, appBuild) || other.appBuild == appBuild)&&(identical(other.enrolledAt, enrolledAt) || other.enrolledAt == enrolledAt)&&(identical(other.isCurrent, isCurrent) || other.isCurrent == isCurrent)&&(identical(other.lastSeenAt, lastSeenAt) || other.lastSeenAt == lastSeenAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.revokeReason, revokeReason) || other.revokeReason == revokeReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,platform,appBuild,enrolledAt,isCurrent,lastSeenAt,revokedAt,revokeReason);

@override
String toString() {
  return 'DeviceDto(id: $id, name: $name, platform: $platform, appBuild: $appBuild, enrolledAt: $enrolledAt, isCurrent: $isCurrent, lastSeenAt: $lastSeenAt, revokedAt: $revokedAt, revokeReason: $revokeReason)';
}


}

/// @nodoc
abstract mixin class $DeviceDtoCopyWith<$Res>  {
  factory $DeviceDtoCopyWith(DeviceDto value, $Res Function(DeviceDto) _then) = _$DeviceDtoCopyWithImpl;
@useResult
$Res call({
 String id, String name, String platform,@JsonKey(name: 'app_build') int appBuild,@JsonKey(name: 'enrolled_at') DateTime enrolledAt,@JsonKey(name: 'is_current') bool isCurrent,@JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,@JsonKey(name: 'revoked_at') DateTime? revokedAt,@JsonKey(name: 'revoke_reason') String? revokeReason
});




}
/// @nodoc
class _$DeviceDtoCopyWithImpl<$Res>
    implements $DeviceDtoCopyWith<$Res> {
  _$DeviceDtoCopyWithImpl(this._self, this._then);

  final DeviceDto _self;
  final $Res Function(DeviceDto) _then;

/// Create a copy of DeviceDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? platform = null,Object? appBuild = null,Object? enrolledAt = null,Object? isCurrent = null,Object? lastSeenAt = freezed,Object? revokedAt = freezed,Object? revokeReason = freezed,}) {
  return _then(DeviceDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as String,appBuild: null == appBuild ? _self.appBuild : appBuild // ignore: cast_nullable_to_non_nullable
as int,enrolledAt: null == enrolledAt ? _self.enrolledAt : enrolledAt // ignore: cast_nullable_to_non_nullable
as DateTime,isCurrent: null == isCurrent ? _self.isCurrent : isCurrent // ignore: cast_nullable_to_non_nullable
as bool,lastSeenAt: freezed == lastSeenAt ? _self.lastSeenAt : lastSeenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokeReason: freezed == revokeReason ? _self.revokeReason : revokeReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DeviceDto].
extension DeviceDtoPatterns on DeviceDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceDto value)  $default,){
final _that = this;
switch (_that) {
case _DeviceDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceDto value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String platform, @JsonKey(name: 'app_build')  int appBuild, @JsonKey(name: 'enrolled_at')  DateTime enrolledAt, @JsonKey(name: 'is_current')  bool isCurrent, @JsonKey(name: 'last_seen_at')  DateTime? lastSeenAt, @JsonKey(name: 'revoked_at')  DateTime? revokedAt, @JsonKey(name: 'revoke_reason')  String? revokeReason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceDto() when $default != null:
return $default(_that.id,_that.name,_that.platform,_that.appBuild,_that.enrolledAt,_that.isCurrent,_that.lastSeenAt,_that.revokedAt,_that.revokeReason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String platform, @JsonKey(name: 'app_build')  int appBuild, @JsonKey(name: 'enrolled_at')  DateTime enrolledAt, @JsonKey(name: 'is_current')  bool isCurrent, @JsonKey(name: 'last_seen_at')  DateTime? lastSeenAt, @JsonKey(name: 'revoked_at')  DateTime? revokedAt, @JsonKey(name: 'revoke_reason')  String? revokeReason)  $default,) {final _that = this;
switch (_that) {
case _DeviceDto():
return $default(_that.id,_that.name,_that.platform,_that.appBuild,_that.enrolledAt,_that.isCurrent,_that.lastSeenAt,_that.revokedAt,_that.revokeReason);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String platform, @JsonKey(name: 'app_build')  int appBuild, @JsonKey(name: 'enrolled_at')  DateTime enrolledAt, @JsonKey(name: 'is_current')  bool isCurrent, @JsonKey(name: 'last_seen_at')  DateTime? lastSeenAt, @JsonKey(name: 'revoked_at')  DateTime? revokedAt, @JsonKey(name: 'revoke_reason')  String? revokeReason)?  $default,) {final _that = this;
switch (_that) {
case _DeviceDto() when $default != null:
return $default(_that.id,_that.name,_that.platform,_that.appBuild,_that.enrolledAt,_that.isCurrent,_that.lastSeenAt,_that.revokedAt,_that.revokeReason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeviceDto implements DeviceDto {
  const _DeviceDto({required this.id, required this.name, required this.platform, @JsonKey(name: 'app_build') required this.appBuild, @JsonKey(name: 'enrolled_at') required this.enrolledAt, @JsonKey(name: 'is_current') required this.isCurrent, @JsonKey(name: 'last_seen_at') this.lastSeenAt, @JsonKey(name: 'revoked_at') this.revokedAt, @JsonKey(name: 'revoke_reason') this.revokeReason});
  factory _DeviceDto.fromJson(Map<String, dynamic> json) => _$DeviceDtoFromJson(json);

@override final  String id;
@override final  String name;
@override final  String platform;
@override@JsonKey(name: 'app_build') final  int appBuild;
@override@JsonKey(name: 'enrolled_at') final  DateTime enrolledAt;
@override@JsonKey(name: 'is_current') final  bool isCurrent;
@override@JsonKey(name: 'last_seen_at') final  DateTime? lastSeenAt;
@override@JsonKey(name: 'revoked_at') final  DateTime? revokedAt;
@override@JsonKey(name: 'revoke_reason') final  String? revokeReason;

/// Create a copy of DeviceDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceDtoCopyWith<_DeviceDto> get copyWith => __$DeviceDtoCopyWithImpl<_DeviceDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceDto&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.appBuild, appBuild) || other.appBuild == appBuild)&&(identical(other.enrolledAt, enrolledAt) || other.enrolledAt == enrolledAt)&&(identical(other.isCurrent, isCurrent) || other.isCurrent == isCurrent)&&(identical(other.lastSeenAt, lastSeenAt) || other.lastSeenAt == lastSeenAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.revokeReason, revokeReason) || other.revokeReason == revokeReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,platform,appBuild,enrolledAt,isCurrent,lastSeenAt,revokedAt,revokeReason);

@override
String toString() {
  return 'DeviceDto(id: $id, name: $name, platform: $platform, appBuild: $appBuild, enrolledAt: $enrolledAt, isCurrent: $isCurrent, lastSeenAt: $lastSeenAt, revokedAt: $revokedAt, revokeReason: $revokeReason)';
}


}

/// @nodoc
abstract mixin class _$DeviceDtoCopyWith<$Res> implements $DeviceDtoCopyWith<$Res> {
  factory _$DeviceDtoCopyWith(_DeviceDto value, $Res Function(_DeviceDto) _then) = __$DeviceDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String platform,@JsonKey(name: 'app_build') int appBuild,@JsonKey(name: 'enrolled_at') DateTime enrolledAt,@JsonKey(name: 'is_current') bool isCurrent,@JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,@JsonKey(name: 'revoked_at') DateTime? revokedAt,@JsonKey(name: 'revoke_reason') String? revokeReason
});




}
/// @nodoc
class __$DeviceDtoCopyWithImpl<$Res>
    implements _$DeviceDtoCopyWith<$Res> {
  __$DeviceDtoCopyWithImpl(this._self, this._then);

  final _DeviceDto _self;
  final $Res Function(_DeviceDto) _then;

/// Create a copy of DeviceDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? platform = null,Object? appBuild = null,Object? enrolledAt = null,Object? isCurrent = null,Object? lastSeenAt = freezed,Object? revokedAt = freezed,Object? revokeReason = freezed,}) {
  return _then(_DeviceDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as String,appBuild: null == appBuild ? _self.appBuild : appBuild // ignore: cast_nullable_to_non_nullable
as int,enrolledAt: null == enrolledAt ? _self.enrolledAt : enrolledAt // ignore: cast_nullable_to_non_nullable
as DateTime,isCurrent: null == isCurrent ? _self.isCurrent : isCurrent // ignore: cast_nullable_to_non_nullable
as bool,lastSeenAt: freezed == lastSeenAt ? _self.lastSeenAt : lastSeenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokeReason: freezed == revokeReason ? _self.revokeReason : revokeReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$StepUpRequestDto {

 String get password;
/// Create a copy of StepUpRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StepUpRequestDtoCopyWith<StepUpRequestDto> get copyWith => _$StepUpRequestDtoCopyWithImpl<StepUpRequestDto>(this as StepUpRequestDto, _$identity);

  /// Serializes this StepUpRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StepUpRequestDto&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,password);

@override
String toString() {
  return 'StepUpRequestDto(password: $password)';
}


}

/// @nodoc
abstract mixin class $StepUpRequestDtoCopyWith<$Res>  {
  factory $StepUpRequestDtoCopyWith(StepUpRequestDto value, $Res Function(StepUpRequestDto) _then) = _$StepUpRequestDtoCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class _$StepUpRequestDtoCopyWithImpl<$Res>
    implements $StepUpRequestDtoCopyWith<$Res> {
  _$StepUpRequestDtoCopyWithImpl(this._self, this._then);

  final StepUpRequestDto _self;
  final $Res Function(StepUpRequestDto) _then;

/// Create a copy of StepUpRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? password = null,}) {
  return _then(StepUpRequestDto(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StepUpRequestDto].
extension StepUpRequestDtoPatterns on StepUpRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StepUpRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StepUpRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StepUpRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _StepUpRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StepUpRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _StepUpRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String password)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StepUpRequestDto() when $default != null:
return $default(_that.password);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String password)  $default,) {final _that = this;
switch (_that) {
case _StepUpRequestDto():
return $default(_that.password);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String password)?  $default,) {final _that = this;
switch (_that) {
case _StepUpRequestDto() when $default != null:
return $default(_that.password);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StepUpRequestDto implements StepUpRequestDto {
  const _StepUpRequestDto({required this.password});
  factory _StepUpRequestDto.fromJson(Map<String, dynamic> json) => _$StepUpRequestDtoFromJson(json);

@override final  String password;

/// Create a copy of StepUpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StepUpRequestDtoCopyWith<_StepUpRequestDto> get copyWith => __$StepUpRequestDtoCopyWithImpl<_StepUpRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StepUpRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StepUpRequestDto&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,password);

@override
String toString() {
  return 'StepUpRequestDto(password: $password)';
}


}

/// @nodoc
abstract mixin class _$StepUpRequestDtoCopyWith<$Res> implements $StepUpRequestDtoCopyWith<$Res> {
  factory _$StepUpRequestDtoCopyWith(_StepUpRequestDto value, $Res Function(_StepUpRequestDto) _then) = __$StepUpRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String password
});




}
/// @nodoc
class __$StepUpRequestDtoCopyWithImpl<$Res>
    implements _$StepUpRequestDtoCopyWith<$Res> {
  __$StepUpRequestDtoCopyWithImpl(this._self, this._then);

  final _StepUpRequestDto _self;
  final $Res Function(_StepUpRequestDto) _then;

/// Create a copy of StepUpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(_StepUpRequestDto(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$StepUpResponseDto {

@JsonKey(name: 'step_up_token') String get stepUpToken;@JsonKey(name: 'expires_in') int get expiresIn;
/// Create a copy of StepUpResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StepUpResponseDtoCopyWith<StepUpResponseDto> get copyWith => _$StepUpResponseDtoCopyWithImpl<StepUpResponseDto>(this as StepUpResponseDto, _$identity);

  /// Serializes this StepUpResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StepUpResponseDto&&(identical(other.stepUpToken, stepUpToken) || other.stepUpToken == stepUpToken)&&(identical(other.expiresIn, expiresIn) || other.expiresIn == expiresIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,stepUpToken,expiresIn);

@override
String toString() {
  return 'StepUpResponseDto(stepUpToken: $stepUpToken, expiresIn: $expiresIn)';
}


}

/// @nodoc
abstract mixin class $StepUpResponseDtoCopyWith<$Res>  {
  factory $StepUpResponseDtoCopyWith(StepUpResponseDto value, $Res Function(StepUpResponseDto) _then) = _$StepUpResponseDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'step_up_token') String stepUpToken,@JsonKey(name: 'expires_in') int expiresIn
});




}
/// @nodoc
class _$StepUpResponseDtoCopyWithImpl<$Res>
    implements $StepUpResponseDtoCopyWith<$Res> {
  _$StepUpResponseDtoCopyWithImpl(this._self, this._then);

  final StepUpResponseDto _self;
  final $Res Function(StepUpResponseDto) _then;

/// Create a copy of StepUpResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? stepUpToken = null,Object? expiresIn = null,}) {
  return _then(StepUpResponseDto(
stepUpToken: null == stepUpToken ? _self.stepUpToken : stepUpToken // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [StepUpResponseDto].
extension StepUpResponseDtoPatterns on StepUpResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StepUpResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StepUpResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StepUpResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _StepUpResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StepUpResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _StepUpResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'step_up_token')  String stepUpToken, @JsonKey(name: 'expires_in')  int expiresIn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StepUpResponseDto() when $default != null:
return $default(_that.stepUpToken,_that.expiresIn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'step_up_token')  String stepUpToken, @JsonKey(name: 'expires_in')  int expiresIn)  $default,) {final _that = this;
switch (_that) {
case _StepUpResponseDto():
return $default(_that.stepUpToken,_that.expiresIn);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'step_up_token')  String stepUpToken, @JsonKey(name: 'expires_in')  int expiresIn)?  $default,) {final _that = this;
switch (_that) {
case _StepUpResponseDto() when $default != null:
return $default(_that.stepUpToken,_that.expiresIn);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StepUpResponseDto implements StepUpResponseDto {
  const _StepUpResponseDto({@JsonKey(name: 'step_up_token') required this.stepUpToken, @JsonKey(name: 'expires_in') required this.expiresIn});
  factory _StepUpResponseDto.fromJson(Map<String, dynamic> json) => _$StepUpResponseDtoFromJson(json);

@override@JsonKey(name: 'step_up_token') final  String stepUpToken;
@override@JsonKey(name: 'expires_in') final  int expiresIn;

/// Create a copy of StepUpResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StepUpResponseDtoCopyWith<_StepUpResponseDto> get copyWith => __$StepUpResponseDtoCopyWithImpl<_StepUpResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StepUpResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StepUpResponseDto&&(identical(other.stepUpToken, stepUpToken) || other.stepUpToken == stepUpToken)&&(identical(other.expiresIn, expiresIn) || other.expiresIn == expiresIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,stepUpToken,expiresIn);

@override
String toString() {
  return 'StepUpResponseDto(stepUpToken: $stepUpToken, expiresIn: $expiresIn)';
}


}

/// @nodoc
abstract mixin class _$StepUpResponseDtoCopyWith<$Res> implements $StepUpResponseDtoCopyWith<$Res> {
  factory _$StepUpResponseDtoCopyWith(_StepUpResponseDto value, $Res Function(_StepUpResponseDto) _then) = __$StepUpResponseDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'step_up_token') String stepUpToken,@JsonKey(name: 'expires_in') int expiresIn
});




}
/// @nodoc
class __$StepUpResponseDtoCopyWithImpl<$Res>
    implements _$StepUpResponseDtoCopyWith<$Res> {
  __$StepUpResponseDtoCopyWithImpl(this._self, this._then);

  final _StepUpResponseDto _self;
  final $Res Function(_StepUpResponseDto) _then;

/// Create a copy of StepUpResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? stepUpToken = null,Object? expiresIn = null,}) {
  return _then(_StepUpResponseDto(
stepUpToken: null == stepUpToken ? _self.stepUpToken : stepUpToken // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
