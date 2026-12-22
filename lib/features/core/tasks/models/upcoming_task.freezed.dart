// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'upcoming_task.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UpcomingTask {

 String get id; String get title; String? get notes; String? get scheduledDateKey; int? get scheduledStartMinutes; DateTime? get reminderAt; int? get estimatedMinutes; String? get category; String? get rolledFromDayKey; String? get sourceGoalId; bool get isCompleted; DateTime? get completedAt; String? get pushedToDayKey; int get sortOrder; DateTime? get createdAt; DateTime? get updatedAt;
/// Create a copy of UpcomingTask
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpcomingTaskCopyWith<UpcomingTask> get copyWith => _$UpcomingTaskCopyWithImpl<UpcomingTask>(this as UpcomingTask, _$identity);

  /// Serializes this UpcomingTask to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UpcomingTask;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpcomingTask&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.scheduledDateKey, _this.scheduledDateKey) || other.scheduledDateKey == _this.scheduledDateKey)&&(identical(other.scheduledStartMinutes, _this.scheduledStartMinutes) || other.scheduledStartMinutes == _this.scheduledStartMinutes)&&(identical(other.reminderAt, _this.reminderAt) || other.reminderAt == _this.reminderAt)&&(identical(other.estimatedMinutes, _this.estimatedMinutes) || other.estimatedMinutes == _this.estimatedMinutes)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.rolledFromDayKey, _this.rolledFromDayKey) || other.rolledFromDayKey == _this.rolledFromDayKey)&&(identical(other.sourceGoalId, _this.sourceGoalId) || other.sourceGoalId == _this.sourceGoalId)&&(identical(other.isCompleted, _this.isCompleted) || other.isCompleted == _this.isCompleted)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.pushedToDayKey, _this.pushedToDayKey) || other.pushedToDayKey == _this.pushedToDayKey)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UpcomingTask;
  return Object.hash(runtimeType,_this.id,_this.title,_this.notes,_this.scheduledDateKey,_this.scheduledStartMinutes,_this.reminderAt,_this.estimatedMinutes,_this.category,_this.rolledFromDayKey,_this.sourceGoalId,_this.isCompleted,_this.completedAt,_this.pushedToDayKey,_this.sortOrder,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as UpcomingTask;
  return 'UpcomingTask(id: ${_this.id}, title: ${_this.title}, notes: ${_this.notes}, scheduledDateKey: ${_this.scheduledDateKey}, scheduledStartMinutes: ${_this.scheduledStartMinutes}, reminderAt: ${_this.reminderAt}, estimatedMinutes: ${_this.estimatedMinutes}, category: ${_this.category}, rolledFromDayKey: ${_this.rolledFromDayKey}, sourceGoalId: ${_this.sourceGoalId}, isCompleted: ${_this.isCompleted}, completedAt: ${_this.completedAt}, pushedToDayKey: ${_this.pushedToDayKey}, sortOrder: ${_this.sortOrder}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $UpcomingTaskCopyWith<$Res>  {
  factory $UpcomingTaskCopyWith(UpcomingTask value, $Res Function(UpcomingTask) _then) = _$UpcomingTaskCopyWithImpl;
@useResult
$Res call({
 String id, String title, String? notes, String? scheduledDateKey, int? scheduledStartMinutes, DateTime? reminderAt, int? estimatedMinutes, String? category, String? rolledFromDayKey, String? sourceGoalId, bool isCompleted, DateTime? completedAt, String? pushedToDayKey, int sortOrder, DateTime? createdAt, DateTime? updatedAt
});




}
/// @nodoc
class _$UpcomingTaskCopyWithImpl<$Res>
    implements $UpcomingTaskCopyWith<$Res> {
  _$UpcomingTaskCopyWithImpl(this._self, this._then);

  final UpcomingTask _self;
  final $Res Function(UpcomingTask) _then;

/// Create a copy of UpcomingTask
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? notes = freezed,Object? scheduledDateKey = freezed,Object? scheduledStartMinutes = freezed,Object? reminderAt = freezed,Object? estimatedMinutes = freezed,Object? category = freezed,Object? rolledFromDayKey = freezed,Object? sourceGoalId = freezed,Object? isCompleted = null,Object? completedAt = freezed,Object? pushedToDayKey = freezed,Object? sortOrder = null,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(UpcomingTask(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,scheduledDateKey: freezed == scheduledDateKey ? _self.scheduledDateKey : scheduledDateKey // ignore: cast_nullable_to_non_nullable
as String?,scheduledStartMinutes: freezed == scheduledStartMinutes ? _self.scheduledStartMinutes : scheduledStartMinutes // ignore: cast_nullable_to_non_nullable
as int?,reminderAt: freezed == reminderAt ? _self.reminderAt : reminderAt // ignore: cast_nullable_to_non_nullable
as DateTime?,estimatedMinutes: freezed == estimatedMinutes ? _self.estimatedMinutes : estimatedMinutes // ignore: cast_nullable_to_non_nullable
as int?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,rolledFromDayKey: freezed == rolledFromDayKey ? _self.rolledFromDayKey : rolledFromDayKey // ignore: cast_nullable_to_non_nullable
as String?,sourceGoalId: freezed == sourceGoalId ? _self.sourceGoalId : sourceGoalId // ignore: cast_nullable_to_non_nullable
as String?,isCompleted: null == isCompleted ? _self.isCompleted : isCompleted // ignore: cast_nullable_to_non_nullable
as bool,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pushedToDayKey: freezed == pushedToDayKey ? _self.pushedToDayKey : pushedToDayKey // ignore: cast_nullable_to_non_nullable
as String?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [UpcomingTask].
extension UpcomingTaskPatterns on UpcomingTask {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpcomingTask value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpcomingTask() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpcomingTask value)  $default,){
final _that = this;
switch (_that) {
case _UpcomingTask():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpcomingTask value)?  $default,){
final _that = this;
switch (_that) {
case _UpcomingTask() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String? notes,  String? scheduledDateKey,  int? scheduledStartMinutes,  DateTime? reminderAt,  int? estimatedMinutes,  String? category,  String? rolledFromDayKey,  String? sourceGoalId,  bool isCompleted,  DateTime? completedAt,  String? pushedToDayKey,  int sortOrder,  DateTime? createdAt,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpcomingTask() when $default != null:
return $default(_that.id,_that.title,_that.notes,_that.scheduledDateKey,_that.scheduledStartMinutes,_that.reminderAt,_that.estimatedMinutes,_that.category,_that.rolledFromDayKey,_that.sourceGoalId,_that.isCompleted,_that.completedAt,_that.pushedToDayKey,_that.sortOrder,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String? notes,  String? scheduledDateKey,  int? scheduledStartMinutes,  DateTime? reminderAt,  int? estimatedMinutes,  String? category,  String? rolledFromDayKey,  String? sourceGoalId,  bool isCompleted,  DateTime? completedAt,  String? pushedToDayKey,  int sortOrder,  DateTime? createdAt,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _UpcomingTask():
return $default(_that.id,_that.title,_that.notes,_that.scheduledDateKey,_that.scheduledStartMinutes,_that.reminderAt,_that.estimatedMinutes,_that.category,_that.rolledFromDayKey,_that.sourceGoalId,_that.isCompleted,_that.completedAt,_that.pushedToDayKey,_that.sortOrder,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String? notes,  String? scheduledDateKey,  int? scheduledStartMinutes,  DateTime? reminderAt,  int? estimatedMinutes,  String? category,  String? rolledFromDayKey,  String? sourceGoalId,  bool isCompleted,  DateTime? completedAt,  String? pushedToDayKey,  int sortOrder,  DateTime? createdAt,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _UpcomingTask() when $default != null:
return $default(_that.id,_that.title,_that.notes,_that.scheduledDateKey,_that.scheduledStartMinutes,_that.reminderAt,_that.estimatedMinutes,_that.category,_that.rolledFromDayKey,_that.sourceGoalId,_that.isCompleted,_that.completedAt,_that.pushedToDayKey,_that.sortOrder,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UpcomingTask extends UpcomingTask {
  const _UpcomingTask({required this.id, required this.title, this.notes, this.scheduledDateKey, this.scheduledStartMinutes, this.reminderAt, this.estimatedMinutes, this.category, this.rolledFromDayKey, this.sourceGoalId, this.isCompleted = false, this.completedAt, this.pushedToDayKey, this.sortOrder = 0, this.createdAt, this.updatedAt}): super._();
  factory _UpcomingTask.fromJson(Map<String, dynamic> json) => _$UpcomingTaskFromJson(json);

@override final  String id;
@override final  String title;
@override final  String? notes;
@override final  String? scheduledDateKey;
@override final  int? scheduledStartMinutes;
@override final  DateTime? reminderAt;
@override final  int? estimatedMinutes;
@override final  String? category;
@override final  String? rolledFromDayKey;
@override final  String? sourceGoalId;
@override@JsonKey() final  bool isCompleted;
@override final  DateTime? completedAt;
@override final  String? pushedToDayKey;
@override@JsonKey() final  int sortOrder;
@override final  DateTime? createdAt;
@override final  DateTime? updatedAt;

/// Create a copy of UpcomingTask
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpcomingTaskCopyWith<_UpcomingTask> get copyWith => __$UpcomingTaskCopyWithImpl<_UpcomingTask>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpcomingTaskToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpcomingTask&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.scheduledDateKey, scheduledDateKey) || other.scheduledDateKey == scheduledDateKey)&&(identical(other.scheduledStartMinutes, scheduledStartMinutes) || other.scheduledStartMinutes == scheduledStartMinutes)&&(identical(other.reminderAt, reminderAt) || other.reminderAt == reminderAt)&&(identical(other.estimatedMinutes, estimatedMinutes) || other.estimatedMinutes == estimatedMinutes)&&(identical(other.category, category) || other.category == category)&&(identical(other.rolledFromDayKey, rolledFromDayKey) || other.rolledFromDayKey == rolledFromDayKey)&&(identical(other.sourceGoalId, sourceGoalId) || other.sourceGoalId == sourceGoalId)&&(identical(other.isCompleted, isCompleted) || other.isCompleted == isCompleted)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.pushedToDayKey, pushedToDayKey) || other.pushedToDayKey == pushedToDayKey)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,notes,scheduledDateKey,scheduledStartMinutes,reminderAt,estimatedMinutes,category,rolledFromDayKey,sourceGoalId,isCompleted,completedAt,pushedToDayKey,sortOrder,createdAt,updatedAt);
}

@override
String toString() {
    return 'UpcomingTask(id: $id, title: $title, notes: $notes, scheduledDateKey: $scheduledDateKey, scheduledStartMinutes: $scheduledStartMinutes, reminderAt: $reminderAt, estimatedMinutes: $estimatedMinutes, category: $category, rolledFromDayKey: $rolledFromDayKey, sourceGoalId: $sourceGoalId, isCompleted: $isCompleted, completedAt: $completedAt, pushedToDayKey: $pushedToDayKey, sortOrder: $sortOrder, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$UpcomingTaskCopyWith<$Res> implements $UpcomingTaskCopyWith<$Res> {
  factory _$UpcomingTaskCopyWith(_UpcomingTask value, $Res Function(_UpcomingTask) _then) = __$UpcomingTaskCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String? notes, String? scheduledDateKey, int? scheduledStartMinutes, DateTime? reminderAt, int? estimatedMinutes, String? category, String? rolledFromDayKey, String? sourceGoalId, bool isCompleted, DateTime? completedAt, String? pushedToDayKey, int sortOrder, DateTime? createdAt, DateTime? updatedAt
});




}
/// @nodoc
class __$UpcomingTaskCopyWithImpl<$Res>
    implements _$UpcomingTaskCopyWith<$Res> {
  __$UpcomingTaskCopyWithImpl(this._self, this._then);

  final _UpcomingTask _self;
  final $Res Function(_UpcomingTask) _then;

/// Create a copy of UpcomingTask
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? notes = freezed,Object? scheduledDateKey = freezed,Object? scheduledStartMinutes = freezed,Object? reminderAt = freezed,Object? estimatedMinutes = freezed,Object? category = freezed,Object? rolledFromDayKey = freezed,Object? sourceGoalId = freezed,Object? isCompleted = null,Object? completedAt = freezed,Object? pushedToDayKey = freezed,Object? sortOrder = null,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(_UpcomingTask(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,scheduledDateKey: freezed == scheduledDateKey ? _self.scheduledDateKey : scheduledDateKey // ignore: cast_nullable_to_non_nullable
as String?,scheduledStartMinutes: freezed == scheduledStartMinutes ? _self.scheduledStartMinutes : scheduledStartMinutes // ignore: cast_nullable_to_non_nullable
as int?,reminderAt: freezed == reminderAt ? _self.reminderAt : reminderAt // ignore: cast_nullable_to_non_nullable
as DateTime?,estimatedMinutes: freezed == estimatedMinutes ? _self.estimatedMinutes : estimatedMinutes // ignore: cast_nullable_to_non_nullable
as int?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,rolledFromDayKey: freezed == rolledFromDayKey ? _self.rolledFromDayKey : rolledFromDayKey // ignore: cast_nullable_to_non_nullable
as String?,sourceGoalId: freezed == sourceGoalId ? _self.sourceGoalId : sourceGoalId // ignore: cast_nullable_to_non_nullable
as String?,isCompleted: null == isCompleted ? _self.isCompleted : isCompleted // ignore: cast_nullable_to_non_nullable
as bool,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pushedToDayKey: freezed == pushedToDayKey ? _self.pushedToDayKey : pushedToDayKey // ignore: cast_nullable_to_non_nullable
as String?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
