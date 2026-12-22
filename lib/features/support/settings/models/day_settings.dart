import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:unbroken_mobile/features/support/settings/domain/unfinished_tasks_action.dart';

part 'day_settings.freezed.dart';
part 'day_settings.g.dart';

@freezed
abstract class DaySettings with _$DaySettings {
  const DaySettings._();

  const factory DaySettings({
    @Default(3) int dayEndHour,
    @Default(4) int atRiskWindowHours,
    @Default(<String>[]) List<String> habitOrder,
    @Default(false) bool weekStartMonday,
    @Default(false) bool hasOnboarded,
    @Default(false) bool didCheckInOnce,
    @Default(true) bool sinkCompletedHabits,
    @Default(UnfinishedTasksAction.sendToTasks)
    UnfinishedTasksAction unfinishedTasksAction,
    @Default(true) bool streakSounds,
    @Default(false) bool reminders,
    @Default(true) bool notificationsEnabled,
    @Default(true) bool scheduledTaskNotificationsEnabled,
    @Default(true) bool taskRemindersEnabled,
    @Default(true) bool habitRemindersEnabled,
    @Default(false) bool morningReminderEnabled,
    @Default('09:00') String morningReminderTime,
    @Default(false) bool nightReminderEnabled,
    @Default('21:00') String nightReminderTime,
    @Default(true) bool activeTaskOngoingEnabled,
    @Default(true) bool activeTaskTimerAlertsEnabled,
    @Default('1m') String progressRange,
    @Default('system') String themeMode,
    String? earlyEndedDayKey,
    @Default(23 * 60) int sleepTimeMinutes,
    @Default(7 * 60) int wakeTimeMinutes,
    @Default(1) int schemaVersion,
    DateTime? updatedAt,
  }) = _DaySettings;

  factory DaySettings.fromJson(Map<String, dynamic> json) =>
      _$DaySettingsFromJson(json);

  bool get effectiveMorningReminderEnabled =>
      notificationsEnabled && morningReminderEnabled;

  bool get effectiveNightReminderEnabled =>
      notificationsEnabled && nightReminderEnabled;

  bool get effectiveScheduledTaskNotificationsEnabled =>
      notificationsEnabled && scheduledTaskNotificationsEnabled;

  bool get effectiveTaskRemindersEnabled =>
      notificationsEnabled && taskRemindersEnabled;

  bool get effectiveHabitRemindersEnabled =>
      notificationsEnabled && habitRemindersEnabled;

  bool get effectiveActiveTaskOngoingEnabled =>
      notificationsEnabled && activeTaskOngoingEnabled;

  bool get effectiveActiveTaskTimerAlertsEnabled =>
      notificationsEnabled && activeTaskTimerAlertsEnabled;

  int get enabledNotificationCategoryCount => [
    scheduledTaskNotificationsEnabled,
    taskRemindersEnabled,
    habitRemindersEnabled,
    morningReminderEnabled,
    nightReminderEnabled,
    activeTaskOngoingEnabled,
    activeTaskTimerAlertsEnabled,
  ].where((enabled) => enabled).length;

  /// Returns the start-of-day for the logical day containing [date].
  /// With [dayEndHour] == 3, 2026-11-14 01:30 belongs to logical day 2026-11-13.
  DateTime logicalDay(DateTime date) {
    final startOfCalendarDay = DateTime(date.year, date.month, date.day);
    final boundary =
        DateTime(date.year, date.month, date.day, dayEndHour, 0, 0);
    if (date.isBefore(boundary)) {
      return DateTime(date.year, date.month, date.day - 1);
    }
    return startOfCalendarDay;
  }

  /// The exact moment the given logical day ends.
  DateTime endOfLogicalDay(DateTime day) {
    return DateTime(day.year, day.month, day.day + 1, dayEndHour, 0, 0);
  }

  /// Canonical 'YYYY-MM-DD' day key for the logical day containing [date].
  String logicalDayKey(DateTime date) {
    return dayKey(logicalDay(date));
  }

  /// Earliest hour of a logical day when the user may end the day early (11:00 PM).
  static const int earlyEndStartHour = 23;

  /// Whether [now] falls within the allowed End Day Early window (11:00 PM
  /// through the end of the current logical day at [dayEndHour]).
  bool canEndDayEarly(DateTime now) {
    final natural = logicalDay(now);
    final earliest = DateTime(
      natural.year,
      natural.month,
      natural.day,
      earlyEndStartHour,
    );
    return !now.isBefore(earliest);
  }

  /// Whether [date]'s natural logical day has been ended early to plan tomorrow.
  bool isDayEndedEarly(DateTime date) =>
      earlyEndedDayKey != null && logicalDayKey(date) == earlyEndedDayKey;

  /// The currently active dashboard/planning day for [now].
  /// Advances +1 calendar day while [isDayEndedEarly(now)] is true and
  /// automatically resets to normal once the next logical day naturally starts.
  DateTime activeDay(DateTime now) {
    final natural = logicalDay(now);
    if (isDayEndedEarly(now)) {
      return DateTime(natural.year, natural.month, natural.day + 1);
    }
    return natural;
  }

  /// Canonical 'YYYY-MM-DD' key for [activeDay(now)].
  String activeDayKey(DateTime now) => dayKey(activeDay(now));

  /// Formats a start-of-day DateTime as 'YYYY-MM-DD'.
  static String dayKey(DateTime day) {
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a 'YYYY-MM-DD' string to start of day DateTime.
  static DateTime? startOfDay(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }
}

