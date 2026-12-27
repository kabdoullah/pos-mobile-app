// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RegisterRequestDto {

@JsonKey(name: 'phone_number') String get phoneNumber; String get password; String get email;
/// Create a copy of RegisterRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisterRequestDtoCopyWith<RegisterRequestDto> get copyWith => _$RegisterRequestDtoCopyWithImpl<RegisterRequestDto>(this as RegisterRequestDto, _$identity);

  /// Serializes this RegisterRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisterRequestDto&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.password, password) || other.password == password)&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,phoneNumber,password,email);

@override
String toString() {
  return 'RegisterRequestDto(phoneNumber: $phoneNumber, password: $password, email: $email)';
}


}

/// @nodoc
abstract mixin class $RegisterRequestDtoCopyWith<$Res>  {
  factory $RegisterRequestDtoCopyWith(RegisterRequestDto value, $Res Function(RegisterRequestDto) _then) = _$RegisterRequestDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'phone_number') String phoneNumber, String password, String email
});




}
/// @nodoc
class _$RegisterRequestDtoCopyWithImpl<$Res>
    implements $RegisterRequestDtoCopyWith<$Res> {
  _$RegisterRequestDtoCopyWithImpl(this._self, this._then);

  final RegisterRequestDto _self;
  final $Res Function(RegisterRequestDto) _then;

/// Create a copy of RegisterRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? phoneNumber = null,Object? password = null,Object? email = null,}) {
  return _then(RegisterRequestDto(
phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RegisterRequestDto].
extension RegisterRequestDtoPatterns on RegisterRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegisterRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegisterRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegisterRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _RegisterRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegisterRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _RegisterRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'phone_number')  String phoneNumber,  String password,  String email)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegisterRequestDto() when $default != null:
return $default(_that.phoneNumber,_that.password,_that.email);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'phone_number')  String phoneNumber,  String password,  String email)  $default,) {final _that = this;
switch (_that) {
case _RegisterRequestDto():
return $default(_that.phoneNumber,_that.password,_that.email);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'phone_number')  String phoneNumber,  String password,  String email)?  $default,) {final _that = this;
switch (_that) {
case _RegisterRequestDto() when $default != null:
return $default(_that.phoneNumber,_that.password,_that.email);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegisterRequestDto implements RegisterRequestDto {
  const _RegisterRequestDto({@JsonKey(name: 'phone_number') required this.phoneNumber, required this.password, required this.email});
  factory _RegisterRequestDto.fromJson(Map<String, dynamic> json) => _$RegisterRequestDtoFromJson(json);

@override@JsonKey(name: 'phone_number') final  String phoneNumber;
@override final  String password;
@override final  String email;

/// Create a copy of RegisterRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegisterRequestDtoCopyWith<_RegisterRequestDto> get copyWith => __$RegisterRequestDtoCopyWithImpl<_RegisterRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegisterRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegisterRequestDto&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.password, password) || other.password == password)&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,phoneNumber,password,email);

@override
String toString() {
  return 'RegisterRequestDto(phoneNumber: $phoneNumber, password: $password, email: $email)';
}


}

/// @nodoc
abstract mixin class _$RegisterRequestDtoCopyWith<$Res> implements $RegisterRequestDtoCopyWith<$Res> {
  factory _$RegisterRequestDtoCopyWith(_RegisterRequestDto value, $Res Function(_RegisterRequestDto) _then) = __$RegisterRequestDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'phone_number') String phoneNumber, String password, String email
});




}
/// @nodoc
class __$RegisterRequestDtoCopyWithImpl<$Res>
    implements _$RegisterRequestDtoCopyWith<$Res> {
  __$RegisterRequestDtoCopyWithImpl(this._self, this._then);

  final _RegisterRequestDto _self;
  final $Res Function(_RegisterRequestDto) _then;

/// Create a copy of RegisterRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? phoneNumber = null,Object? password = null,Object? email = null,}) {
  return _then(_RegisterRequestDto(
phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$RegisterResponseDto {

@JsonKey(name: 'user_id') String get userId;@JsonKey(name: 'phone_number') String get phoneNumber; String get message;
/// Create a copy of RegisterResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisterResponseDtoCopyWith<RegisterResponseDto> get copyWith => _$RegisterResponseDtoCopyWithImpl<RegisterResponseDto>(this as RegisterResponseDto, _$identity);

  /// Serializes this RegisterResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisterResponseDto&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,phoneNumber,message);

@override
String toString() {
  return 'RegisterResponseDto(userId: $userId, phoneNumber: $phoneNumber, message: $message)';
}


}

/// @nodoc
abstract mixin class $RegisterResponseDtoCopyWith<$Res>  {
  factory $RegisterResponseDtoCopyWith(RegisterResponseDto value, $Res Function(RegisterResponseDto) _then) = _$RegisterResponseDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'phone_number') String phoneNumber, String message
});




}
/// @nodoc
class _$RegisterResponseDtoCopyWithImpl<$Res>
    implements $RegisterResponseDtoCopyWith<$Res> {
  _$RegisterResponseDtoCopyWithImpl(this._self, this._then);

  final RegisterResponseDto _self;
  final $Res Function(RegisterResponseDto) _then;

/// Create a copy of RegisterResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? phoneNumber = null,Object? message = null,}) {
  return _then(RegisterResponseDto(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RegisterResponseDto].
extension RegisterResponseDtoPatterns on RegisterResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegisterResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegisterResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegisterResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _RegisterResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegisterResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _RegisterResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'phone_number')  String phoneNumber,  String message)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegisterResponseDto() when $default != null:
return $default(_that.userId,_that.phoneNumber,_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'phone_number')  String phoneNumber,  String message)  $default,) {final _that = this;
switch (_that) {
case _RegisterResponseDto():
return $default(_that.userId,_that.phoneNumber,_that.message);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'phone_number')  String phoneNumber,  String message)?  $default,) {final _that = this;
switch (_that) {
case _RegisterResponseDto() when $default != null:
return $default(_that.userId,_that.phoneNumber,_that.message);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegisterResponseDto implements RegisterResponseDto {
  const _RegisterResponseDto({@JsonKey(name: 'user_id') required this.userId, @JsonKey(name: 'phone_number') required this.phoneNumber, required this.message});
  factory _RegisterResponseDto.fromJson(Map<String, dynamic> json) => _$RegisterResponseDtoFromJson(json);

@override@JsonKey(name: 'user_id') final  String userId;
@override@JsonKey(name: 'phone_number') final  String phoneNumber;
@override final  String message;

/// Create a copy of RegisterResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegisterResponseDtoCopyWith<_RegisterResponseDto> get copyWith => __$RegisterResponseDtoCopyWithImpl<_RegisterResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegisterResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegisterResponseDto&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,phoneNumber,message);

@override
String toString() {
  return 'RegisterResponseDto(userId: $userId, phoneNumber: $phoneNumber, message: $message)';
}


}

/// @nodoc
abstract mixin class _$RegisterResponseDtoCopyWith<$Res> implements $RegisterResponseDtoCopyWith<$Res> {
  factory _$RegisterResponseDtoCopyWith(_RegisterResponseDto value, $Res Function(_RegisterResponseDto) _then) = __$RegisterResponseDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'phone_number') String phoneNumber, String message
});




}
/// @nodoc
class __$RegisterResponseDtoCopyWithImpl<$Res>
    implements _$RegisterResponseDtoCopyWith<$Res> {
  __$RegisterResponseDtoCopyWithImpl(this._self, this._then);

  final _RegisterResponseDto _self;
  final $Res Function(_RegisterResponseDto) _then;

/// Create a copy of RegisterResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? phoneNumber = null,Object? message = null,}) {
  return _then(_RegisterResponseDto(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$LoginRequestDto {

@JsonKey(name: 'phone_number') String get phoneNumber; String get password;/// Objet `device` (voir `DeviceDescriptor.toJson`) : enregistre cette
/// installation comme appareil de la boutique. Absent, le serveur répond
/// avec une session historique (refresh token).
@JsonKey(includeIfNull: false) Map<String, Object>? get device;
/// Create a copy of LoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoginRequestDtoCopyWith<LoginRequestDto> get copyWith => _$LoginRequestDtoCopyWithImpl<LoginRequestDto>(this as LoginRequestDto, _$identity);

  /// Serializes this LoginRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoginRequestDto&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.password, password) || other.password == password)&&const DeepCollectionEquality().equals(other.device, device));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,phoneNumber,password,const DeepCollectionEquality().hash(device));

@override
String toString() {
  return 'LoginRequestDto(phoneNumber: $phoneNumber, password: $password, device: $device)';
}


}

/// @nodoc
abstract mixin class $LoginRequestDtoCopyWith<$Res>  {
  factory $LoginRequestDtoCopyWith(LoginRequestDto value, $Res Function(LoginRequestDto) _then) = _$LoginRequestDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'phone_number') String phoneNumber, String password,@JsonKey(includeIfNull: false) Map<String, Object>? device
});




}
/// @nodoc
class _$LoginRequestDtoCopyWithImpl<$Res>
    implements $LoginRequestDtoCopyWith<$Res> {
  _$LoginRequestDtoCopyWithImpl(this._self, this._then);

  final LoginRequestDto _self;
  final $Res Function(LoginRequestDto) _then;

/// Create a copy of LoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? phoneNumber = null,Object? password = null,Object? device = freezed,}) {
  return _then(LoginRequestDto(
phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as Map<String, Object>?,
  ));
}

}


/// Adds pattern-matching-related methods to [LoginRequestDto].
extension LoginRequestDtoPatterns on LoginRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoginRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoginRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoginRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _LoginRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoginRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _LoginRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'phone_number')  String phoneNumber,  String password, @JsonKey(includeIfNull: false)  Map<String, Object>? device)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoginRequestDto() when $default != null:
return $default(_that.phoneNumber,_that.password,_that.device);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'phone_number')  String phoneNumber,  String password, @JsonKey(includeIfNull: false)  Map<String, Object>? device)  $default,) {final _that = this;
switch (_that) {
case _LoginRequestDto():
return $default(_that.phoneNumber,_that.password,_that.device);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'phone_number')  String phoneNumber,  String password, @JsonKey(includeIfNull: false)  Map<String, Object>? device)?  $default,) {final _that = this;
switch (_that) {
case _LoginRequestDto() when $default != null:
return $default(_that.phoneNumber,_that.password,_that.device);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LoginRequestDto implements LoginRequestDto {
  const _LoginRequestDto({@JsonKey(name: 'phone_number') required this.phoneNumber, required this.password, @JsonKey(includeIfNull: false)  Map<String, Object>? device}): _device = device;
  factory _LoginRequestDto.fromJson(Map<String, dynamic> json) => _$LoginRequestDtoFromJson(json);

@override@JsonKey(name: 'phone_number') final  String phoneNumber;
@override final  String password;
/// Objet `device` (voir `DeviceDescriptor.toJson`) : enregistre cette
/// installation comme appareil de la boutique. Absent, le serveur répond
/// avec une session historique (refresh token).
 final  Map<String, Object>? _device;
/// Objet `device` (voir `DeviceDescriptor.toJson`) : enregistre cette
/// installation comme appareil de la boutique. Absent, le serveur répond
/// avec une session historique (refresh token).
@override@JsonKey(includeIfNull: false) Map<String, Object>? get device {
  final value = _device;
  if (value == null) return null;
  if (_device is EqualUnmodifiableMapView) return _device;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of LoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoginRequestDtoCopyWith<_LoginRequestDto> get copyWith => __$LoginRequestDtoCopyWithImpl<_LoginRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LoginRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoginRequestDto&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.password, password) || other.password == password)&&const DeepCollectionEquality().equals(other._device, _device));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,phoneNumber,password,const DeepCollectionEquality().hash(_device));

@override
String toString() {
  return 'LoginRequestDto(phoneNumber: $phoneNumber, password: $password, device: $device)';
}


}

/// @nodoc
abstract mixin class _$LoginRequestDtoCopyWith<$Res> implements $LoginRequestDtoCopyWith<$Res> {
  factory _$LoginRequestDtoCopyWith(_LoginRequestDto value, $Res Function(_LoginRequestDto) _then) = __$LoginRequestDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'phone_number') String phoneNumber, String password,@JsonKey(includeIfNull: false) Map<String, Object>? device
});




}
/// @nodoc
class __$LoginRequestDtoCopyWithImpl<$Res>
    implements _$LoginRequestDtoCopyWith<$Res> {
  __$LoginRequestDtoCopyWithImpl(this._self, this._then);

  final _LoginRequestDto _self;
  final $Res Function(_LoginRequestDto) _then;

/// Create a copy of LoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? phoneNumber = null,Object? password = null,Object? device = freezed,}) {
  return _then(_LoginRequestDto(
phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,device: freezed == device ? _self._device : device // ignore: cast_nullable_to_non_nullable
as Map<String, Object>?,
  ));
}


}


/// @nodoc
mixin _$TokenResponseDto {

@JsonKey(name: 'access_token') String get accessToken;@JsonKey(name: 'token_type') String get tokenType;@JsonKey(name: 'expires_in') int get expiresIn;@JsonKey(name: 'refresh_token') String? get refreshToken;@JsonKey(name: 'device_id') String? get deviceId;@JsonKey(name: 'device_refresh') String? get deviceRefresh;@JsonKey(name: 'first_pin_token') String? get firstPinToken;
/// Create a copy of TokenResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TokenResponseDtoCopyWith<TokenResponseDto> get copyWith => _$TokenResponseDtoCopyWithImpl<TokenResponseDto>(this as TokenResponseDto, _$identity);

  /// Serializes this TokenResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TokenResponseDto&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.tokenType, tokenType) || other.tokenType == tokenType)&&(identical(other.expiresIn, expiresIn) || other.expiresIn == expiresIn)&&(identical(other.refreshToken, refreshToken) || other.refreshToken == refreshToken)&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.deviceRefresh, deviceRefresh) || other.deviceRefresh == deviceRefresh)&&(identical(other.firstPinToken, firstPinToken) || other.firstPinToken == firstPinToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,accessToken,tokenType,expiresIn,refreshToken,deviceId,deviceRefresh,firstPinToken);

@override
String toString() {
  return 'TokenResponseDto(accessToken: $accessToken, tokenType: $tokenType, expiresIn: $expiresIn, refreshToken: $refreshToken, deviceId: $deviceId, deviceRefresh: $deviceRefresh, firstPinToken: $firstPinToken)';
}


}

/// @nodoc
abstract mixin class $TokenResponseDtoCopyWith<$Res>  {
  factory $TokenResponseDtoCopyWith(TokenResponseDto value, $Res Function(TokenResponseDto) _then) = _$TokenResponseDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'access_token') String accessToken,@JsonKey(name: 'token_type') String tokenType,@JsonKey(name: 'expires_in') int expiresIn,@JsonKey(name: 'refresh_token') String? refreshToken,@JsonKey(name: 'device_id') String? deviceId,@JsonKey(name: 'device_refresh') String? deviceRefresh,@JsonKey(name: 'first_pin_token') String? firstPinToken
});




}
/// @nodoc
class _$TokenResponseDtoCopyWithImpl<$Res>
    implements $TokenResponseDtoCopyWith<$Res> {
  _$TokenResponseDtoCopyWithImpl(this._self, this._then);

  final TokenResponseDto _self;
  final $Res Function(TokenResponseDto) _then;

/// Create a copy of TokenResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accessToken = null,Object? tokenType = null,Object? expiresIn = null,Object? refreshToken = freezed,Object? deviceId = freezed,Object? deviceRefresh = freezed,Object? firstPinToken = freezed,}) {
  return _then(TokenResponseDto(
accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,tokenType: null == tokenType ? _self.tokenType : tokenType // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,refreshToken: freezed == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String?,deviceId: freezed == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String?,deviceRefresh: freezed == deviceRefresh ? _self.deviceRefresh : deviceRefresh // ignore: cast_nullable_to_non_nullable
as String?,firstPinToken: freezed == firstPinToken ? _self.firstPinToken : firstPinToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TokenResponseDto].
extension TokenResponseDtoPatterns on TokenResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TokenResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TokenResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TokenResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _TokenResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TokenResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _TokenResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'access_token')  String accessToken, @JsonKey(name: 'token_type')  String tokenType, @JsonKey(name: 'expires_in')  int expiresIn, @JsonKey(name: 'refresh_token')  String? refreshToken, @JsonKey(name: 'device_id')  String? deviceId, @JsonKey(name: 'device_refresh')  String? deviceRefresh, @JsonKey(name: 'first_pin_token')  String? firstPinToken)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TokenResponseDto() when $default != null:
return $default(_that.accessToken,_that.tokenType,_that.expiresIn,_that.refreshToken,_that.deviceId,_that.deviceRefresh,_that.firstPinToken);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'access_token')  String accessToken, @JsonKey(name: 'token_type')  String tokenType, @JsonKey(name: 'expires_in')  int expiresIn, @JsonKey(name: 'refresh_token')  String? refreshToken, @JsonKey(name: 'device_id')  String? deviceId, @JsonKey(name: 'device_refresh')  String? deviceRefresh, @JsonKey(name: 'first_pin_token')  String? firstPinToken)  $default,) {final _that = this;
switch (_that) {
case _TokenResponseDto():
return $default(_that.accessToken,_that.tokenType,_that.expiresIn,_that.refreshToken,_that.deviceId,_that.deviceRefresh,_that.firstPinToken);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'access_token')  String accessToken, @JsonKey(name: 'token_type')  String tokenType, @JsonKey(name: 'expires_in')  int expiresIn, @JsonKey(name: 'refresh_token')  String? refreshToken, @JsonKey(name: 'device_id')  String? deviceId, @JsonKey(name: 'device_refresh')  String? deviceRefresh, @JsonKey(name: 'first_pin_token')  String? firstPinToken)?  $default,) {final _that = this;
switch (_that) {
case _TokenResponseDto() when $default != null:
return $default(_that.accessToken,_that.tokenType,_that.expiresIn,_that.refreshToken,_that.deviceId,_that.deviceRefresh,_that.firstPinToken);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TokenResponseDto implements TokenResponseDto {
  const _TokenResponseDto({@JsonKey(name: 'access_token') required this.accessToken, @JsonKey(name: 'token_type') required this.tokenType, @JsonKey(name: 'expires_in') required this.expiresIn, @JsonKey(name: 'refresh_token') this.refreshToken, @JsonKey(name: 'device_id') this.deviceId, @JsonKey(name: 'device_refresh') this.deviceRefresh, @JsonKey(name: 'first_pin_token') this.firstPinToken});
  factory _TokenResponseDto.fromJson(Map<String, dynamic> json) => _$TokenResponseDtoFromJson(json);

@override@JsonKey(name: 'access_token') final  String accessToken;
@override@JsonKey(name: 'token_type') final  String tokenType;
@override@JsonKey(name: 'expires_in') final  int expiresIn;
@override@JsonKey(name: 'refresh_token') final  String? refreshToken;
@override@JsonKey(name: 'device_id') final  String? deviceId;
@override@JsonKey(name: 'device_refresh') final  String? deviceRefresh;
@override@JsonKey(name: 'first_pin_token') final  String? firstPinToken;

/// Create a copy of TokenResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TokenResponseDtoCopyWith<_TokenResponseDto> get copyWith => __$TokenResponseDtoCopyWithImpl<_TokenResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TokenResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TokenResponseDto&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.tokenType, tokenType) || other.tokenType == tokenType)&&(identical(other.expiresIn, expiresIn) || other.expiresIn == expiresIn)&&(identical(other.refreshToken, refreshToken) || other.refreshToken == refreshToken)&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.deviceRefresh, deviceRefresh) || other.deviceRefresh == deviceRefresh)&&(identical(other.firstPinToken, firstPinToken) || other.firstPinToken == firstPinToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,accessToken,tokenType,expiresIn,refreshToken,deviceId,deviceRefresh,firstPinToken);

@override
String toString() {
  return 'TokenResponseDto(accessToken: $accessToken, tokenType: $tokenType, expiresIn: $expiresIn, refreshToken: $refreshToken, deviceId: $deviceId, deviceRefresh: $deviceRefresh, firstPinToken: $firstPinToken)';
}


}

/// @nodoc
abstract mixin class _$TokenResponseDtoCopyWith<$Res> implements $TokenResponseDtoCopyWith<$Res> {
  factory _$TokenResponseDtoCopyWith(_TokenResponseDto value, $Res Function(_TokenResponseDto) _then) = __$TokenResponseDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'access_token') String accessToken,@JsonKey(name: 'token_type') String tokenType,@JsonKey(name: 'expires_in') int expiresIn,@JsonKey(name: 'refresh_token') String? refreshToken,@JsonKey(name: 'device_id') String? deviceId,@JsonKey(name: 'device_refresh') String? deviceRefresh,@JsonKey(name: 'first_pin_token') String? firstPinToken
});




}
/// @nodoc
class __$TokenResponseDtoCopyWithImpl<$Res>
    implements _$TokenResponseDtoCopyWith<$Res> {
  __$TokenResponseDtoCopyWithImpl(this._self, this._then);

  final _TokenResponseDto _self;
  final $Res Function(_TokenResponseDto) _then;

/// Create a copy of TokenResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accessToken = null,Object? tokenType = null,Object? expiresIn = null,Object? refreshToken = freezed,Object? deviceId = freezed,Object? deviceRefresh = freezed,Object? firstPinToken = freezed,}) {
  return _then(_TokenResponseDto(
accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,tokenType: null == tokenType ? _self.tokenType : tokenType // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,refreshToken: freezed == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String?,deviceId: freezed == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String?,deviceRefresh: freezed == deviceRefresh ? _self.deviceRefresh : deviceRefresh // ignore: cast_nullable_to_non_nullable
as String?,firstPinToken: freezed == firstPinToken ? _self.firstPinToken : firstPinToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MemberDto {

 String get id;@JsonKey(name: 'display_name') String get displayName; String get role;@JsonKey(name: 'credential_version') int get credentialVersion;@JsonKey(name: 'pin_set') bool get pinSet; List<String> get permissions;
/// Create a copy of MemberDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberDtoCopyWith<MemberDto> get copyWith => _$MemberDtoCopyWithImpl<MemberDto>(this as MemberDto, _$identity);

  /// Serializes this MemberDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberDto&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.credentialVersion, credentialVersion) || other.credentialVersion == credentialVersion)&&(identical(other.pinSet, pinSet) || other.pinSet == pinSet)&&const DeepCollectionEquality().equals(other.permissions, permissions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,displayName,role,credentialVersion,pinSet,const DeepCollectionEquality().hash(permissions));

@override
String toString() {
  return 'MemberDto(id: $id, displayName: $displayName, role: $role, credentialVersion: $credentialVersion, pinSet: $pinSet, permissions: $permissions)';
}


}

/// @nodoc
abstract mixin class $MemberDtoCopyWith<$Res>  {
  factory $MemberDtoCopyWith(MemberDto value, $Res Function(MemberDto) _then) = _$MemberDtoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'display_name') String displayName, String role,@JsonKey(name: 'credential_version') int credentialVersion,@JsonKey(name: 'pin_set') bool pinSet, List<String> permissions
});




}
/// @nodoc
class _$MemberDtoCopyWithImpl<$Res>
    implements $MemberDtoCopyWith<$Res> {
  _$MemberDtoCopyWithImpl(this._self, this._then);

  final MemberDto _self;
  final $Res Function(MemberDto) _then;

/// Create a copy of MemberDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? displayName = null,Object? role = null,Object? credentialVersion = null,Object? pinSet = null,Object? permissions = null,}) {
  return _then(MemberDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,credentialVersion: null == credentialVersion ? _self.credentialVersion : credentialVersion // ignore: cast_nullable_to_non_nullable
as int,pinSet: null == pinSet ? _self.pinSet : pinSet // ignore: cast_nullable_to_non_nullable
as bool,permissions: null == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberDto].
extension MemberDtoPatterns on MemberDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberDto value)  $default,){
final _that = this;
switch (_that) {
case _MemberDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberDto value)?  $default,){
final _that = this;
switch (_that) {
case _MemberDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'display_name')  String displayName,  String role, @JsonKey(name: 'credential_version')  int credentialVersion, @JsonKey(name: 'pin_set')  bool pinSet,  List<String> permissions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberDto() when $default != null:
return $default(_that.id,_that.displayName,_that.role,_that.credentialVersion,_that.pinSet,_that.permissions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'display_name')  String displayName,  String role, @JsonKey(name: 'credential_version')  int credentialVersion, @JsonKey(name: 'pin_set')  bool pinSet,  List<String> permissions)  $default,) {final _that = this;
switch (_that) {
case _MemberDto():
return $default(_that.id,_that.displayName,_that.role,_that.credentialVersion,_that.pinSet,_that.permissions);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'display_name')  String displayName,  String role, @JsonKey(name: 'credential_version')  int credentialVersion, @JsonKey(name: 'pin_set')  bool pinSet,  List<String> permissions)?  $default,) {final _that = this;
switch (_that) {
case _MemberDto() when $default != null:
return $default(_that.id,_that.displayName,_that.role,_that.credentialVersion,_that.pinSet,_that.permissions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MemberDto implements MemberDto {
  const _MemberDto({required this.id, @JsonKey(name: 'display_name') required this.displayName, required this.role, @JsonKey(name: 'credential_version') required this.credentialVersion, @JsonKey(name: 'pin_set') required this.pinSet,  List<String> permissions = const <String>[]}): _permissions = permissions;
  factory _MemberDto.fromJson(Map<String, dynamic> json) => _$MemberDtoFromJson(json);

@override final  String id;
@override@JsonKey(name: 'display_name') final  String displayName;
@override final  String role;
@override@JsonKey(name: 'credential_version') final  int credentialVersion;
@override@JsonKey(name: 'pin_set') final  bool pinSet;
 final  List<String> _permissions;
@override@JsonKey() List<String> get permissions {
  if (_permissions is EqualUnmodifiableListView) return _permissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_permissions);
}


/// Create a copy of MemberDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberDtoCopyWith<_MemberDto> get copyWith => __$MemberDtoCopyWithImpl<_MemberDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MemberDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberDto&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.credentialVersion, credentialVersion) || other.credentialVersion == credentialVersion)&&(identical(other.pinSet, pinSet) || other.pinSet == pinSet)&&const DeepCollectionEquality().equals(other._permissions, _permissions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,displayName,role,credentialVersion,pinSet,const DeepCollectionEquality().hash(_permissions));

@override
String toString() {
  return 'MemberDto(id: $id, displayName: $displayName, role: $role, credentialVersion: $credentialVersion, pinSet: $pinSet, permissions: $permissions)';
}


}

/// @nodoc
abstract mixin class _$MemberDtoCopyWith<$Res> implements $MemberDtoCopyWith<$Res> {
  factory _$MemberDtoCopyWith(_MemberDto value, $Res Function(_MemberDto) _then) = __$MemberDtoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'display_name') String displayName, String role,@JsonKey(name: 'credential_version') int credentialVersion,@JsonKey(name: 'pin_set') bool pinSet, List<String> permissions
});




}
/// @nodoc
class __$MemberDtoCopyWithImpl<$Res>
    implements _$MemberDtoCopyWith<$Res> {
  __$MemberDtoCopyWithImpl(this._self, this._then);

  final _MemberDto _self;
  final $Res Function(_MemberDto) _then;

/// Create a copy of MemberDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? displayName = null,Object? role = null,Object? credentialVersion = null,Object? pinSet = null,Object? permissions = null,}) {
  return _then(_MemberDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,credentialVersion: null == credentialVersion ? _self.credentialVersion : credentialVersion // ignore: cast_nullable_to_non_nullable
as int,pinSet: null == pinSet ? _self.pinSet : pinSet // ignore: cast_nullable_to_non_nullable
as bool,permissions: null == permissions ? _self._permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$OperatorTokenDto {

@JsonKey(name: 'access_token') String get accessToken; MemberDto get member;
/// Create a copy of OperatorTokenDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OperatorTokenDtoCopyWith<OperatorTokenDto> get copyWith => _$OperatorTokenDtoCopyWithImpl<OperatorTokenDto>(this as OperatorTokenDto, _$identity);

  /// Serializes this OperatorTokenDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OperatorTokenDto&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.member, member) || other.member == member));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,accessToken,member);

@override
String toString() {
  return 'OperatorTokenDto(accessToken: $accessToken, member: $member)';
}


}

/// @nodoc
abstract mixin class $OperatorTokenDtoCopyWith<$Res>  {
  factory $OperatorTokenDtoCopyWith(OperatorTokenDto value, $Res Function(OperatorTokenDto) _then) = _$OperatorTokenDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'access_token') String accessToken, MemberDto member
});


$MemberDtoCopyWith<$Res> get member;

}
/// @nodoc
class _$OperatorTokenDtoCopyWithImpl<$Res>
    implements $OperatorTokenDtoCopyWith<$Res> {
  _$OperatorTokenDtoCopyWithImpl(this._self, this._then);

  final OperatorTokenDto _self;
  final $Res Function(OperatorTokenDto) _then;

/// Create a copy of OperatorTokenDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accessToken = null,Object? member = null,}) {
  return _then(OperatorTokenDto(
accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,member: null == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as MemberDto,
  ));
}
/// Create a copy of OperatorTokenDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberDtoCopyWith<$Res> get member {
  
  return $MemberDtoCopyWith<$Res>(_self.member, (value) {
    return _then(_self.copyWith(member: value));
  });
}
}


/// Adds pattern-matching-related methods to [OperatorTokenDto].
extension OperatorTokenDtoPatterns on OperatorTokenDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OperatorTokenDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OperatorTokenDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OperatorTokenDto value)  $default,){
final _that = this;
switch (_that) {
case _OperatorTokenDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OperatorTokenDto value)?  $default,){
final _that = this;
switch (_that) {
case _OperatorTokenDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'access_token')  String accessToken,  MemberDto member)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OperatorTokenDto() when $default != null:
return $default(_that.accessToken,_that.member);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'access_token')  String accessToken,  MemberDto member)  $default,) {final _that = this;
switch (_that) {
case _OperatorTokenDto():
return $default(_that.accessToken,_that.member);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'access_token')  String accessToken,  MemberDto member)?  $default,) {final _that = this;
switch (_that) {
case _OperatorTokenDto() when $default != null:
return $default(_that.accessToken,_that.member);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OperatorTokenDto implements OperatorTokenDto {
  const _OperatorTokenDto({@JsonKey(name: 'access_token') required this.accessToken, required this.member});
  factory _OperatorTokenDto.fromJson(Map<String, dynamic> json) => _$OperatorTokenDtoFromJson(json);

@override@JsonKey(name: 'access_token') final  String accessToken;
@override final  MemberDto member;

/// Create a copy of OperatorTokenDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OperatorTokenDtoCopyWith<_OperatorTokenDto> get copyWith => __$OperatorTokenDtoCopyWithImpl<_OperatorTokenDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OperatorTokenDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OperatorTokenDto&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.member, member) || other.member == member));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,accessToken,member);

@override
String toString() {
  return 'OperatorTokenDto(accessToken: $accessToken, member: $member)';
}


}

/// @nodoc
abstract mixin class _$OperatorTokenDtoCopyWith<$Res> implements $OperatorTokenDtoCopyWith<$Res> {
  factory _$OperatorTokenDtoCopyWith(_OperatorTokenDto value, $Res Function(_OperatorTokenDto) _then) = __$OperatorTokenDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'access_token') String accessToken, MemberDto member
});


@override $MemberDtoCopyWith<$Res> get member;

}
/// @nodoc
class __$OperatorTokenDtoCopyWithImpl<$Res>
    implements _$OperatorTokenDtoCopyWith<$Res> {
  __$OperatorTokenDtoCopyWithImpl(this._self, this._then);

  final _OperatorTokenDto _self;
  final $Res Function(_OperatorTokenDto) _then;

/// Create a copy of OperatorTokenDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accessToken = null,Object? member = null,}) {
  return _then(_OperatorTokenDto(
accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,member: null == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as MemberDto,
  ));
}

/// Create a copy of OperatorTokenDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberDtoCopyWith<$Res> get member {
  
  return $MemberDtoCopyWith<$Res>(_self.member, (value) {
    return _then(_self.copyWith(member: value));
  });
}
}


/// @nodoc
mixin _$OperatorLoginRequestDto {

@JsonKey(name: 'member_id') String get memberId; String get pin;
/// Create a copy of OperatorLoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OperatorLoginRequestDtoCopyWith<OperatorLoginRequestDto> get copyWith => _$OperatorLoginRequestDtoCopyWithImpl<OperatorLoginRequestDto>(this as OperatorLoginRequestDto, _$identity);

  /// Serializes this OperatorLoginRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OperatorLoginRequestDto&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.pin, pin) || other.pin == pin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,pin);

@override
String toString() {
  return 'OperatorLoginRequestDto(memberId: $memberId, pin: $pin)';
}


}

/// @nodoc
abstract mixin class $OperatorLoginRequestDtoCopyWith<$Res>  {
  factory $OperatorLoginRequestDtoCopyWith(OperatorLoginRequestDto value, $Res Function(OperatorLoginRequestDto) _then) = _$OperatorLoginRequestDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'member_id') String memberId, String pin
});




}
/// @nodoc
class _$OperatorLoginRequestDtoCopyWithImpl<$Res>
    implements $OperatorLoginRequestDtoCopyWith<$Res> {
  _$OperatorLoginRequestDtoCopyWithImpl(this._self, this._then);

  final OperatorLoginRequestDto _self;
  final $Res Function(OperatorLoginRequestDto) _then;

/// Create a copy of OperatorLoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? pin = null,}) {
  return _then(OperatorLoginRequestDto(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OperatorLoginRequestDto].
extension OperatorLoginRequestDtoPatterns on OperatorLoginRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OperatorLoginRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OperatorLoginRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OperatorLoginRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _OperatorLoginRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OperatorLoginRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _OperatorLoginRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'member_id')  String memberId,  String pin)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OperatorLoginRequestDto() when $default != null:
return $default(_that.memberId,_that.pin);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'member_id')  String memberId,  String pin)  $default,) {final _that = this;
switch (_that) {
case _OperatorLoginRequestDto():
return $default(_that.memberId,_that.pin);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'member_id')  String memberId,  String pin)?  $default,) {final _that = this;
switch (_that) {
case _OperatorLoginRequestDto() when $default != null:
return $default(_that.memberId,_that.pin);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OperatorLoginRequestDto implements OperatorLoginRequestDto {
  const _OperatorLoginRequestDto({@JsonKey(name: 'member_id') required this.memberId, required this.pin});
  factory _OperatorLoginRequestDto.fromJson(Map<String, dynamic> json) => _$OperatorLoginRequestDtoFromJson(json);

@override@JsonKey(name: 'member_id') final  String memberId;
@override final  String pin;

/// Create a copy of OperatorLoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OperatorLoginRequestDtoCopyWith<_OperatorLoginRequestDto> get copyWith => __$OperatorLoginRequestDtoCopyWithImpl<_OperatorLoginRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OperatorLoginRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OperatorLoginRequestDto&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.pin, pin) || other.pin == pin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,pin);

@override
String toString() {
  return 'OperatorLoginRequestDto(memberId: $memberId, pin: $pin)';
}


}

/// @nodoc
abstract mixin class _$OperatorLoginRequestDtoCopyWith<$Res> implements $OperatorLoginRequestDtoCopyWith<$Res> {
  factory _$OperatorLoginRequestDtoCopyWith(_OperatorLoginRequestDto value, $Res Function(_OperatorLoginRequestDto) _then) = __$OperatorLoginRequestDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'member_id') String memberId, String pin
});




}
/// @nodoc
class __$OperatorLoginRequestDtoCopyWithImpl<$Res>
    implements _$OperatorLoginRequestDtoCopyWith<$Res> {
  __$OperatorLoginRequestDtoCopyWithImpl(this._self, this._then);

  final _OperatorLoginRequestDto _self;
  final $Res Function(_OperatorLoginRequestDto) _then;

/// Create a copy of OperatorLoginRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? pin = null,}) {
  return _then(_OperatorLoginRequestDto(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ActivateRequestDto {

@JsonKey(name: 'member_id') String get memberId;@JsonKey(name: 'activation_code') String get activationCode; String get pin;
/// Create a copy of ActivateRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivateRequestDtoCopyWith<ActivateRequestDto> get copyWith => _$ActivateRequestDtoCopyWithImpl<ActivateRequestDto>(this as ActivateRequestDto, _$identity);

  /// Serializes this ActivateRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivateRequestDto&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.activationCode, activationCode) || other.activationCode == activationCode)&&(identical(other.pin, pin) || other.pin == pin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,activationCode,pin);

@override
String toString() {
  return 'ActivateRequestDto(memberId: $memberId, activationCode: $activationCode, pin: $pin)';
}


}

/// @nodoc
abstract mixin class $ActivateRequestDtoCopyWith<$Res>  {
  factory $ActivateRequestDtoCopyWith(ActivateRequestDto value, $Res Function(ActivateRequestDto) _then) = _$ActivateRequestDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'member_id') String memberId,@JsonKey(name: 'activation_code') String activationCode, String pin
});




}
/// @nodoc
class _$ActivateRequestDtoCopyWithImpl<$Res>
    implements $ActivateRequestDtoCopyWith<$Res> {
  _$ActivateRequestDtoCopyWithImpl(this._self, this._then);

  final ActivateRequestDto _self;
  final $Res Function(ActivateRequestDto) _then;

/// Create a copy of ActivateRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? activationCode = null,Object? pin = null,}) {
  return _then(ActivateRequestDto(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,activationCode: null == activationCode ? _self.activationCode : activationCode // ignore: cast_nullable_to_non_nullable
as String,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivateRequestDto].
extension ActivateRequestDtoPatterns on ActivateRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivateRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivateRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivateRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ActivateRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivateRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ActivateRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'member_id')  String memberId, @JsonKey(name: 'activation_code')  String activationCode,  String pin)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivateRequestDto() when $default != null:
return $default(_that.memberId,_that.activationCode,_that.pin);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'member_id')  String memberId, @JsonKey(name: 'activation_code')  String activationCode,  String pin)  $default,) {final _that = this;
switch (_that) {
case _ActivateRequestDto():
return $default(_that.memberId,_that.activationCode,_that.pin);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'member_id')  String memberId, @JsonKey(name: 'activation_code')  String activationCode,  String pin)?  $default,) {final _that = this;
switch (_that) {
case _ActivateRequestDto() when $default != null:
return $default(_that.memberId,_that.activationCode,_that.pin);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ActivateRequestDto implements ActivateRequestDto {
  const _ActivateRequestDto({@JsonKey(name: 'member_id') required this.memberId, @JsonKey(name: 'activation_code') required this.activationCode, required this.pin});
  factory _ActivateRequestDto.fromJson(Map<String, dynamic> json) => _$ActivateRequestDtoFromJson(json);

@override@JsonKey(name: 'member_id') final  String memberId;
@override@JsonKey(name: 'activation_code') final  String activationCode;
@override final  String pin;

/// Create a copy of ActivateRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivateRequestDtoCopyWith<_ActivateRequestDto> get copyWith => __$ActivateRequestDtoCopyWithImpl<_ActivateRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActivateRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivateRequestDto&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.activationCode, activationCode) || other.activationCode == activationCode)&&(identical(other.pin, pin) || other.pin == pin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,memberId,activationCode,pin);

@override
String toString() {
  return 'ActivateRequestDto(memberId: $memberId, activationCode: $activationCode, pin: $pin)';
}


}

/// @nodoc
abstract mixin class _$ActivateRequestDtoCopyWith<$Res> implements $ActivateRequestDtoCopyWith<$Res> {
  factory _$ActivateRequestDtoCopyWith(_ActivateRequestDto value, $Res Function(_ActivateRequestDto) _then) = __$ActivateRequestDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'member_id') String memberId,@JsonKey(name: 'activation_code') String activationCode, String pin
});




}
/// @nodoc
class __$ActivateRequestDtoCopyWithImpl<$Res>
    implements _$ActivateRequestDtoCopyWith<$Res> {
  __$ActivateRequestDtoCopyWithImpl(this._self, this._then);

  final _ActivateRequestDto _self;
  final $Res Function(_ActivateRequestDto) _then;

/// Create a copy of ActivateRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? activationCode = null,Object? pin = null,}) {
  return _then(_ActivateRequestDto(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,activationCode: null == activationCode ? _self.activationCode : activationCode // ignore: cast_nullable_to_non_nullable
as String,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PinInitializeRequestDto {

 String get pin;
/// Create a copy of PinInitializeRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PinInitializeRequestDtoCopyWith<PinInitializeRequestDto> get copyWith => _$PinInitializeRequestDtoCopyWithImpl<PinInitializeRequestDto>(this as PinInitializeRequestDto, _$identity);

  /// Serializes this PinInitializeRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PinInitializeRequestDto&&(identical(other.pin, pin) || other.pin == pin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,pin);

@override
String toString() {
  return 'PinInitializeRequestDto(pin: $pin)';
}


}

/// @nodoc
abstract mixin class $PinInitializeRequestDtoCopyWith<$Res>  {
  factory $PinInitializeRequestDtoCopyWith(PinInitializeRequestDto value, $Res Function(PinInitializeRequestDto) _then) = _$PinInitializeRequestDtoCopyWithImpl;
@useResult
$Res call({
 String pin
});




}
/// @nodoc
class _$PinInitializeRequestDtoCopyWithImpl<$Res>
    implements $PinInitializeRequestDtoCopyWith<$Res> {
  _$PinInitializeRequestDtoCopyWithImpl(this._self, this._then);

  final PinInitializeRequestDto _self;
  final $Res Function(PinInitializeRequestDto) _then;

/// Create a copy of PinInitializeRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pin = null,}) {
  return _then(PinInitializeRequestDto(
pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PinInitializeRequestDto].
extension PinInitializeRequestDtoPatterns on PinInitializeRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PinInitializeRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PinInitializeRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PinInitializeRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _PinInitializeRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PinInitializeRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _PinInitializeRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String pin)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PinInitializeRequestDto() when $default != null:
return $default(_that.pin);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String pin)  $default,) {final _that = this;
switch (_that) {
case _PinInitializeRequestDto():
return $default(_that.pin);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String pin)?  $default,) {final _that = this;
switch (_that) {
case _PinInitializeRequestDto() when $default != null:
return $default(_that.pin);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PinInitializeRequestDto implements PinInitializeRequestDto {
  const _PinInitializeRequestDto({required this.pin});
  factory _PinInitializeRequestDto.fromJson(Map<String, dynamic> json) => _$PinInitializeRequestDtoFromJson(json);

@override final  String pin;

/// Create a copy of PinInitializeRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PinInitializeRequestDtoCopyWith<_PinInitializeRequestDto> get copyWith => __$PinInitializeRequestDtoCopyWithImpl<_PinInitializeRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PinInitializeRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PinInitializeRequestDto&&(identical(other.pin, pin) || other.pin == pin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,pin);

@override
String toString() {
  return 'PinInitializeRequestDto(pin: $pin)';
}


}

/// @nodoc
abstract mixin class _$PinInitializeRequestDtoCopyWith<$Res> implements $PinInitializeRequestDtoCopyWith<$Res> {
  factory _$PinInitializeRequestDtoCopyWith(_PinInitializeRequestDto value, $Res Function(_PinInitializeRequestDto) _then) = __$PinInitializeRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String pin
});




}
/// @nodoc
class __$PinInitializeRequestDtoCopyWithImpl<$Res>
    implements _$PinInitializeRequestDtoCopyWith<$Res> {
  __$PinInitializeRequestDtoCopyWithImpl(this._self, this._then);

  final _PinInitializeRequestDto _self;
  final $Res Function(_PinInitializeRequestDto) _then;

/// Create a copy of PinInitializeRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pin = null,}) {
  return _then(_PinInitializeRequestDto(
pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PinChangeRequestDto {

@JsonKey(name: 'new_pin') String get newPin;@JsonKey(name: 'current_pin', includeIfNull: false) String? get currentPin;
/// Create a copy of PinChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PinChangeRequestDtoCopyWith<PinChangeRequestDto> get copyWith => _$PinChangeRequestDtoCopyWithImpl<PinChangeRequestDto>(this as PinChangeRequestDto, _$identity);

  /// Serializes this PinChangeRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PinChangeRequestDto&&(identical(other.newPin, newPin) || other.newPin == newPin)&&(identical(other.currentPin, currentPin) || other.currentPin == currentPin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,newPin,currentPin);

@override
String toString() {
  return 'PinChangeRequestDto(newPin: $newPin, currentPin: $currentPin)';
}


}

/// @nodoc
abstract mixin class $PinChangeRequestDtoCopyWith<$Res>  {
  factory $PinChangeRequestDtoCopyWith(PinChangeRequestDto value, $Res Function(PinChangeRequestDto) _then) = _$PinChangeRequestDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'new_pin') String newPin,@JsonKey(name: 'current_pin', includeIfNull: false) String? currentPin
});




}
/// @nodoc
class _$PinChangeRequestDtoCopyWithImpl<$Res>
    implements $PinChangeRequestDtoCopyWith<$Res> {
  _$PinChangeRequestDtoCopyWithImpl(this._self, this._then);

  final PinChangeRequestDto _self;
  final $Res Function(PinChangeRequestDto) _then;

/// Create a copy of PinChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? newPin = null,Object? currentPin = freezed,}) {
  return _then(PinChangeRequestDto(
newPin: null == newPin ? _self.newPin : newPin // ignore: cast_nullable_to_non_nullable
as String,currentPin: freezed == currentPin ? _self.currentPin : currentPin // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PinChangeRequestDto].
extension PinChangeRequestDtoPatterns on PinChangeRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PinChangeRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PinChangeRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PinChangeRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _PinChangeRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PinChangeRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _PinChangeRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'new_pin')  String newPin, @JsonKey(name: 'current_pin', includeIfNull: false)  String? currentPin)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PinChangeRequestDto() when $default != null:
return $default(_that.newPin,_that.currentPin);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'new_pin')  String newPin, @JsonKey(name: 'current_pin', includeIfNull: false)  String? currentPin)  $default,) {final _that = this;
switch (_that) {
case _PinChangeRequestDto():
return $default(_that.newPin,_that.currentPin);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'new_pin')  String newPin, @JsonKey(name: 'current_pin', includeIfNull: false)  String? currentPin)?  $default,) {final _that = this;
switch (_that) {
case _PinChangeRequestDto() when $default != null:
return $default(_that.newPin,_that.currentPin);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PinChangeRequestDto implements PinChangeRequestDto {
  const _PinChangeRequestDto({@JsonKey(name: 'new_pin') required this.newPin, @JsonKey(name: 'current_pin', includeIfNull: false) this.currentPin});
  factory _PinChangeRequestDto.fromJson(Map<String, dynamic> json) => _$PinChangeRequestDtoFromJson(json);

@override@JsonKey(name: 'new_pin') final  String newPin;
@override@JsonKey(name: 'current_pin', includeIfNull: false) final  String? currentPin;

/// Create a copy of PinChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PinChangeRequestDtoCopyWith<_PinChangeRequestDto> get copyWith => __$PinChangeRequestDtoCopyWithImpl<_PinChangeRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PinChangeRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PinChangeRequestDto&&(identical(other.newPin, newPin) || other.newPin == newPin)&&(identical(other.currentPin, currentPin) || other.currentPin == currentPin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,newPin,currentPin);

@override
String toString() {
  return 'PinChangeRequestDto(newPin: $newPin, currentPin: $currentPin)';
}


}

/// @nodoc
abstract mixin class _$PinChangeRequestDtoCopyWith<$Res> implements $PinChangeRequestDtoCopyWith<$Res> {
  factory _$PinChangeRequestDtoCopyWith(_PinChangeRequestDto value, $Res Function(_PinChangeRequestDto) _then) = __$PinChangeRequestDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'new_pin') String newPin,@JsonKey(name: 'current_pin', includeIfNull: false) String? currentPin
});




}
/// @nodoc
class __$PinChangeRequestDtoCopyWithImpl<$Res>
    implements _$PinChangeRequestDtoCopyWith<$Res> {
  __$PinChangeRequestDtoCopyWithImpl(this._self, this._then);

  final _PinChangeRequestDto _self;
  final $Res Function(_PinChangeRequestDto) _then;

/// Create a copy of PinChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? newPin = null,Object? currentPin = freezed,}) {
  return _then(_PinChangeRequestDto(
newPin: null == newPin ? _self.newPin : newPin // ignore: cast_nullable_to_non_nullable
as String,currentPin: freezed == currentPin ? _self.currentPin : currentPin // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ForgotPasswordRequestDto {

 String get email;
/// Create a copy of ForgotPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ForgotPasswordRequestDtoCopyWith<ForgotPasswordRequestDto> get copyWith => _$ForgotPasswordRequestDtoCopyWithImpl<ForgotPasswordRequestDto>(this as ForgotPasswordRequestDto, _$identity);

  /// Serializes this ForgotPasswordRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ForgotPasswordRequestDto&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,email);

@override
String toString() {
  return 'ForgotPasswordRequestDto(email: $email)';
}


}

/// @nodoc
abstract mixin class $ForgotPasswordRequestDtoCopyWith<$Res>  {
  factory $ForgotPasswordRequestDtoCopyWith(ForgotPasswordRequestDto value, $Res Function(ForgotPasswordRequestDto) _then) = _$ForgotPasswordRequestDtoCopyWithImpl;
@useResult
$Res call({
 String email
});




}
/// @nodoc
class _$ForgotPasswordRequestDtoCopyWithImpl<$Res>
    implements $ForgotPasswordRequestDtoCopyWith<$Res> {
  _$ForgotPasswordRequestDtoCopyWithImpl(this._self, this._then);

  final ForgotPasswordRequestDto _self;
  final $Res Function(ForgotPasswordRequestDto) _then;

/// Create a copy of ForgotPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? email = null,}) {
  return _then(ForgotPasswordRequestDto(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ForgotPasswordRequestDto].
extension ForgotPasswordRequestDtoPatterns on ForgotPasswordRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ForgotPasswordRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ForgotPasswordRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ForgotPasswordRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ForgotPasswordRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ForgotPasswordRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ForgotPasswordRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String email)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ForgotPasswordRequestDto() when $default != null:
return $default(_that.email);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String email)  $default,) {final _that = this;
switch (_that) {
case _ForgotPasswordRequestDto():
return $default(_that.email);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String email)?  $default,) {final _that = this;
switch (_that) {
case _ForgotPasswordRequestDto() when $default != null:
return $default(_that.email);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ForgotPasswordRequestDto implements ForgotPasswordRequestDto {
  const _ForgotPasswordRequestDto({required this.email});
  factory _ForgotPasswordRequestDto.fromJson(Map<String, dynamic> json) => _$ForgotPasswordRequestDtoFromJson(json);

@override final  String email;

/// Create a copy of ForgotPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ForgotPasswordRequestDtoCopyWith<_ForgotPasswordRequestDto> get copyWith => __$ForgotPasswordRequestDtoCopyWithImpl<_ForgotPasswordRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ForgotPasswordRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ForgotPasswordRequestDto&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,email);

@override
String toString() {
  return 'ForgotPasswordRequestDto(email: $email)';
}


}

/// @nodoc
abstract mixin class _$ForgotPasswordRequestDtoCopyWith<$Res> implements $ForgotPasswordRequestDtoCopyWith<$Res> {
  factory _$ForgotPasswordRequestDtoCopyWith(_ForgotPasswordRequestDto value, $Res Function(_ForgotPasswordRequestDto) _then) = __$ForgotPasswordRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String email
});




}
/// @nodoc
class __$ForgotPasswordRequestDtoCopyWithImpl<$Res>
    implements _$ForgotPasswordRequestDtoCopyWith<$Res> {
  __$ForgotPasswordRequestDtoCopyWithImpl(this._self, this._then);

  final _ForgotPasswordRequestDto _self;
  final $Res Function(_ForgotPasswordRequestDto) _then;

/// Create a copy of ForgotPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? email = null,}) {
  return _then(_ForgotPasswordRequestDto(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ResetPasswordRequestDto {

 String get token;@JsonKey(name: 'new_password') String get newPassword;
/// Create a copy of ResetPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ResetPasswordRequestDtoCopyWith<ResetPasswordRequestDto> get copyWith => _$ResetPasswordRequestDtoCopyWithImpl<ResetPasswordRequestDto>(this as ResetPasswordRequestDto, _$identity);

  /// Serializes this ResetPasswordRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ResetPasswordRequestDto&&(identical(other.token, token) || other.token == token)&&(identical(other.newPassword, newPassword) || other.newPassword == newPassword));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token,newPassword);

@override
String toString() {
  return 'ResetPasswordRequestDto(token: $token, newPassword: $newPassword)';
}


}

/// @nodoc
abstract mixin class $ResetPasswordRequestDtoCopyWith<$Res>  {
  factory $ResetPasswordRequestDtoCopyWith(ResetPasswordRequestDto value, $Res Function(ResetPasswordRequestDto) _then) = _$ResetPasswordRequestDtoCopyWithImpl;
@useResult
$Res call({
 String token,@JsonKey(name: 'new_password') String newPassword
});




}
/// @nodoc
class _$ResetPasswordRequestDtoCopyWithImpl<$Res>
    implements $ResetPasswordRequestDtoCopyWith<$Res> {
  _$ResetPasswordRequestDtoCopyWithImpl(this._self, this._then);

  final ResetPasswordRequestDto _self;
  final $Res Function(ResetPasswordRequestDto) _then;

/// Create a copy of ResetPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? token = null,Object? newPassword = null,}) {
  return _then(ResetPasswordRequestDto(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,newPassword: null == newPassword ? _self.newPassword : newPassword // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ResetPasswordRequestDto].
extension ResetPasswordRequestDtoPatterns on ResetPasswordRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ResetPasswordRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ResetPasswordRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ResetPasswordRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ResetPasswordRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ResetPasswordRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ResetPasswordRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String token, @JsonKey(name: 'new_password')  String newPassword)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ResetPasswordRequestDto() when $default != null:
return $default(_that.token,_that.newPassword);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String token, @JsonKey(name: 'new_password')  String newPassword)  $default,) {final _that = this;
switch (_that) {
case _ResetPasswordRequestDto():
return $default(_that.token,_that.newPassword);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String token, @JsonKey(name: 'new_password')  String newPassword)?  $default,) {final _that = this;
switch (_that) {
case _ResetPasswordRequestDto() when $default != null:
return $default(_that.token,_that.newPassword);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ResetPasswordRequestDto implements ResetPasswordRequestDto {
  const _ResetPasswordRequestDto({required this.token, @JsonKey(name: 'new_password') required this.newPassword});
  factory _ResetPasswordRequestDto.fromJson(Map<String, dynamic> json) => _$ResetPasswordRequestDtoFromJson(json);

@override final  String token;
@override@JsonKey(name: 'new_password') final  String newPassword;

/// Create a copy of ResetPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ResetPasswordRequestDtoCopyWith<_ResetPasswordRequestDto> get copyWith => __$ResetPasswordRequestDtoCopyWithImpl<_ResetPasswordRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ResetPasswordRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ResetPasswordRequestDto&&(identical(other.token, token) || other.token == token)&&(identical(other.newPassword, newPassword) || other.newPassword == newPassword));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token,newPassword);

@override
String toString() {
  return 'ResetPasswordRequestDto(token: $token, newPassword: $newPassword)';
}


}

/// @nodoc
abstract mixin class _$ResetPasswordRequestDtoCopyWith<$Res> implements $ResetPasswordRequestDtoCopyWith<$Res> {
  factory _$ResetPasswordRequestDtoCopyWith(_ResetPasswordRequestDto value, $Res Function(_ResetPasswordRequestDto) _then) = __$ResetPasswordRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String token,@JsonKey(name: 'new_password') String newPassword
});




}
/// @nodoc
class __$ResetPasswordRequestDtoCopyWithImpl<$Res>
    implements _$ResetPasswordRequestDtoCopyWith<$Res> {
  __$ResetPasswordRequestDtoCopyWithImpl(this._self, this._then);

  final _ResetPasswordRequestDto _self;
  final $Res Function(_ResetPasswordRequestDto) _then;

/// Create a copy of ResetPasswordRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? token = null,Object? newPassword = null,}) {
  return _then(_ResetPasswordRequestDto(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,newPassword: null == newPassword ? _self.newPassword : newPassword // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$UserMeDto {

 String get id;@JsonKey(name: 'phone_number') String get phoneNumber; String? get email;@JsonKey(name: 'display_name') String? get displayName;@JsonKey(name: 'email_verified_at') DateTime? get emailVerifiedAt;
/// Create a copy of UserMeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserMeDtoCopyWith<UserMeDto> get copyWith => _$UserMeDtoCopyWithImpl<UserMeDto>(this as UserMeDto, _$identity);

  /// Serializes this UserMeDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserMeDto&&(identical(other.id, id) || other.id == id)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.email, email) || other.email == email)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.emailVerifiedAt, emailVerifiedAt) || other.emailVerifiedAt == emailVerifiedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,phoneNumber,email,displayName,emailVerifiedAt);

@override
String toString() {
  return 'UserMeDto(id: $id, phoneNumber: $phoneNumber, email: $email, displayName: $displayName, emailVerifiedAt: $emailVerifiedAt)';
}


}

/// @nodoc
abstract mixin class $UserMeDtoCopyWith<$Res>  {
  factory $UserMeDtoCopyWith(UserMeDto value, $Res Function(UserMeDto) _then) = _$UserMeDtoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'phone_number') String phoneNumber, String? email,@JsonKey(name: 'display_name') String? displayName,@JsonKey(name: 'email_verified_at') DateTime? emailVerifiedAt
});




}
/// @nodoc
class _$UserMeDtoCopyWithImpl<$Res>
    implements $UserMeDtoCopyWith<$Res> {
  _$UserMeDtoCopyWithImpl(this._self, this._then);

  final UserMeDto _self;
  final $Res Function(UserMeDto) _then;

/// Create a copy of UserMeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? phoneNumber = null,Object? email = freezed,Object? displayName = freezed,Object? emailVerifiedAt = freezed,}) {
  return _then(UserMeDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,emailVerifiedAt: freezed == emailVerifiedAt ? _self.emailVerifiedAt : emailVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [UserMeDto].
extension UserMeDtoPatterns on UserMeDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserMeDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserMeDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserMeDto value)  $default,){
final _that = this;
switch (_that) {
case _UserMeDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserMeDto value)?  $default,){
final _that = this;
switch (_that) {
case _UserMeDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'phone_number')  String phoneNumber,  String? email, @JsonKey(name: 'display_name')  String? displayName, @JsonKey(name: 'email_verified_at')  DateTime? emailVerifiedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserMeDto() when $default != null:
return $default(_that.id,_that.phoneNumber,_that.email,_that.displayName,_that.emailVerifiedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'phone_number')  String phoneNumber,  String? email, @JsonKey(name: 'display_name')  String? displayName, @JsonKey(name: 'email_verified_at')  DateTime? emailVerifiedAt)  $default,) {final _that = this;
switch (_that) {
case _UserMeDto():
return $default(_that.id,_that.phoneNumber,_that.email,_that.displayName,_that.emailVerifiedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'phone_number')  String phoneNumber,  String? email, @JsonKey(name: 'display_name')  String? displayName, @JsonKey(name: 'email_verified_at')  DateTime? emailVerifiedAt)?  $default,) {final _that = this;
switch (_that) {
case _UserMeDto() when $default != null:
return $default(_that.id,_that.phoneNumber,_that.email,_that.displayName,_that.emailVerifiedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserMeDto implements UserMeDto {
  const _UserMeDto({required this.id, @JsonKey(name: 'phone_number') required this.phoneNumber, this.email, @JsonKey(name: 'display_name') this.displayName, @JsonKey(name: 'email_verified_at') this.emailVerifiedAt});
  factory _UserMeDto.fromJson(Map<String, dynamic> json) => _$UserMeDtoFromJson(json);

@override final  String id;
@override@JsonKey(name: 'phone_number') final  String phoneNumber;
@override final  String? email;
@override@JsonKey(name: 'display_name') final  String? displayName;
@override@JsonKey(name: 'email_verified_at') final  DateTime? emailVerifiedAt;

/// Create a copy of UserMeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserMeDtoCopyWith<_UserMeDto> get copyWith => __$UserMeDtoCopyWithImpl<_UserMeDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserMeDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserMeDto&&(identical(other.id, id) || other.id == id)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.email, email) || other.email == email)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.emailVerifiedAt, emailVerifiedAt) || other.emailVerifiedAt == emailVerifiedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,phoneNumber,email,displayName,emailVerifiedAt);

@override
String toString() {
  return 'UserMeDto(id: $id, phoneNumber: $phoneNumber, email: $email, displayName: $displayName, emailVerifiedAt: $emailVerifiedAt)';
}


}

/// @nodoc
abstract mixin class _$UserMeDtoCopyWith<$Res> implements $UserMeDtoCopyWith<$Res> {
  factory _$UserMeDtoCopyWith(_UserMeDto value, $Res Function(_UserMeDto) _then) = __$UserMeDtoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'phone_number') String phoneNumber, String? email,@JsonKey(name: 'display_name') String? displayName,@JsonKey(name: 'email_verified_at') DateTime? emailVerifiedAt
});




}
/// @nodoc
class __$UserMeDtoCopyWithImpl<$Res>
    implements _$UserMeDtoCopyWith<$Res> {
  __$UserMeDtoCopyWithImpl(this._self, this._then);

  final _UserMeDto _self;
  final $Res Function(_UserMeDto) _then;

/// Create a copy of UserMeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? phoneNumber = null,Object? email = freezed,Object? displayName = freezed,Object? emailVerifiedAt = freezed,}) {
  return _then(_UserMeDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,emailVerifiedAt: freezed == emailVerifiedAt ? _self.emailVerifiedAt : emailVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$SupportContactDto {

@JsonKey(name: 'support_contact') String? get supportContact;@JsonKey(name: 'support_whatsapp') String? get supportWhatsApp;
/// Create a copy of SupportContactDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SupportContactDtoCopyWith<SupportContactDto> get copyWith => _$SupportContactDtoCopyWithImpl<SupportContactDto>(this as SupportContactDto, _$identity);

  /// Serializes this SupportContactDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SupportContactDto&&(identical(other.supportContact, supportContact) || other.supportContact == supportContact)&&(identical(other.supportWhatsApp, supportWhatsApp) || other.supportWhatsApp == supportWhatsApp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,supportContact,supportWhatsApp);

@override
String toString() {
  return 'SupportContactDto(supportContact: $supportContact, supportWhatsApp: $supportWhatsApp)';
}


}

/// @nodoc
abstract mixin class $SupportContactDtoCopyWith<$Res>  {
  factory $SupportContactDtoCopyWith(SupportContactDto value, $Res Function(SupportContactDto) _then) = _$SupportContactDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'support_contact') String? supportContact,@JsonKey(name: 'support_whatsapp') String? supportWhatsApp
});




}
/// @nodoc
class _$SupportContactDtoCopyWithImpl<$Res>
    implements $SupportContactDtoCopyWith<$Res> {
  _$SupportContactDtoCopyWithImpl(this._self, this._then);

  final SupportContactDto _self;
  final $Res Function(SupportContactDto) _then;

/// Create a copy of SupportContactDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? supportContact = freezed,Object? supportWhatsApp = freezed,}) {
  return _then(SupportContactDto(
supportContact: freezed == supportContact ? _self.supportContact : supportContact // ignore: cast_nullable_to_non_nullable
as String?,supportWhatsApp: freezed == supportWhatsApp ? _self.supportWhatsApp : supportWhatsApp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SupportContactDto].
extension SupportContactDtoPatterns on SupportContactDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SupportContactDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SupportContactDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SupportContactDto value)  $default,){
final _that = this;
switch (_that) {
case _SupportContactDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SupportContactDto value)?  $default,){
final _that = this;
switch (_that) {
case _SupportContactDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'support_contact')  String? supportContact, @JsonKey(name: 'support_whatsapp')  String? supportWhatsApp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SupportContactDto() when $default != null:
return $default(_that.supportContact,_that.supportWhatsApp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'support_contact')  String? supportContact, @JsonKey(name: 'support_whatsapp')  String? supportWhatsApp)  $default,) {final _that = this;
switch (_that) {
case _SupportContactDto():
return $default(_that.supportContact,_that.supportWhatsApp);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'support_contact')  String? supportContact, @JsonKey(name: 'support_whatsapp')  String? supportWhatsApp)?  $default,) {final _that = this;
switch (_that) {
case _SupportContactDto() when $default != null:
return $default(_that.supportContact,_that.supportWhatsApp);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SupportContactDto implements SupportContactDto {
  const _SupportContactDto({@JsonKey(name: 'support_contact') this.supportContact, @JsonKey(name: 'support_whatsapp') this.supportWhatsApp});
  factory _SupportContactDto.fromJson(Map<String, dynamic> json) => _$SupportContactDtoFromJson(json);

@override@JsonKey(name: 'support_contact') final  String? supportContact;
@override@JsonKey(name: 'support_whatsapp') final  String? supportWhatsApp;

/// Create a copy of SupportContactDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SupportContactDtoCopyWith<_SupportContactDto> get copyWith => __$SupportContactDtoCopyWithImpl<_SupportContactDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SupportContactDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SupportContactDto&&(identical(other.supportContact, supportContact) || other.supportContact == supportContact)&&(identical(other.supportWhatsApp, supportWhatsApp) || other.supportWhatsApp == supportWhatsApp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,supportContact,supportWhatsApp);

@override
String toString() {
  return 'SupportContactDto(supportContact: $supportContact, supportWhatsApp: $supportWhatsApp)';
}


}

/// @nodoc
abstract mixin class _$SupportContactDtoCopyWith<$Res> implements $SupportContactDtoCopyWith<$Res> {
  factory _$SupportContactDtoCopyWith(_SupportContactDto value, $Res Function(_SupportContactDto) _then) = __$SupportContactDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'support_contact') String? supportContact,@JsonKey(name: 'support_whatsapp') String? supportWhatsApp
});




}
/// @nodoc
class __$SupportContactDtoCopyWithImpl<$Res>
    implements _$SupportContactDtoCopyWith<$Res> {
  __$SupportContactDtoCopyWithImpl(this._self, this._then);

  final _SupportContactDto _self;
  final $Res Function(_SupportContactDto) _then;

/// Create a copy of SupportContactDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? supportContact = freezed,Object? supportWhatsApp = freezed,}) {
  return _then(_SupportContactDto(
supportContact: freezed == supportContact ? _self.supportContact : supportContact // ignore: cast_nullable_to_non_nullable
as String?,supportWhatsApp: freezed == supportWhatsApp ? _self.supportWhatsApp : supportWhatsApp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$UserMeUpdateDto {

@JsonKey(name: 'display_name') String? get displayName;
/// Create a copy of UserMeUpdateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserMeUpdateDtoCopyWith<UserMeUpdateDto> get copyWith => _$UserMeUpdateDtoCopyWithImpl<UserMeUpdateDto>(this as UserMeUpdateDto, _$identity);

  /// Serializes this UserMeUpdateDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserMeUpdateDto&&(identical(other.displayName, displayName) || other.displayName == displayName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName);

@override
String toString() {
  return 'UserMeUpdateDto(displayName: $displayName)';
}


}

/// @nodoc
abstract mixin class $UserMeUpdateDtoCopyWith<$Res>  {
  factory $UserMeUpdateDtoCopyWith(UserMeUpdateDto value, $Res Function(UserMeUpdateDto) _then) = _$UserMeUpdateDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'display_name') String? displayName
});




}
/// @nodoc
class _$UserMeUpdateDtoCopyWithImpl<$Res>
    implements $UserMeUpdateDtoCopyWith<$Res> {
  _$UserMeUpdateDtoCopyWithImpl(this._self, this._then);

  final UserMeUpdateDto _self;
  final $Res Function(UserMeUpdateDto) _then;

/// Create a copy of UserMeUpdateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? displayName = freezed,}) {
  return _then(UserMeUpdateDto(
displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [UserMeUpdateDto].
extension UserMeUpdateDtoPatterns on UserMeUpdateDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserMeUpdateDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserMeUpdateDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserMeUpdateDto value)  $default,){
final _that = this;
switch (_that) {
case _UserMeUpdateDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserMeUpdateDto value)?  $default,){
final _that = this;
switch (_that) {
case _UserMeUpdateDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'display_name')  String? displayName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserMeUpdateDto() when $default != null:
return $default(_that.displayName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'display_name')  String? displayName)  $default,) {final _that = this;
switch (_that) {
case _UserMeUpdateDto():
return $default(_that.displayName);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'display_name')  String? displayName)?  $default,) {final _that = this;
switch (_that) {
case _UserMeUpdateDto() when $default != null:
return $default(_that.displayName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserMeUpdateDto implements UserMeUpdateDto {
  const _UserMeUpdateDto({@JsonKey(name: 'display_name') this.displayName});
  factory _UserMeUpdateDto.fromJson(Map<String, dynamic> json) => _$UserMeUpdateDtoFromJson(json);

@override@JsonKey(name: 'display_name') final  String? displayName;

/// Create a copy of UserMeUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserMeUpdateDtoCopyWith<_UserMeUpdateDto> get copyWith => __$UserMeUpdateDtoCopyWithImpl<_UserMeUpdateDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserMeUpdateDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserMeUpdateDto&&(identical(other.displayName, displayName) || other.displayName == displayName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,displayName);

@override
String toString() {
  return 'UserMeUpdateDto(displayName: $displayName)';
}


}

/// @nodoc
abstract mixin class _$UserMeUpdateDtoCopyWith<$Res> implements $UserMeUpdateDtoCopyWith<$Res> {
  factory _$UserMeUpdateDtoCopyWith(_UserMeUpdateDto value, $Res Function(_UserMeUpdateDto) _then) = __$UserMeUpdateDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'display_name') String? displayName
});




}
/// @nodoc
class __$UserMeUpdateDtoCopyWithImpl<$Res>
    implements _$UserMeUpdateDtoCopyWith<$Res> {
  __$UserMeUpdateDtoCopyWithImpl(this._self, this._then);

  final _UserMeUpdateDto _self;
  final $Res Function(_UserMeUpdateDto) _then;

/// Create a copy of UserMeUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? displayName = freezed,}) {
  return _then(_UserMeUpdateDto(
displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$UpdateEmailRequestDto {

 String get email; String get password;
/// Create a copy of UpdateEmailRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateEmailRequestDtoCopyWith<UpdateEmailRequestDto> get copyWith => _$UpdateEmailRequestDtoCopyWithImpl<UpdateEmailRequestDto>(this as UpdateEmailRequestDto, _$identity);

  /// Serializes this UpdateEmailRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateEmailRequestDto&&(identical(other.email, email) || other.email == email)&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,email,password);

@override
String toString() {
  return 'UpdateEmailRequestDto(email: $email, password: $password)';
}


}

/// @nodoc
abstract mixin class $UpdateEmailRequestDtoCopyWith<$Res>  {
  factory $UpdateEmailRequestDtoCopyWith(UpdateEmailRequestDto value, $Res Function(UpdateEmailRequestDto) _then) = _$UpdateEmailRequestDtoCopyWithImpl;
@useResult
$Res call({
 String email, String password
});




}
/// @nodoc
class _$UpdateEmailRequestDtoCopyWithImpl<$Res>
    implements $UpdateEmailRequestDtoCopyWith<$Res> {
  _$UpdateEmailRequestDtoCopyWithImpl(this._self, this._then);

  final UpdateEmailRequestDto _self;
  final $Res Function(UpdateEmailRequestDto) _then;

/// Create a copy of UpdateEmailRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? email = null,Object? password = null,}) {
  return _then(UpdateEmailRequestDto(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdateEmailRequestDto].
extension UpdateEmailRequestDtoPatterns on UpdateEmailRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdateEmailRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdateEmailRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdateEmailRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _UpdateEmailRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdateEmailRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _UpdateEmailRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String email,  String password)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdateEmailRequestDto() when $default != null:
return $default(_that.email,_that.password);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String email,  String password)  $default,) {final _that = this;
switch (_that) {
case _UpdateEmailRequestDto():
return $default(_that.email,_that.password);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String email,  String password)?  $default,) {final _that = this;
switch (_that) {
case _UpdateEmailRequestDto() when $default != null:
return $default(_that.email,_that.password);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UpdateEmailRequestDto implements UpdateEmailRequestDto {
  const _UpdateEmailRequestDto({required this.email, required this.password});
  factory _UpdateEmailRequestDto.fromJson(Map<String, dynamic> json) => _$UpdateEmailRequestDtoFromJson(json);

@override final  String email;
@override final  String password;

/// Create a copy of UpdateEmailRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateEmailRequestDtoCopyWith<_UpdateEmailRequestDto> get copyWith => __$UpdateEmailRequestDtoCopyWithImpl<_UpdateEmailRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpdateEmailRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateEmailRequestDto&&(identical(other.email, email) || other.email == email)&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,email,password);

@override
String toString() {
  return 'UpdateEmailRequestDto(email: $email, password: $password)';
}


}

/// @nodoc
abstract mixin class _$UpdateEmailRequestDtoCopyWith<$Res> implements $UpdateEmailRequestDtoCopyWith<$Res> {
  factory _$UpdateEmailRequestDtoCopyWith(_UpdateEmailRequestDto value, $Res Function(_UpdateEmailRequestDto) _then) = __$UpdateEmailRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String email, String password
});




}
/// @nodoc
class __$UpdateEmailRequestDtoCopyWithImpl<$Res>
    implements _$UpdateEmailRequestDtoCopyWith<$Res> {
  __$UpdateEmailRequestDtoCopyWithImpl(this._self, this._then);

  final _UpdateEmailRequestDto _self;
  final $Res Function(_UpdateEmailRequestDto) _then;

/// Create a copy of UpdateEmailRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? email = null,Object? password = null,}) {
  return _then(_UpdateEmailRequestDto(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$DeleteAccountRequestDto {

 String get password;
/// Create a copy of DeleteAccountRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeleteAccountRequestDtoCopyWith<DeleteAccountRequestDto> get copyWith => _$DeleteAccountRequestDtoCopyWithImpl<DeleteAccountRequestDto>(this as DeleteAccountRequestDto, _$identity);

  /// Serializes this DeleteAccountRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountRequestDto&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,password);

@override
String toString() {
  return 'DeleteAccountRequestDto(password: $password)';
}


}

/// @nodoc
abstract mixin class $DeleteAccountRequestDtoCopyWith<$Res>  {
  factory $DeleteAccountRequestDtoCopyWith(DeleteAccountRequestDto value, $Res Function(DeleteAccountRequestDto) _then) = _$DeleteAccountRequestDtoCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class _$DeleteAccountRequestDtoCopyWithImpl<$Res>
    implements $DeleteAccountRequestDtoCopyWith<$Res> {
  _$DeleteAccountRequestDtoCopyWithImpl(this._self, this._then);

  final DeleteAccountRequestDto _self;
  final $Res Function(DeleteAccountRequestDto) _then;

/// Create a copy of DeleteAccountRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? password = null,}) {
  return _then(DeleteAccountRequestDto(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DeleteAccountRequestDto].
extension DeleteAccountRequestDtoPatterns on DeleteAccountRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeleteAccountRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeleteAccountRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeleteAccountRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _DeleteAccountRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeleteAccountRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _DeleteAccountRequestDto() when $default != null:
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
case _DeleteAccountRequestDto() when $default != null:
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
case _DeleteAccountRequestDto():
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
case _DeleteAccountRequestDto() when $default != null:
return $default(_that.password);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeleteAccountRequestDto implements DeleteAccountRequestDto {
  const _DeleteAccountRequestDto({required this.password});
  factory _DeleteAccountRequestDto.fromJson(Map<String, dynamic> json) => _$DeleteAccountRequestDtoFromJson(json);

@override final  String password;

/// Create a copy of DeleteAccountRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeleteAccountRequestDtoCopyWith<_DeleteAccountRequestDto> get copyWith => __$DeleteAccountRequestDtoCopyWithImpl<_DeleteAccountRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeleteAccountRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeleteAccountRequestDto&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,password);

@override
String toString() {
  return 'DeleteAccountRequestDto(password: $password)';
}


}

/// @nodoc
abstract mixin class _$DeleteAccountRequestDtoCopyWith<$Res> implements $DeleteAccountRequestDtoCopyWith<$Res> {
  factory _$DeleteAccountRequestDtoCopyWith(_DeleteAccountRequestDto value, $Res Function(_DeleteAccountRequestDto) _then) = __$DeleteAccountRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String password
});




}
/// @nodoc
class __$DeleteAccountRequestDtoCopyWithImpl<$Res>
    implements _$DeleteAccountRequestDtoCopyWith<$Res> {
  __$DeleteAccountRequestDtoCopyWithImpl(this._self, this._then);

  final _DeleteAccountRequestDto _self;
  final $Res Function(_DeleteAccountRequestDto) _then;

/// Create a copy of DeleteAccountRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(_DeleteAccountRequestDto(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
