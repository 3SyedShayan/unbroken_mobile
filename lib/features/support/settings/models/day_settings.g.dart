// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DaySettings _$DaySettingsFromJson(Map<String, dynamic> json) => _DaySettings(
  dayEndHour: (json['dayEndHour'] as num?)?.toInt() ?? 3,
  atRiskWindowHours: (json['atRiskWindowHours'] as num?)?.toInt() ?? 4,
  habitOrder:
      (json['habitOrder'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  weekStartMonday: json['weekStartMonday'] as bool? ?? false,
  hasOnboarded: json['hasOnboarded'] as bool? ?? false,
  didCheckInOnce: json['didCheckInOnce'] as bool? ?? false,
  sinkCompletedHabits: json['sinkCompletedHabits'] as bool? ?? true,
  unfinishedTasksAction:
      $enumDecodeNullable(
        _$UnfinishedTasksActionEnumMap,
        json['unfinishedTasksAction'],
      ) ??
      UnfinishedTasksAction.sendToTasks,
  streakSounds: json['streakSounds'] as bool? ?? true,
  reminders: json['reminders'] as bool? ?? false,
  notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
  scheduledTaskNotificationsEnabled:
      json['scheduledTaskNotificationsEnabled'] as bool? ?? true,
  taskRemindersEnabled: json['taskRemindersEnabled'] as bool? ?? true,
  habitRemindersEnabled: json['habitRemindersEnabled'] as bool? ?? true,
  morningReminderEnabled: json['morningReminderEnabled'] as bool? ?? false,
  morningReminderTime: json['morningReminderTime'] as String? ?? '09:00',
  nightReminderEnabled: json['nightReminderEnabled'] as bool? ?? false,
  nightReminderTime: json['nightReminderTime'] as String? ?? '21:00',
  activeTaskOngoingEnabled: json['activeTaskOngoingEnabled'] as bool? ?? true,
  activeTaskTimerAlertsEnabled:
      json['activeTaskTimerAlertsEnabled'] as bool? ?? true,
  progressRange: json['progressRange'] as String? ?? '1m',
  themeMode: json['themeMode'] as String? ?? 'system',
  earlyEndedDayKey: json['earlyEndedDayKey'] as String?,
  sleepTimeMinutes: (json['sleepTimeMinutes'] as num?)?.toInt() ?? 23 * 60,
  wakeTimeMinutes: (json['wakeTimeMinutes'] as num?)?.toInt() ?? 7 * 60,
  schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$DaySettingsToJson(_DaySettings instance) =>
    <String, dynamic>{
      'dayEndHour': instance.dayEndHour,
      'atRiskWindowHours': instance.atRiskWindowHours,
      'habitOrder': instance.habitOrder,
      'weekStartMonday': instance.weekStartMonday,
      'hasOnboarded': instance.hasOnboarded,
      'didCheckInOnce': instance.didCheckInOnce,
      'sinkCompletedHabits': instance.sinkCompletedHabits,
      'unfinishedTasksAction':
          _$UnfinishedTasksActionEnumMap[instance.unfinishedTasksAction]!,
      'streakSounds': instance.streakSounds,
      'reminders': instance.reminders,
      'notificationsEnabled': instance.notificationsEnabled,
      'scheduledTaskNotificationsEnabled':
          instance.scheduledTaskNotificationsEnabled,
      'taskRemindersEnabled': instance.taskRemindersEnabled,
      'habitRemindersEnabled': instance.habitRemindersEnabled,
      'morningReminderEnabled': instance.morningReminderEnabled,
      'morningReminderTime': instance.morningReminderTime,
      'nightReminderEnabled': instance.nightReminderEnabled,
      'nightReminderTime': instance.nightReminderTime,
      'activeTaskOngoingEnabled': instance.activeTaskOngoingEnabled,
      'activeTaskTimerAlertsEnabled': instance.activeTaskTimerAlertsEnabled,
      'progressRange': instance.progressRange,
      'themeMode': instance.themeMode,
      'earlyEndedDayKey': instance.earlyEndedDayKey,
      'sleepTimeMinutes': instance.sleepTimeMinutes,
      'wakeTimeMinutes': instance.wakeTimeMinutes,
      'schemaVersion': instance.schemaVersion,
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

const _$UnfinishedTasksActionEnumMap = {
  UnfinishedTasksAction.sendToTasks: 'sendToTasks',
  UnfinishedTasksAction.rolloverToToday: 'rolloverToToday',
  UnfinishedTasksAction.off: 'off',
};
