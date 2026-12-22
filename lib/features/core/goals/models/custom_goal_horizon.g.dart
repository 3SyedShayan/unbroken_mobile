// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'custom_goal_horizon.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CustomGoalHorizon _$CustomGoalHorizonFromJson(Map<String, dynamic> json) =>
    _CustomGoalHorizon(
      id: json['id'] as String,
      name: json['name'] as String,
      startDateKey: json['startDateKey'] as String,
      endDateKey: json['endDateKey'] as String,
      iconKey:
          json['iconKey'] as String? ?? GoalHorizonStyle.defaultCustomIconKey,
      colorHex:
          json['colorHex'] as String? ?? GoalHorizonStyle.defaultCustomColorHex,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$CustomGoalHorizonToJson(_CustomGoalHorizon instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'startDateKey': instance.startDateKey,
      'endDateKey': instance.endDateKey,
      'iconKey': instance.iconKey,
      'colorHex': instance.colorHex,
      'sortOrder': instance.sortOrder,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
