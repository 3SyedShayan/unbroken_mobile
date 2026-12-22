import 'package:intl/intl.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

class UpNextBlock {
  final UpcomingTask? task;
  final Habit? habit;
  final DateTime startAt;
  final DateTime endAt;
  final bool isCurrent;

  const UpNextBlock({
    this.task,
    this.habit,
    required this.startAt,
    required this.endAt,
    required this.isCurrent,
  }) : assert(task != null || habit != null, 'Either task or habit must be set');

  bool get isHabit => habit != null;
  String get title => habit?.name ?? task?.title ?? '';
  int? get scheduledStartMinutes =>
      habit?.scheduledStartMinutes ?? task?.scheduledStartMinutes;
  int? get estimatedMinutes =>
      habit?.estimatedMinutes ?? task?.estimatedMinutes;
}

class TimelineBlockLayout {
  final UpcomingTask task;
  final int logicalStartOffsetMinutes;
  final int durationMinutes;
  final int displayDurationMinutes;

  const TimelineBlockLayout({
    required this.task,
    required this.logicalStartOffsetMinutes,
    required this.durationMinutes,
    required this.displayDurationMinutes,
  });
}

class HabitTimelineBlockLayout {
  final Habit habit;
  final int logicalStartOffsetMinutes;
  final int durationMinutes;
  final int displayDurationMinutes;
  final bool isCompleted;

  const HabitTimelineBlockLayout({
    required this.habit,
    required this.logicalStartOffsetMinutes,
    required this.durationMinutes,
    required this.displayDurationMinutes,
    required this.isCompleted,
  });
}

class AutoFillAssignment {
  final UpcomingTask task;
  final int startMinutes;

  const AutoFillAssignment({
    required this.task,
    required this.startMinutes,
  });
}

class ShiftChainResult {
  final List<AutoFillAssignment> shifts;
  final int deltaMinutes;
  final bool crossesSleepTime;

  const ShiftChainResult({
    required this.shifts,
    required this.deltaMinutes,
    required this.crossesSleepTime,
  });
}

abstract final class DaySchedulePlanner {
  const DaySchedulePlanner._();

  static const int minStartMinutes = 0;
  static const int maxStartMinutes = 1439;
  static const int defaultBlockDurationMinutes = 30;
  static const int slotIncrementMinutes = 15;
  static const int upNextWindowMinutes = 60;

  static int? sanitizeStartMinutes(int? raw) {
    if (raw == null || raw < minStartMinutes || raw > maxStartMinutes) {
      return null;
    }
    return raw;
  }

  static int? parseStartMinutes(dynamic raw) {
    if (raw is int) return sanitizeStartMinutes(raw);
    if (raw is num) return sanitizeStartMinutes(raw.toInt());
    return null;
  }

  static int effectiveDurationMinutes(UpcomingTask task) =>
      TaskEstimate.sanitize(task.estimatedMinutes) ??
      defaultBlockDurationMinutes;

  static int effectiveHabitDurationMinutes(Habit habit) =>
      TaskEstimate.sanitize(habit.estimatedMinutes) ??
      defaultBlockDurationMinutes;

  static int logicalOffsetMinutes(int startMinutes, {required int dayEndHour}) {
    final safeDayEnd = dayEndHour.clamp(0, 23);
    final boundaryMinutes = safeDayEnd * 60;
    return ((startMinutes - boundaryMinutes) % 1440 + 1440) % 1440;
  }

  static int wallClockMinutesFromLogicalOffset(
    int logicalOffset, {
    required int dayEndHour,
  }) {
    final safeDayEnd = dayEndHour.clamp(0, 23);
    final boundaryMinutes = safeDayEnd * 60;
    return ((logicalOffset + boundaryMinutes) % 1440 + 1440) % 1440;
  }

  static List<({int start, int end})> sleepLogicalIntervals(
    DaySettings settings,
  ) {
    final sleepMins = settings.sleepTimeMinutes.clamp(
      minStartMinutes,
      maxStartMinutes,
    );
    final wakeMins = settings.wakeTimeMinutes.clamp(
      minStartMinutes,
      maxStartMinutes,
    );
    if (sleepMins == wakeMins) return const [];

    final sleepOffset = logicalOffsetMinutes(
      sleepMins,
      dayEndHour: settings.dayEndHour,
    );
    final wakeOffset = logicalOffsetMinutes(
      wakeMins,
      dayEndHour: settings.dayEndHour,
    );

    if (sleepOffset < wakeOffset) {
      return [(start: sleepOffset, end: wakeOffset)];
    }

    return [
      if (wakeOffset > 0) (start: 0, end: wakeOffset),
      if (sleepOffset < 1440) (start: sleepOffset, end: 1440),
    ];
  }

  static String formatSleepWindow(DaySettings settings) =>
      '${formatTimeOfDay(settings.sleepTimeMinutes)} – ${formatTimeOfDay(settings.wakeTimeMinutes)}';

  static int sleepLogicalOffsetMinutes(DaySettings settings) {
    final offset = logicalOffsetMinutes(
      settings.sleepTimeMinutes.clamp(minStartMinutes, maxStartMinutes),
      dayEndHour: settings.dayEndHour,
    );
    return offset == 0 ? 1440 : offset;
  }

  static int wakeLogicalOffsetMinutes(DaySettings settings) =>
      logicalOffsetMinutes(
        settings.wakeTimeMinutes.clamp(minStartMinutes, maxStartMinutes),
        dayEndHour: settings.dayEndHour,
      );

  static bool isStartInSleepTime({
    required int startMinutes,
    required DaySettings settings,
  }) {
    final offset = logicalOffsetMinutes(
      startMinutes,
      dayEndHour: settings.dayEndHour,
    );
    for (final iv in sleepLogicalIntervals(settings)) {
      if (offset >= iv.start && offset < iv.end) return true;
    }
    return false;
  }

  static bool overlapsSleepTime({
    required int startMinutes,
    required int durationMinutes,
    required DaySettings settings,
  }) {
    final offset = logicalOffsetMinutes(
      startMinutes,
      dayEndHour: settings.dayEndHour,
    );
    final end = offset + durationMinutes;
    for (final iv in sleepLogicalIntervals(settings)) {
      if (offset < iv.end && end > iv.start) return true;
    }
    return false;
  }

  /// Whether a scheduled, incomplete task's time block (`start + duration`)
  /// has already elapsed on Today (never true while planning Tomorrow or when completed).
  static bool isBlockPassed({
    required UpcomingTask task,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
  }) {
    if (isPlanningTomorrow || task.isCompleted || task.title.trim().isEmpty) {
      return false;
    }
    final startMins = sanitizeStartMinutes(task.scheduledStartMinutes);
    if (startMins == null) return false;
    final startOffset = logicalOffsetMinutes(
      startMins,
      dayEndHour: settings.dayEndHour,
    );
    final endOffset = (startOffset + effectiveDurationMinutes(task)).clamp(
      1,
      1440,
    );
    final nowOffset = logicalOffsetMinutes(
      now.hour * 60 + now.minute,
      dayEndHour: settings.dayEndHour,
    );
    return endOffset <= nowOffset;
  }

  static bool isInPast({
    required int startMinutes,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
  }) {
    if (isPlanningTomorrow) return false;
    final startOffset = logicalOffsetMinutes(
      startMinutes,
      dayEndHour: settings.dayEndHour,
    );
    final nowOffset = logicalOffsetMinutes(
      now.hour * 60 + now.minute,
      dayEndHour: settings.dayEndHour,
    );
    return startOffset < nowOffset;
  }

  static DateTime? resolveStartDateTime({
    required String? scheduledDateKey,
    required int? startMinutes,
    required int dayEndHour,
  }) {
    final safeStart = sanitizeStartMinutes(startMinutes);
    if (scheduledDateKey == null || safeStart == null) return null;
    final baseDay = DaySettings.startOfDay(scheduledDateKey);
    if (baseDay == null) return null;

    final safeDayEnd = dayEndHour.clamp(0, 23);
    final date = safeStart < safeDayEnd * 60
        ? DateTime(baseDay.year, baseDay.month, baseDay.day + 1)
        : baseDay;
    return DateTime(
      date.year,
      date.month,
      date.day,
      safeStart ~/ 60,
      safeStart % 60,
    );
  }

  static DateTime? resolveEndDateTime({
    required String? scheduledDateKey,
    required int? startMinutes,
    required int durationMinutes,
    required int dayEndHour,
  }) {
    final start = resolveStartDateTime(
      scheduledDateKey: scheduledDateKey,
      startMinutes: startMinutes,
      dayEndHour: dayEndHour,
    );
    if (start == null) return null;
    return start.add(Duration(minutes: durationMinutes));
  }

  static String formatTimeOfDay(int startMinutes) {
    final safe = ((startMinutes % 1440) + 1440) % 1440;
    final hour24 = safe ~/ 60;
    final minute = safe % 60;
    final period = hour24 < 12 ? 'AM' : 'PM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minStr $period';
  }

  static String formatTimeRange({
    required int startMinutes,
    int? estimatedMinutes,
  }) {
    final safeStart = ((startMinutes % 1440) + 1440) % 1440;
    final safeEst = TaskEstimate.sanitize(estimatedMinutes);
    if (safeEst == null) {
      return formatTimeOfDay(safeStart);
    }
    final endMinutes = (safeStart + safeEst) % 1440;
    final startIsAm = safeStart < 720;
    final endIsAm = endMinutes < 720;
    if (startIsAm == endIsAm) {
      final startHour12 = (safeStart ~/ 60) % 12 == 0
          ? 12
          : (safeStart ~/ 60) % 12;
      final startMin = (safeStart % 60).toString().padLeft(2, '0');
      return '$startHour12:$startMin – ${formatTimeOfDay(endMinutes)}';
    }
    return '${formatTimeOfDay(safeStart)} – ${formatTimeOfDay(endMinutes)}';
  }

  static String formatHourLabel(int hour24) {
    final safeHour = ((hour24 % 24) + 24) % 24;
    final period = safeHour < 12 ? 'AM' : 'PM';
    final hour12 = safeHour % 12 == 0 ? 12 : safeHour % 12;
    return '$hour12 $period';
  }

  static String formatUntilStart(DateTime startAt, DateTime now) {
    final diffSeconds = startAt.difference(now).inSeconds;
    if (diffSeconds <= 0) return 'Now';
    final diffMins = ((diffSeconds + 59) ~/ 60).clamp(0, 1440);
    if (diffMins <= 0) return 'Now';
    if (diffMins < 60) return 'in ${diffMins}m';
    return 'in ${TaskEstimate.format(diffMins)}';
  }

  static int nextQuickSlotMinutes({
    required DateTime now,
    required bool isPlanningTomorrow,
    int? tomorrowDefaultStartMinutes,
  }) {
    if (isPlanningTomorrow) {
      return sanitizeStartMinutes(tomorrowDefaultStartMinutes) ?? 9 * 60;
    }
    final nowMinutes = now.hour * 60 + now.minute;
    return (((nowMinutes ~/ slotIncrementMinutes) + 1) * slotIncrementMinutes) %
        1440;
  }

  static List<({UpcomingTask task, int start, int end})> _blockingIntervals(
    List<UpcomingTask> dayTasks, {
    required int dayEndHour,
    String? excludeTaskId,
  }) {
    final intervals = <({UpcomingTask task, int start, int end})>[];
    for (final task in dayTasks) {
      if (task.isCompleted ||
          task.id == excludeTaskId ||
          task.title.trim().isEmpty) {
        continue;
      }
      final startMins = sanitizeStartMinutes(task.scheduledStartMinutes);
      if (startMins == null) continue;
      final start = logicalOffsetMinutes(startMins, dayEndHour: dayEndHour);
      final dur = effectiveDurationMinutes(task).clamp(1, 1440 - start);
      intervals.add((task: task, start: start, end: start + dur));
    }
    intervals.sort((a, b) => a.start.compareTo(b.start));
    return intervals;
  }

  static List<({String title, UpcomingTask? task, int start, int end})>
  _combinedBlockingIntervals(
    List<UpcomingTask> dayTasks, {
    required int dayEndHour,
    String? excludeTaskId,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
    String? excludeHabitId,
  }) {
    final intervals =
        <({String title, UpcomingTask? task, int start, int end})>[];
    for (final task in dayTasks) {
      if (task.isCompleted ||
          task.id == excludeTaskId ||
          task.title.trim().isEmpty) {
        continue;
      }
      final startMins = sanitizeStartMinutes(task.scheduledStartMinutes);
      if (startMins == null) continue;
      final start = logicalOffsetMinutes(startMins, dayEndHour: dayEndHour);
      final dur = effectiveDurationMinutes(task).clamp(1, 1440 - start);
      intervals.add((
        title: task.title,
        task: task,
        start: start,
        end: start + dur,
      ));
    }
    for (final habit in scheduledHabits) {
      if (habit.isArchived ||
          completedHabitIds.contains(habit.id) ||
          habit.id == excludeHabitId ||
          habit.name.trim().isEmpty) {
        continue;
      }
      final startMins = sanitizeStartMinutes(habit.scheduledStartMinutes);
      if (startMins == null) continue;
      final start = logicalOffsetMinutes(startMins, dayEndHour: dayEndHour);
      final dur = effectiveHabitDurationMinutes(habit).clamp(1, 1440 - start);
      intervals.add((
        title: habit.name,
        task: null,
        start: start,
        end: start + dur,
      ));
    }
    intervals.sort((a, b) => a.start.compareTo(b.start));
    return intervals;
  }

  static String? findConflictTitle({
    required List<UpcomingTask> dayTasks,
    required int startMinutes,
    required int durationMinutes,
    required int dayEndHour,
    String? excludeTaskId,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
    String? excludeHabitId,
  }) {
    final start = logicalOffsetMinutes(startMinutes, dayEndHour: dayEndHour);
    final end = start + durationMinutes;
    final intervals = _combinedBlockingIntervals(
      dayTasks,
      dayEndHour: dayEndHour,
      excludeTaskId: excludeTaskId,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      excludeHabitId: excludeHabitId,
    );
    for (final interval in intervals) {
      if (start < interval.end && end > interval.start) {
        return interval.title;
      }
    }
    return null;
  }

  static UpcomingTask? findConflict({
    required List<UpcomingTask> dayTasks,
    required int startMinutes,
    required int durationMinutes,
    required int dayEndHour,
    String? excludeTaskId,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
    String? excludeHabitId,
  }) {
    final start = logicalOffsetMinutes(startMinutes, dayEndHour: dayEndHour);
    final end = start + durationMinutes;
    final intervals = _blockingIntervals(
      dayTasks,
      dayEndHour: dayEndHour,
      excludeTaskId: excludeTaskId,
    );
    for (final interval in intervals) {
      if (start < interval.end && end > interval.start) {
        return interval.task;
      }
    }
    return null;
  }

  static int? resolveFreeStartInHour({
    required List<UpcomingTask> dayTasks,
    required int hourWallMinutes,
    int preferredOffsetInHour = 0,
    required int durationMinutes,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    String? excludeTaskId,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
    String? excludeHabitId,
  }) {
    final hourOffset = logicalOffsetMinutes(
      hourWallMinutes,
      dayEndHour: settings.dayEndHour,
    );
    final hourEnd = (hourOffset + 60).clamp(0, 1440);
    final nowOffset = isPlanningTomorrow
        ? 0
        : logicalOffsetMinutes(
            now.hour * 60 + now.minute,
            dayEndHour: settings.dayEndHour,
          );
    if (!isPlanningTomorrow && hourEnd <= nowOffset) {
      return null;
    }

    final minAllowedOffset = isPlanningTomorrow
        ? hourOffset
        : (nowOffset > hourOffset ? nowOffset : hourOffset);

    var startSearch = hourOffset + preferredOffsetInHour.clamp(0, 59);
    if (!isPlanningTomorrow && startSearch < minAllowedOffset) {
      final roundedUp =
          ((minAllowedOffset + slotIncrementMinutes - 1) ~/
              slotIncrementMinutes) *
          slotIncrementMinutes;
      startSearch = roundedUp < hourEnd ? roundedUp : minAllowedOffset;
    }

    final intervals = _combinedBlockingIntervals(
      dayTasks,
      dayEndHour: settings.dayEndHour,
      excludeTaskId: excludeTaskId,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      excludeHabitId: excludeHabitId,
    );

    int? searchRange(int fromOffset, int untilOffset) {
      var candidate = fromOffset;
      while (candidate < untilOffset && candidate + durationMinutes <= 1440) {
        ({String title, UpcomingTask? task, int start, int end})? conflict;
        for (final interval in intervals) {
          if (candidate < interval.end &&
              candidate + durationMinutes > interval.start) {
            conflict = interval;
            break;
          }
        }
        if (conflict == null) return candidate;
        candidate = conflict.end;
      }
      return null;
    }

    final primary = searchRange(startSearch, hourEnd);
    if (primary != null) {
      return wallClockMinutesFromLogicalOffset(
        primary,
        dayEndHour: settings.dayEndHour,
      );
    }

    if (startSearch > minAllowedOffset) {
      final fallback = searchRange(minAllowedOffset, startSearch);
      if (fallback != null) {
        return wallClockMinutesFromLogicalOffset(
          fallback,
          dayEndHour: settings.dayEndHour,
        );
      }
    }
    return null;
  }

  static int? findNextFreeSlot({
    required List<UpcomingTask> dayTasks,
    required int fromWallMinutes,
    required int durationMinutes,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    String? excludeTaskId,
    bool respectSleepLimit = false,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
    String? excludeHabitId,
  }) {
    final fromOffset = logicalOffsetMinutes(
      fromWallMinutes,
      dayEndHour: settings.dayEndHour,
    );
    var candidate = fromOffset;
    if (!isPlanningTomorrow) {
      final nowOffset = logicalOffsetMinutes(
        now.hour * 60 + now.minute,
        dayEndHour: settings.dayEndHour,
      );
      if (candidate < nowOffset) {
        candidate =
            ((nowOffset + slotIncrementMinutes - 1) ~/ slotIncrementMinutes) *
            slotIncrementMinutes;
      }
    }

    final blocked = <({int start, int end})>[
      for (final i in _combinedBlockingIntervals(
        dayTasks,
        dayEndHour: settings.dayEndHour,
        excludeTaskId: excludeTaskId,
        scheduledHabits: scheduledHabits,
        completedHabitIds: completedHabitIds,
        excludeHabitId: excludeHabitId,
      ))
        (start: i.start, end: i.end),
      if (respectSleepLimit) ...sleepLogicalIntervals(settings),
    ]..sort((a, b) => a.start.compareTo(b.start));

    while (candidate + durationMinutes <= 1440) {
      ({int start, int end})? conflict;
      for (final interval in blocked) {
        if (candidate < interval.end &&
            candidate + durationMinutes > interval.start) {
          conflict = interval;
          break;
        }
      }
      if (conflict == null) {
        return wallClockMinutesFromLogicalOffset(
          candidate,
          dayEndHour: settings.dayEndHour,
        );
      }
      candidate = conflict.end;
    }
    return null;
  }

  static ShiftChainResult? computeShiftChain({
    required List<UpcomingTask> dayTasks,
    required String anchorTaskId,
    required int newStartMinutes,
    required int newDurationMinutes,
    required DaySettings settings,
  }) {
    final newStart = logicalOffsetMinutes(
      newStartMinutes,
      dayEndHour: settings.dayEndHour,
    );
    final newEnd = newStart + newDurationMinutes;
    if (newEnd > 1440) return null;

    final intervals = _blockingIntervals(
      dayTasks,
      dayEndHour: settings.dayEndHour,
      excludeTaskId: anchorTaskId,
    );

    for (final interval in intervals) {
      if (interval.start < newStart && interval.end > newStart) {
        return null;
      }
    }

    final shifts = <AutoFillAssignment>[];
    var cursor = newEnd;
    int? firstDelta;

    for (final interval in intervals) {
      if (interval.end <= newStart) continue;
      if (interval.start < cursor) {
        final dur = interval.end - interval.start;
        if (cursor + dur > 1440) return null;
        firstDelta ??= cursor - interval.start;
        shifts.add(
          AutoFillAssignment(
            task: interval.task,
            startMinutes: wallClockMinutesFromLogicalOffset(
              cursor,
              dayEndHour: settings.dayEndHour,
            ),
          ),
        );
        cursor += dur;
      } else {
        break;
      }
    }

    if (shifts.isEmpty || firstDelta == null) return null;
    final sleepIntervals = sleepLogicalIntervals(settings);
    bool overlapsSleep(int start, int end) =>
        sleepIntervals.any((iv) => start < iv.end && end > iv.start);

    var crossesSleep = overlapsSleep(newStart, newEnd);
    if (!crossesSleep) {
      for (final s in shifts) {
        final sStart = logicalOffsetMinutes(
          s.startMinutes,
          dayEndHour: settings.dayEndHour,
        );
        final sEnd = sStart + effectiveDurationMinutes(s.task);
        if (overlapsSleep(sStart, sEnd)) {
          crossesSleep = true;
          break;
        }
      }
    }

    return ShiftChainResult(
      shifts: shifts,
      deltaMinutes: firstDelta,
      crossesSleepTime: crossesSleep,
    );
  }

  static UpNextBlock? resolveUpNext({
    required List<UpcomingTask> dayTasks,
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    String? activeTaskId,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
  }) {
    if (settings.isDayEndedEarly(now) || activeTaskId != null) {
      return null;
    }

    final candidates = <UpNextBlock>[];
    for (final task in dayTasks) {
      if (task.isCompleted || task.title.trim().isEmpty) continue;
      final startMins = sanitizeStartMinutes(task.scheduledStartMinutes);
      if (startMins == null) continue;

      final taskDayKey = task.scheduledDateKey ?? dayKey;
      final startAt = resolveStartDateTime(
        scheduledDateKey: taskDayKey,
        startMinutes: startMins,
        dayEndHour: settings.dayEndHour,
      );
      if (startAt == null) continue;

      final dur = effectiveDurationMinutes(task);
      final endAt = startAt.add(Duration(minutes: dur));
      final isCurrent = !now.isBefore(startAt) && now.isBefore(endAt);
      final isUpcomingSoon =
          startAt.isAfter(now) &&
          startAt.difference(now) <=
              const Duration(minutes: upNextWindowMinutes);
      if (isCurrent || isUpcomingSoon) {
        candidates.add(
          UpNextBlock(
            task: task,
            startAt: startAt,
            endAt: endAt,
            isCurrent: isCurrent,
          ),
        );
      }
    }

    for (final habit in scheduledHabits) {
      if (habit.isArchived ||
          completedHabitIds.contains(habit.id) ||
          habit.name.trim().isEmpty) {
        continue;
      }
      final startMins = sanitizeStartMinutes(habit.scheduledStartMinutes);
      if (startMins == null) continue;

      final startAt = resolveStartDateTime(
        scheduledDateKey: dayKey,
        startMinutes: startMins,
        dayEndHour: settings.dayEndHour,
      );
      if (startAt == null) continue;

      final dur = effectiveHabitDurationMinutes(habit);
      final endAt = startAt.add(Duration(minutes: dur));
      final isCurrent = !now.isBefore(startAt) && now.isBefore(endAt);
      final isUpcomingSoon =
          startAt.isAfter(now) &&
          startAt.difference(now) <=
              const Duration(minutes: upNextWindowMinutes);
      if (isCurrent || isUpcomingSoon) {
        candidates.add(
          UpNextBlock(
            habit: habit,
            startAt: startAt,
            endAt: endAt,
            isCurrent: isCurrent,
          ),
        );
      }
    }

    if (candidates.isEmpty) return null;

    final current = candidates.where((c) => c.isCurrent).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    if (current.isNotEmpty) return current.first;

    candidates.sort((a, b) => a.startAt.compareTo(b.startAt));
    return candidates.first;
  }

  static List<TimelineBlockLayout> layoutBlocks({
    required List<UpcomingTask> dayTasks,
    required int dayEndHour,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
  }) {
    final entries = <({UpcomingTask task, int startOffset, int duration})>[];
    for (final task in dayTasks) {
      if (task.title.trim().isEmpty) continue;
      final startMins = sanitizeStartMinutes(task.scheduledStartMinutes);
      if (startMins == null) continue;
      final startOffset = logicalOffsetMinutes(
        startMins,
        dayEndHour: dayEndHour,
      );
      final duration = effectiveDurationMinutes(task).clamp(
        1,
        1440 - startOffset,
      );
      entries.add((
        task: task,
        startOffset: startOffset,
        duration: duration,
      ));
    }

    if (entries.isEmpty) return const [];

    entries.sort((a, b) {
      final startCmp = a.startOffset.compareTo(b.startOffset);
      if (startCmp != 0) return startCmp;
      if (a.task.isCompleted != b.task.isCompleted) {
        return a.task.isCompleted ? -1 : 1;
      }
      return a.task.id.compareTo(b.task.id);
    });

    final incompleteStarts = <({String id, int start})>[
      for (final e in entries)
        if (!e.task.isCompleted) (id: e.task.id, start: e.startOffset),
      for (final h in scheduledHabits)
        if (!h.isArchived &&
            !completedHabitIds.contains(h.id) &&
            h.name.trim().isNotEmpty &&
            sanitizeStartMinutes(h.scheduledStartMinutes) != null)
          (
            id: 'habit:${h.id}',
            start: logicalOffsetMinutes(
              sanitizeStartMinutes(h.scheduledStartMinutes)!,
              dayEndHour: dayEndHour,
            ),
          ),
    ];

    return [
      for (final entry in entries)
        TimelineBlockLayout(
          task: entry.task,
          logicalStartOffsetMinutes: entry.startOffset,
          durationMinutes: entry.duration,
          displayDurationMinutes: _computeDisplayDuration(
            entry: entry,
            incompleteStarts: incompleteStarts,
          ),
        ),
    ];
  }

  static List<HabitTimelineBlockLayout> layoutHabitBlocks({
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required List<UpcomingTask> dayTasks,
    required int dayEndHour,
  }) {
    final entries =
        <({Habit habit, int startOffset, int duration, bool isCompleted})>[];
    for (final habit in scheduledHabits) {
      if (habit.isArchived || habit.name.trim().isEmpty) continue;
      final startMins = sanitizeStartMinutes(habit.scheduledStartMinutes);
      if (startMins == null) continue;
      final startOffset = logicalOffsetMinutes(
        startMins,
        dayEndHour: dayEndHour,
      );
      final duration = effectiveHabitDurationMinutes(habit).clamp(
        1,
        1440 - startOffset,
      );
      entries.add((
        habit: habit,
        startOffset: startOffset,
        duration: duration,
        isCompleted: completedHabitIds.contains(habit.id),
      ));
    }

    if (entries.isEmpty) return const [];

    entries.sort((a, b) {
      final startCmp = a.startOffset.compareTo(b.startOffset);
      if (startCmp != 0) return startCmp;
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? -1 : 1;
      }
      return a.habit.id.compareTo(b.habit.id);
    });

    final incompleteStarts = <({String id, int start})>[
      for (final e in entries)
        if (!e.isCompleted) (id: 'habit:${e.habit.id}', start: e.startOffset),
      for (final t in dayTasks)
        if (!t.isCompleted &&
            t.title.trim().isNotEmpty &&
            sanitizeStartMinutes(t.scheduledStartMinutes) != null)
          (
            id: t.id,
            start: logicalOffsetMinutes(
              sanitizeStartMinutes(t.scheduledStartMinutes)!,
              dayEndHour: dayEndHour,
            ),
          ),
    ];

    int clipCompletedDuration({
      required String id,
      required int startOffset,
      required int duration,
      required bool isCompleted,
    }) {
      if (!isCompleted) return duration;
      var display = duration;
      for (final other in incompleteStarts) {
        if (other.id == id) continue;
        if (other.start > startOffset && other.start < startOffset + display) {
          final clipped = other.start - startOffset;
          display = clipped >= 15 ? clipped : 15;
        }
      }
      return display;
    }

    return [
      for (final entry in entries)
        HabitTimelineBlockLayout(
          habit: entry.habit,
          logicalStartOffsetMinutes: entry.startOffset,
          durationMinutes: entry.duration,
          displayDurationMinutes: clipCompletedDuration(
            id: 'habit:${entry.habit.id}',
            startOffset: entry.startOffset,
            duration: entry.duration,
            isCompleted: entry.isCompleted,
          ),
          isCompleted: entry.isCompleted,
        ),
    ];
  }

  static int _computeDisplayDuration({
    required ({UpcomingTask task, int startOffset, int duration}) entry,
    required List<({String id, int start})> incompleteStarts,
  }) {
    if (!entry.task.isCompleted) return entry.duration;
    var display = entry.duration;
    for (final other in incompleteStarts) {
      if (other.id == entry.task.id) continue;
      if (other.start > entry.startOffset &&
          other.start < entry.startOffset + display) {
        final clipped = other.start - entry.startOffset;
        display = clipped >= 15 ? clipped : 15;
      }
    }
    return display;
  }

  static List<AutoFillAssignment> computeAutoFill({
    required List<UpcomingTask> dayTasks,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
  }) {
    final toSchedule = <UpcomingTask>[];
    final occupied = <({int start, int end})>[];

    for (final task in dayTasks) {
      if (task.isCompleted || task.title.trim().isEmpty) continue;
      final startMins = sanitizeStartMinutes(task.scheduledStartMinutes);
      final passed = isBlockPassed(
        task: task,
        now: now,
        settings: settings,
        isPlanningTomorrow: isPlanningTomorrow,
      );
      if (startMins == null || passed) {
        toSchedule.add(task);
      } else {
        final offset = logicalOffsetMinutes(
          startMins,
          dayEndHour: settings.dayEndHour,
        );
        final dur = effectiveDurationMinutes(task).clamp(1, 1440 - offset);
        occupied.add((start: offset, end: offset + dur));
      }
    }

    for (final habit in scheduledHabits) {
      if (habit.isArchived ||
          completedHabitIds.contains(habit.id) ||
          habit.name.trim().isEmpty) {
        continue;
      }
      final startMins = sanitizeStartMinutes(habit.scheduledStartMinutes);
      if (startMins == null) continue;
      final offset = logicalOffsetMinutes(
        startMins,
        dayEndHour: settings.dayEndHour,
      );
      final dur = effectiveHabitDurationMinutes(habit).clamp(1, 1440 - offset);
      occupied.add((start: offset, end: offset + dur));
    }

    if (toSchedule.isEmpty) return const [];

    final sleepIntervals = sleepLogicalIntervals(settings);
    final tomorrowAnchor = sleepIntervals.isEmpty
        ? 9 * 60
        : settings.wakeTimeMinutes;
    final anchorWall = nextQuickSlotMinutes(
      now: now,
      isPlanningTomorrow: isPlanningTomorrow,
      tomorrowDefaultStartMinutes: tomorrowAnchor,
    );
    final anchorOffset = logicalOffsetMinutes(
      anchorWall,
      dayEndHour: settings.dayEndHour,
    );

    occupied.addAll(sleepIntervals);
    occupied.sort((a, b) => a.start.compareTo(b.start));

    final assignments = <AutoFillAssignment>[];
    for (final task in toSchedule) {
      final dur = effectiveDurationMinutes(task);
      var candidate = anchorOffset;
      while (candidate + dur <= 1440) {
        ({int start, int end})? conflict;
        for (final block in occupied) {
          if (candidate < block.end && candidate + dur > block.start) {
            conflict = block;
            break;
          }
        }
        if (conflict == null) {
          break;
        }
        candidate = conflict.end;
      }

      if (candidate + dur > 1440) continue;

      occupied.add((start: candidate, end: candidate + dur));
      occupied.sort((a, b) => a.start.compareTo(b.start));
      assignments.add(
        AutoFillAssignment(
          task: task,
          startMinutes: wallClockMinutesFromLogicalOffset(
            candidate,
            dayEndHour: settings.dayEndHour,
          ),
        ),
      );
    }

    return assignments;
  }

  /// Convenience helper used by UI labels when formatting an end time from
  /// a [DateTime] directly.
  static String formatDateTimeClock(DateTime dateTime) =>
      DateFormat('h:mm a').format(dateTime);
}
