// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'goal.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Goal _$GoalFromJson(Map<String, dynamic> json) => _Goal(
  id: json['id'] as String,
  title: json['title'] as String,
  horizon:
      $enumDecodeNullable(_$GoalHorizonTypeEnumMap, json['horizon']) ??
      GoalHorizonType.weekly,
  customHorizonId: json['customHorizonId'] as String?,
  category: json['category'] as String?,
  notes: json['notes'] as String?,
  targetDateKey: json['targetDateKey'] as String?,
  isCompleted: json['isCompleted'] as bool? ?? false,
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
  sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$GoalToJson(_Goal instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'horizon': _$GoalHorizonTypeEnumMap[instance.horizon]!,
  'customHorizonId': instance.customHorizonId,
  'category': instance.category,
  'notes': instance.notes,
  'targetDateKey': instance.targetDateKey,
  'isCompleted': instance.isCompleted,
  'completedAt': instance.completedAt?.toIso8601String(),
  'sortOrder': instance.sortOrder,
  'createdAt': instance.createdAt?.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
};

const _$GoalHorizonTypeEnumMap = {
  GoalHorizonType.weekly: 'weekly',
  GoalHorizonType.monthly: 'monthly',
  GoalHorizonType.custom: 'custom',
};
