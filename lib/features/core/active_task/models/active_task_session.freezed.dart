// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'active_task_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ActiveTaskSession {

 String get taskId; String get taskTitle; String get dayKey; DateTime get startedAt; int? get durationSeconds; DateTime? get targetEndAt; int? get remainingSecondsWhenPaused; bool get isPaused; TimerCompletionAlert get completionAlert; bool get hasCompleted; String get startedOnDeviceId; String get startedOnPlatform;
/// Create a copy of ActiveTaskSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActiveTaskSessionCopyWith<ActiveTaskSession> get copyWith => _$ActiveTaskSessionCopyWithImpl<ActiveTaskSession>(this as ActiveTaskSession, _$identity);

  /// Serializes this ActiveTaskSession to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ActiveTaskSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActiveTaskSession&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.taskTitle, _this.taskTitle) || other.taskTitle == _this.taskTitle)&&(identical(other.dayKey, _this.dayKey) || other.dayKey == _this.dayKey)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.durationSeconds, _this.durationSeconds) || other.durationSeconds == _this.durationSeconds)&&(identical(other.targetEndAt, _this.targetEndAt) || other.targetEndAt == _this.targetEndAt)&&(identical(other.remainingSecondsWhenPaused, _this.remainingSecondsWhenPaused) || other.remainingSecondsWhenPaused == _this.remainingSecondsWhenPaused)&&(identical(other.isPaused, _this.isPaused) || other.isPaused == _this.isPaused)&&(identical(other.completionAlert, _this.completionAlert) || other.completionAlert == _this.completionAlert)&&(identical(other.hasCompleted, _this.hasCompleted) || other.hasCompleted == _this.hasCompleted)&&(identical(other.startedOnDeviceId, _this.startedOnDeviceId) || other.startedOnDeviceId == _this.startedOnDeviceId)&&(identical(other.startedOnPlatform, _this.startedOnPlatform) || other.startedOnPlatform == _this.startedOnPlatform));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ActiveTaskSession;
  return Object.hash(runtimeType,_this.taskId,_this.taskTitle,_this.dayKey,_this.startedAt,_this.durationSeconds,_this.targetEndAt,_this.remainingSecondsWhenPaused,_this.isPaused,_this.completionAlert,_this.hasCompleted,_this.startedOnDeviceId,_this.startedOnPlatform);
}

@override
String toString() {
  final _this = this as ActiveTaskSession;
  return 'ActiveTaskSession(taskId: ${_this.taskId}, taskTitle: ${_this.taskTitle}, dayKey: ${_this.dayKey}, startedAt: ${_this.startedAt}, durationSeconds: ${_this.durationSeconds}, targetEndAt: ${_this.targetEndAt}, remainingSecondsWhenPaused: ${_this.remainingSecondsWhenPaused}, isPaused: ${_this.isPaused}, completionAlert: ${_this.completionAlert}, hasCompleted: ${_this.hasCompleted}, startedOnDeviceId: ${_this.startedOnDeviceId}, startedOnPlatform: ${_this.startedOnPlatform})';
}


}

/// @nodoc
abstract mixin class $ActiveTaskSessionCopyWith<$Res>  {
  factory $ActiveTaskSessionCopyWith(ActiveTaskSession value, $Res Function(ActiveTaskSession) _then) = _$ActiveTaskSessionCopyWithImpl;
@useResult
$Res call({
 String taskId, String taskTitle, String dayKey, DateTime startedAt, int? durationSeconds, DateTime? targetEndAt, int? remainingSecondsWhenPaused, bool isPaused, TimerCompletionAlert completionAlert, bool hasCompleted, String startedOnDeviceId, String startedOnPlatform
});




}
/// @nodoc
class _$ActiveTaskSessionCopyWithImpl<$Res>
    implements $ActiveTaskSessionCopyWith<$Res> {
  _$ActiveTaskSessionCopyWithImpl(this._self, this._then);

  final ActiveTaskSession _self;
  final $Res Function(ActiveTaskSession) _then;

/// Create a copy of ActiveTaskSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? taskId = null,Object? taskTitle = null,Object? dayKey = null,Object? startedAt = null,Object? durationSeconds = freezed,Object? targetEndAt = freezed,Object? remainingSecondsWhenPaused = freezed,Object? isPaused = null,Object? completionAlert = null,Object? hasCompleted = null,Object? startedOnDeviceId = null,Object? startedOnPlatform = null,}) {
  return _then(ActiveTaskSession(
taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,taskTitle: null == taskTitle ? _self.taskTitle : taskTitle // ignore: cast_nullable_to_non_nullable
as String,dayKey: null == dayKey ? _self.dayKey : dayKey // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,durationSeconds: freezed == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int?,targetEndAt: freezed == targetEndAt ? _self.targetEndAt : targetEndAt // ignore: cast_nullable_to_non_nullable
as DateTime?,remainingSecondsWhenPaused: freezed == remainingSecondsWhenPaused ? _self.remainingSecondsWhenPaused : remainingSecondsWhenPaused // ignore: cast_nullable_to_non_nullable
as int?,isPaused: null == isPaused ? _self.isPaused : isPaused // ignore: cast_nullable_to_non_nullable
as bool,completionAlert: null == completionAlert ? _self.completionAlert : completionAlert // ignore: cast_nullable_to_non_nullable
as TimerCompletionAlert,hasCompleted: null == hasCompleted ? _self.hasCompleted : hasCompleted // ignore: cast_nullable_to_non_nullable
as bool,startedOnDeviceId: null == startedOnDeviceId ? _self.startedOnDeviceId : startedOnDeviceId // ignore: cast_nullable_to_non_nullable
as String,startedOnPlatform: null == startedOnPlatform ? _self.startedOnPlatform : startedOnPlatform // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ActiveTaskSession].
extension ActiveTaskSessionPatterns on ActiveTaskSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActiveTaskSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActiveTaskSession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActiveTaskSession value)  $default,){
final _that = this;
switch (_that) {
case _ActiveTaskSession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActiveTaskSession value)?  $default,){
final _that = this;
switch (_that) {
case _ActiveTaskSession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String taskId,  String taskTitle,  String dayKey,  DateTime startedAt,  int? durationSeconds,  DateTime? targetEndAt,  int? remainingSecondsWhenPaused,  bool isPaused,  TimerCompletionAlert completionAlert,  bool hasCompleted,  String startedOnDeviceId,  String startedOnPlatform)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActiveTaskSession() when $default != null:
return $default(_that.taskId,_that.taskTitle,_that.dayKey,_that.startedAt,_that.durationSeconds,_that.targetEndAt,_that.remainingSecondsWhenPaused,_that.isPaused,_that.completionAlert,_that.hasCompleted,_that.startedOnDeviceId,_that.startedOnPlatform);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String taskId,  String taskTitle,  String dayKey,  DateTime startedAt,  int? durationSeconds,  DateTime? targetEndAt,  int? remainingSecondsWhenPaused,  bool isPaused,  TimerCompletionAlert completionAlert,  bool hasCompleted,  String startedOnDeviceId,  String startedOnPlatform)  $default,) {final _that = this;
switch (_that) {
case _ActiveTaskSession():
return $default(_that.taskId,_that.taskTitle,_that.dayKey,_that.startedAt,_that.durationSeconds,_that.targetEndAt,_that.remainingSecondsWhenPaused,_that.isPaused,_that.completionAlert,_that.hasCompleted,_that.startedOnDeviceId,_that.startedOnPlatform);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String taskId,  String taskTitle,  String dayKey,  DateTime startedAt,  int? durationSeconds,  DateTime? targetEndAt,  int? remainingSecondsWhenPaused,  bool isPaused,  TimerCompletionAlert completionAlert,  bool hasCompleted,  String startedOnDeviceId,  String startedOnPlatform)?  $default,) {final _that = this;
switch (_that) {
case _ActiveTaskSession() when $default != null:
return $default(_that.taskId,_that.taskTitle,_that.dayKey,_that.startedAt,_that.durationSeconds,_that.targetEndAt,_that.remainingSecondsWhenPaused,_that.isPaused,_that.completionAlert,_that.hasCompleted,_that.startedOnDeviceId,_that.startedOnPlatform);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ActiveTaskSession extends ActiveTaskSession {
  const _ActiveTaskSession({required this.taskId, required this.taskTitle, required this.dayKey, required this.startedAt, this.durationSeconds, this.targetEndAt, this.remainingSecondsWhenPaused, this.isPaused = false, this.completionAlert = TimerCompletionAlert.notification, this.hasCompleted = false, this.startedOnDeviceId = '', this.startedOnPlatform = ''}): super._();
  factory _ActiveTaskSession.fromJson(Map<String, dynamic> json) => _$ActiveTaskSessionFromJson(json);

@override final  String taskId;
@override final  String taskTitle;
@override final  String dayKey;
@override final  DateTime startedAt;
@override final  int? durationSeconds;
@override final  DateTime? targetEndAt;
@override final  int? remainingSecondsWhenPaused;
@override@JsonKey() final  bool isPaused;
@override@JsonKey() final  TimerCompletionAlert completionAlert;
@override@JsonKey() final  bool hasCompleted;
@override@JsonKey() final  String startedOnDeviceId;
@override@JsonKey() final  String startedOnPlatform;

/// Create a copy of ActiveTaskSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActiveTaskSessionCopyWith<_ActiveTaskSession> get copyWith => __$ActiveTaskSessionCopyWithImpl<_ActiveTaskSession>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActiveTaskSessionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActiveTaskSession&&(identical(other.taskId, taskId) || other.taskId == taskId)&&(identical(other.taskTitle, taskTitle) || other.taskTitle == taskTitle)&&(identical(other.dayKey, dayKey) || other.dayKey == dayKey)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.durationSeconds, durationSeconds) || other.durationSeconds == durationSeconds)&&(identical(other.targetEndAt, targetEndAt) || other.targetEndAt == targetEndAt)&&(identical(other.remainingSecondsWhenPaused, remainingSecondsWhenPaused) || other.remainingSecondsWhenPaused == remainingSecondsWhenPaused)&&(identical(other.isPaused, isPaused) || other.isPaused == isPaused)&&(identical(other.completionAlert, completionAlert) || other.completionAlert == completionAlert)&&(identical(other.hasCompleted, hasCompleted) || other.hasCompleted == hasCompleted)&&(identical(other.startedOnDeviceId, startedOnDeviceId) || other.startedOnDeviceId == startedOnDeviceId)&&(identical(other.startedOnPlatform, startedOnPlatform) || other.startedOnPlatform == startedOnPlatform));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,taskId,taskTitle,dayKey,startedAt,durationSeconds,targetEndAt,remainingSecondsWhenPaused,isPaused,completionAlert,hasCompleted,startedOnDeviceId,startedOnPlatform);
}

@override
String toString() {
    return 'ActiveTaskSession(taskId: $taskId, taskTitle: $taskTitle, dayKey: $dayKey, startedAt: $startedAt, durationSeconds: $durationSeconds, targetEndAt: $targetEndAt, remainingSecondsWhenPaused: $remainingSecondsWhenPaused, isPaused: $isPaused, completionAlert: $completionAlert, hasCompleted: $hasCompleted, startedOnDeviceId: $startedOnDeviceId, startedOnPlatform: $startedOnPlatform)';
}


}

/// @nodoc
abstract mixin class _$ActiveTaskSessionCopyWith<$Res> implements $ActiveTaskSessionCopyWith<$Res> {
  factory _$ActiveTaskSessionCopyWith(_ActiveTaskSession value, $Res Function(_ActiveTaskSession) _then) = __$ActiveTaskSessionCopyWithImpl;
@override @useResult
$Res call({
 String taskId, String taskTitle, String dayKey, DateTime startedAt, int? durationSeconds, DateTime? targetEndAt, int? remainingSecondsWhenPaused, bool isPaused, TimerCompletionAlert completionAlert, bool hasCompleted, String startedOnDeviceId, String startedOnPlatform
});




}
/// @nodoc
class __$ActiveTaskSessionCopyWithImpl<$Res>
    implements _$ActiveTaskSessionCopyWith<$Res> {
  __$ActiveTaskSessionCopyWithImpl(this._self, this._then);

  final _ActiveTaskSession _self;
  final $Res Function(_ActiveTaskSession) _then;

/// Create a copy of ActiveTaskSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? taskId = null,Object? taskTitle = null,Object? dayKey = null,Object? startedAt = null,Object? durationSeconds = freezed,Object? targetEndAt = freezed,Object? remainingSecondsWhenPaused = freezed,Object? isPaused = null,Object? completionAlert = null,Object? hasCompleted = null,Object? startedOnDeviceId = null,Object? startedOnPlatform = null,}) {
  return _then(_ActiveTaskSession(
taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,taskTitle: null == taskTitle ? _self.taskTitle : taskTitle // ignore: cast_nullable_to_non_nullable
as String,dayKey: null == dayKey ? _self.dayKey : dayKey // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,durationSeconds: freezed == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int?,targetEndAt: freezed == targetEndAt ? _self.targetEndAt : targetEndAt // ignore: cast_nullable_to_non_nullable
as DateTime?,remainingSecondsWhenPaused: freezed == remainingSecondsWhenPaused ? _self.remainingSecondsWhenPaused : remainingSecondsWhenPaused // ignore: cast_nullable_to_non_nullable
as int?,isPaused: null == isPaused ? _self.isPaused : isPaused // ignore: cast_nullable_to_non_nullable
as bool,completionAlert: null == completionAlert ? _self.completionAlert : completionAlert // ignore: cast_nullable_to_non_nullable
as TimerCompletionAlert,hasCompleted: null == hasCompleted ? _self.hasCompleted : hasCompleted // ignore: cast_nullable_to_non_nullable
as bool,startedOnDeviceId: null == startedOnDeviceId ? _self.startedOnDeviceId : startedOnDeviceId // ignore: cast_nullable_to_non_nullable
as String,startedOnPlatform: null == startedOnPlatform ? _self.startedOnPlatform : startedOnPlatform // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
