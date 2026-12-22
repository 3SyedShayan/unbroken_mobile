// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upcoming_task.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UpcomingTask _$UpcomingTaskFromJson(Map<String, dynamic> json) =>
    _UpcomingTask(
      id: json['id'] as String,
      title: json['title'] as String,
      notes: json['notes'] as String?,
      scheduledDateKey: json['scheduledDateKey'] as String?,
      scheduledStartMinutes: (json['scheduledStartMinutes'] as num?)?.toInt(),
      reminderAt: json['reminderAt'] == null
          ? null
          : DateTime.parse(json['reminderAt'] as String),
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt(),
      category: json['category'] as String?,
      rolledFromDayKey: json['rolledFromDayKey'] as String?,
      sourceGoalId: json['sourceGoalId'] as String?,
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      pushedToDayKey: json['pushedToDayKey'] as String?,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$UpcomingTaskToJson(_UpcomingTask instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'notes': instance.notes,
      'scheduledDateKey': instance.scheduledDateKey,
      'scheduledStartMinutes': instance.scheduledStartMinutes,
      'reminderAt': instance.reminderAt?.toIso8601String(),
      'estimatedMinutes': instance.estimatedMinutes,
      'category': instance.category,
      'rolledFromDayKey': instance.rolledFromDayKey,
      'sourceGoalId': instance.sourceGoalId,
      'isCompleted': instance.isCompleted,
      'completedAt': instance.completedAt?.toIso8601String(),
      'pushedToDayKey': instance.pushedToDayKey,
      'sortOrder': instance.sortOrder,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
