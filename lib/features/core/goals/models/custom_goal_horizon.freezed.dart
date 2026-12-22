// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'custom_goal_horizon.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CustomGoalHorizon {

 String get id; String get name; String get startDateKey; String get endDateKey; String get iconKey; String get colorHex; int get sortOrder; DateTime? get createdAt; DateTime? get updatedAt;
/// Create a copy of CustomGoalHorizon
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomGoalHorizonCopyWith<CustomGoalHorizon> get copyWith => _$CustomGoalHorizonCopyWithImpl<CustomGoalHorizon>(this as CustomGoalHorizon, _$identity);

  /// Serializes this CustomGoalHorizon to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CustomGoalHorizon;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomGoalHorizon&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.startDateKey, _this.startDateKey) || other.startDateKey == _this.startDateKey)&&(identical(other.endDateKey, _this.endDateKey) || other.endDateKey == _this.endDateKey)&&(identical(other.iconKey, _this.iconKey) || other.iconKey == _this.iconKey)&&(identical(other.colorHex, _this.colorHex) || other.colorHex == _this.colorHex)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CustomGoalHorizon;
  return Object.hash(runtimeType,_this.id,_this.name,_this.startDateKey,_this.endDateKey,_this.iconKey,_this.colorHex,_this.sortOrder,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as CustomGoalHorizon;
  return 'CustomGoalHorizon(id: ${_this.id}, name: ${_this.name}, startDateKey: ${_this.startDateKey}, endDateKey: ${_this.endDateKey}, iconKey: ${_this.iconKey}, colorHex: ${_this.colorHex}, sortOrder: ${_this.sortOrder}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $CustomGoalHorizonCopyWith<$Res>  {
  factory $CustomGoalHorizonCopyWith(CustomGoalHorizon value, $Res Function(CustomGoalHorizon) _then) = _$CustomGoalHorizonCopyWithImpl;
@useResult
$Res call({
 String id, String name, String startDateKey, String endDateKey, String iconKey, String colorHex, int sortOrder, DateTime? createdAt, DateTime? updatedAt
});




}
/// @nodoc
class _$CustomGoalHorizonCopyWithImpl<$Res>
    implements $CustomGoalHorizonCopyWith<$Res> {
  _$CustomGoalHorizonCopyWithImpl(this._self, this._then);

  final CustomGoalHorizon _self;
  final $Res Function(CustomGoalHorizon) _then;

/// Create a copy of CustomGoalHorizon
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? startDateKey = null,Object? endDateKey = null,Object? iconKey = null,Object? colorHex = null,Object? sortOrder = null,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(CustomGoalHorizon(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startDateKey: null == startDateKey ? _self.startDateKey : startDateKey // ignore: cast_nullable_to_non_nullable
as String,endDateKey: null == endDateKey ? _self.endDateKey : endDateKey // ignore: cast_nullable_to_non_nullable
as String,iconKey: null == iconKey ? _self.iconKey : iconKey // ignore: cast_nullable_to_non_nullable
as String,colorHex: null == colorHex ? _self.colorHex : colorHex // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CustomGoalHorizon].
extension CustomGoalHorizonPatterns on CustomGoalHorizon {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CustomGoalHorizon value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CustomGoalHorizon() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CustomGoalHorizon value)  $default,){
final _that = this;
switch (_that) {
case _CustomGoalHorizon():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CustomGoalHorizon value)?  $default,){
final _that = this;
switch (_that) {
case _CustomGoalHorizon() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String startDateKey,  String endDateKey,  String iconKey,  String colorHex,  int sortOrder,  DateTime? createdAt,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CustomGoalHorizon() when $default != null:
return $default(_that.id,_that.name,_that.startDateKey,_that.endDateKey,_that.iconKey,_that.colorHex,_that.sortOrder,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String startDateKey,  String endDateKey,  String iconKey,  String colorHex,  int sortOrder,  DateTime? createdAt,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _CustomGoalHorizon():
return $default(_that.id,_that.name,_that.startDateKey,_that.endDateKey,_that.iconKey,_that.colorHex,_that.sortOrder,_that.createdAt,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String startDateKey,  String endDateKey,  String iconKey,  String colorHex,  int sortOrder,  DateTime? createdAt,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _CustomGoalHorizon() when $default != null:
return $default(_that.id,_that.name,_that.startDateKey,_that.endDateKey,_that.iconKey,_that.colorHex,_that.sortOrder,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CustomGoalHorizon extends CustomGoalHorizon {
  const _CustomGoalHorizon({required this.id, required this.name, required this.startDateKey, required this.endDateKey, this.iconKey = GoalHorizonStyle.defaultCustomIconKey, this.colorHex = GoalHorizonStyle.defaultCustomColorHex, this.sortOrder = 0, this.createdAt, this.updatedAt}): super._();
  factory _CustomGoalHorizon.fromJson(Map<String, dynamic> json) => _$CustomGoalHorizonFromJson(json);

@override final  String id;
@override final  String name;
@override final  String startDateKey;
@override final  String endDateKey;
@override@JsonKey() final  String iconKey;
@override@JsonKey() final  String colorHex;
@override@JsonKey() final  int sortOrder;
@override final  DateTime? createdAt;
@override final  DateTime? updatedAt;

/// Create a copy of CustomGoalHorizon
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CustomGoalHorizonCopyWith<_CustomGoalHorizon> get copyWith => __$CustomGoalHorizonCopyWithImpl<_CustomGoalHorizon>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CustomGoalHorizonToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CustomGoalHorizon&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.startDateKey, startDateKey) || other.startDateKey == startDateKey)&&(identical(other.endDateKey, endDateKey) || other.endDateKey == endDateKey)&&(identical(other.iconKey, iconKey) || other.iconKey == iconKey)&&(identical(other.colorHex, colorHex) || other.colorHex == colorHex)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,startDateKey,endDateKey,iconKey,colorHex,sortOrder,createdAt,updatedAt);
}

@override
String toString() {
    return 'CustomGoalHorizon(id: $id, name: $name, startDateKey: $startDateKey, endDateKey: $endDateKey, iconKey: $iconKey, colorHex: $colorHex, sortOrder: $sortOrder, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CustomGoalHorizonCopyWith<$Res> implements $CustomGoalHorizonCopyWith<$Res> {
  factory _$CustomGoalHorizonCopyWith(_CustomGoalHorizon value, $Res Function(_CustomGoalHorizon) _then) = __$CustomGoalHorizonCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String startDateKey, String endDateKey, String iconKey, String colorHex, int sortOrder, DateTime? createdAt, DateTime? updatedAt
});




}
/// @nodoc
class __$CustomGoalHorizonCopyWithImpl<$Res>
    implements _$CustomGoalHorizonCopyWith<$Res> {
  __$CustomGoalHorizonCopyWithImpl(this._self, this._then);

  final _CustomGoalHorizon _self;
  final $Res Function(_CustomGoalHorizon) _then;

/// Create a copy of CustomGoalHorizon
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? startDateKey = null,Object? endDateKey = null,Object? iconKey = null,Object? colorHex = null,Object? sortOrder = null,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(_CustomGoalHorizon(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startDateKey: null == startDateKey ? _self.startDateKey : startDateKey // ignore: cast_nullable_to_non_nullable
as String,endDateKey: null == endDateKey ? _self.endDateKey : endDateKey // ignore: cast_nullable_to_non_nullable
as String,iconKey: null == iconKey ? _self.iconKey : iconKey // ignore: cast_nullable_to_non_nullable
as String,colorHex: null == colorHex ? _self.colorHex : colorHex // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
