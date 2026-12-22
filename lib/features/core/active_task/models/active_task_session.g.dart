// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_task_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ActiveTaskSession _$ActiveTaskSessionFromJson(Map<String, dynamic> json) =>
    _ActiveTaskSession(
      taskId: json['taskId'] as String,
      taskTitle: json['taskTitle'] as String,
      dayKey: json['dayKey'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      targetEndAt: json['targetEndAt'] == null
          ? null
          : DateTime.parse(json['targetEndAt'] as String),
      remainingSecondsWhenPaused: (json['remainingSecondsWhenPaused'] as num?)
          ?.toInt(),
      isPaused: json['isPaused'] as bool? ?? false,
      completionAlert:
          $enumDecodeNullable(
            _$TimerCompletionAlertEnumMap,
            json['completionAlert'],
          ) ??
          TimerCompletionAlert.notification,
      hasCompleted: json['hasCompleted'] as bool? ?? false,
      startedOnDeviceId: json['startedOnDeviceId'] as String? ?? '',
      startedOnPlatform: json['startedOnPlatform'] as String? ?? '',
    );

Map<String, dynamic> _$ActiveTaskSessionToJson(
  _ActiveTaskSession instance,
) => <String, dynamic>{
  'taskId': instance.taskId,
  'taskTitle': instance.taskTitle,
  'dayKey': instance.dayKey,
  'startedAt': instance.startedAt.toIso8601String(),
  'durationSeconds': instance.durationSeconds,
  'targetEndAt': instance.targetEndAt?.toIso8601String(),
  'remainingSecondsWhenPaused': instance.remainingSecondsWhenPaused,
  'isPaused': instance.isPaused,
  'completionAlert': _$TimerCompletionAlertEnumMap[instance.completionAlert]!,
  'hasCompleted': instance.hasCompleted,
  'startedOnDeviceId': instance.startedOnDeviceId,
  'startedOnPlatform': instance.startedOnPlatform,
};

const _$TimerCompletionAlertEnumMap = {
  TimerCompletionAlert.notification: 'notification',
  TimerCompletionAlert.alarm: 'alarm',
};
