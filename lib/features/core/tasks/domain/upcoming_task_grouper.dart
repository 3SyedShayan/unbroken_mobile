import 'dart:math';

import 'package:intl/intl.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

enum UpcomingHorizon {
  overdue,
  today,
  oldTasks,
  tomorrow,
  thisWeek,
  later,
  someday;

  String get title => switch (this) {
        UpcomingHorizon.overdue => 'Overdue',
        UpcomingHorizon.today => 'Today',
        UpcomingHorizon.oldTasks => 'Old Tasks',
        UpcomingHorizon.tomorrow => 'Tomorrow',
        UpcomingHorizon.thisWeek => 'This Week',
        UpcomingHorizon.later => 'Later',
        UpcomingHorizon.someday => 'Someday',
      };
}

enum TaskDateUrgency { overdue, today, soon, normal }

class TaskDateBadge {
  final String label;
  final TaskDateUrgency urgency;

  const TaskDateBadge({required this.label, required this.urgency});
}

class UpcomingTaskGroup {
  final UpcomingHorizon horizon;
  final List<UpcomingTask> tasks;

  const UpcomingTaskGroup({required this.horizon, required this.tasks});
}

/// Consolidated 4-bucket grouping for the redesigned Tasks tab.
class TasksScreenBuckets {
  final List<UpcomingTask> needsAttention;
  final List<UpcomingTask> todayTasks;
  final List<UpcomingTask> upcoming;
  final List<UpcomingTask> someday;

  const TasksScreenBuckets({
    this.needsAttention = const [],
    this.todayTasks = const [],
    this.upcoming = const [],
    this.someday = const [],
  });

  bool get hasNonTodayTasks =>
      needsAttention.isNotEmpty || upcoming.isNotEmpty || someday.isNotEmpty;

  bool get isEmpty => !hasNonTodayTasks && todayTasks.isEmpty;
}

class DatePresetOption {
  final String label;
  final String dayKey;
  final DateTime date;

  const DatePresetOption({
    required this.label,
    required this.dayKey,
    required this.date,
  });
}

abstract final class UpcomingTaskGrouper {
  const UpcomingTaskGrouper._();

  static final Random _secureRandom = Random.secure();

  /// Generates a globally unique Firestore-safe task ID (`t_<uuid4>`, 38 chars).
  static String generateTaskId() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // RFC 4122 version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 4122 variant 1

    String hexByte(int b) => b.toRadixString(16).padLeft(2, '0');
    final buffer = StringBuffer('t_');
    for (var i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        buffer.write('-');
      }
      buffer.write(hexByte(bytes[i]));
    }
    return buffer.toString();
  }

  /// Classifies a single [scheduledDateKey] relative to [today] (start of logical day).
  static UpcomingHorizon horizonFor(
    String? scheduledDateKey,
    DateTime today, {
    String? rolledFromDayKey,
  }) {
    if (scheduledDateKey == null || scheduledDateKey.trim().isEmpty) {
      if (rolledFromDayKey != null && rolledFromDayKey.trim().isNotEmpty) {
        return UpcomingHorizon.oldTasks;
      }
      return UpcomingHorizon.someday;
    }
    final target = DaySettings.startOfDay(scheduledDateKey);
    if (target == null) return UpcomingHorizon.someday;

    final diff = _calendarDayDiff(target, today);
    if (diff < 0) return UpcomingHorizon.overdue;
    if (diff == 0) return UpcomingHorizon.today;
    if (diff == 1) return UpcomingHorizon.tomorrow;
    if (diff <= 7) return UpcomingHorizon.thisWeek;
    return UpcomingHorizon.later;
  }

  /// Groups tasks into ordered non-empty horizon sections.
  ///
  /// When [includeCompletedToday] is true, completed tasks scheduled for
  /// [today] remain visible inline at the bottom of [UpcomingHorizon.today].
  static List<UpcomingTaskGroup> groupActiveTasks(
    List<UpcomingTask> tasks,
    DateTime today, {
    bool includeCompletedToday = false,
  }) {
    final todayKey = DaySettings.dayKey(today);
    final buckets = <UpcomingHorizon, List<UpcomingTask>>{
      for (final h in UpcomingHorizon.values) h: <UpcomingTask>[],
    };

    for (final task in tasks) {
      if (task.isCompleted &&
          !(includeCompletedToday && task.scheduledDateKey == todayKey)) {
        continue;
      }
      final horizon = horizonFor(
        task.scheduledDateKey,
        today,
        rolledFromDayKey: task.rolledFromDayKey,
      );
      buckets[horizon]!.add(task);
    }

    final result = <UpcomingTaskGroup>[];
    for (final horizon in UpcomingHorizon.values) {
      final list = buckets[horizon]!;
      if (list.isEmpty) continue;
      if (horizon == UpcomingHorizon.today) {
        list.sort(compareDayTasks);
      } else {
        list.sort(_compareActiveTasks);
      }
      result.add(UpcomingTaskGroup(horizon: horizon, tasks: list));
    }
    return result;
  }

  /// Groups tasks into 4 clear buckets for the redesigned Tasks tab:
  /// - [TasksScreenBuckets.needsAttention]: overdue + old rolled-over tasks
  /// - [TasksScreenBuckets.todayTasks]: all tasks scheduled for [activeDayKey]
  /// - [TasksScreenBuckets.upcoming]: tomorrow + this week + later
  /// - [TasksScreenBuckets.someday]: undated backlog tasks
  static TasksScreenBuckets groupForTasksScreen(
    List<UpcomingTask> tasks,
    DateTime today, {
    required String activeDayKey,
    int dayEndHour = 3,
  }) {
    final overdue = <UpcomingTask>[];
    final oldTasks = <UpcomingTask>[];
    final todayTasks = <UpcomingTask>[];
    final upcoming = <UpcomingTask>[];
    final someday = <UpcomingTask>[];

    for (final task in tasks) {
      if (task.scheduledDateKey == activeDayKey) {
        todayTasks.add(task);
        continue;
      }
      if (task.isCompleted) continue;

      final horizon = horizonFor(
        task.scheduledDateKey,
        today,
        rolledFromDayKey: task.rolledFromDayKey,
      );
      switch (horizon) {
        case UpcomingHorizon.overdue:
          overdue.add(task);
        case UpcomingHorizon.oldTasks:
          oldTasks.add(task);
        case UpcomingHorizon.today:
          // Natural today when planning tomorrow — keep visible in Needs Attention
          overdue.add(task);
        case UpcomingHorizon.tomorrow:
        case UpcomingHorizon.thisWeek:
        case UpcomingHorizon.later:
          upcoming.add(task);
        case UpcomingHorizon.someday:
          someday.add(task);
      }
    }

    overdue.sort(_compareActiveTasks);
    oldTasks.sort(_compareActiveTasks);
    todayTasks.sort((a, b) => compareDayTasks(a, b, dayEndHour: dayEndHour));
    upcoming.sort(_compareActiveTasks);
    someday.sort(_compareActiveTasks);

    return TasksScreenBuckets(
      needsAttention: [...overdue, ...oldTasks],
      todayTasks: todayTasks,
      upcoming: upcoming,
      someday: someday,
    );
  }

  /// Deterministic ordering for a single day's tasks: incomplete first,
  /// completed sunk to the bottom. Among incomplete tasks, scheduled time-blocks
  /// sort first chronologically (respecting [dayEndHour]), followed by
  /// [sortOrder], [createdAt], and [id].
  static int compareDayTasks(
    UpcomingTask a,
    UpcomingTask b, {
    int dayEndHour = 3,
  }) {
    if (a.isCompleted != b.isCompleted) {
      return a.isCompleted ? 1 : -1;
    }
    if (!a.isCompleted) {
      final startA = DaySchedulePlanner.sanitizeStartMinutes(
        a.scheduledStartMinutes,
      );
      final startB = DaySchedulePlanner.sanitizeStartMinutes(
        b.scheduledStartMinutes,
      );
      if (startA != null && startB != null) {
        final offsetA = DaySchedulePlanner.logicalOffsetMinutes(
          startA,
          dayEndHour: dayEndHour,
        );
        final offsetB = DaySchedulePlanner.logicalOffsetMinutes(
          startB,
          dayEndHour: dayEndHour,
        );
        final offsetCmp = offsetA.compareTo(offsetB);
        if (offsetCmp != 0) return offsetCmp;
      } else if (startA != null) {
        return -1;
      } else if (startB != null) {
        return 1;
      }
    }
    final sortCmp = a.sortOrder.compareTo(b.sortOrder);
    if (sortCmp != 0) return sortCmp;

    final createdA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final createdB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final createdCmp = createdA.compareTo(createdB);
    if (createdCmp != 0) return createdCmp;

    return a.id.compareTo(b.id);
  }

  /// Returns active tasks due on or before [today] (Overdue + Today).
  static List<UpcomingTask> dueTasks(
    List<UpcomingTask> tasks,
    DateTime today,
  ) {
    final due = <UpcomingTask>[];
    for (final task in tasks) {
      if (task.isCompleted) continue;
      final h = horizonFor(task.scheduledDateKey, today);
      if (h == UpcomingHorizon.overdue || h == UpcomingHorizon.today) {
        due.add(task);
      }
    }
    due.sort(_compareActiveTasks);
    return due;
  }

  /// Returns count of incomplete overdue tasks not yet moved onto [activeDayKey].
  static int unpushedDueCount({
    required List<UpcomingTask> tasks,
    required DateTime today,
    String? activeDayKey,
    Set<String> activeTaskIds = const {},
  }) {
    var count = 0;
    for (final task in tasks) {
      if (task.isCompleted) continue;
      if (activeDayKey != null && task.scheduledDateKey == activeDayKey) {
        continue;
      }
      if (activeTaskIds.contains(task.id)) continue;
      final h = horizonFor(
        task.scheduledDateKey,
        today,
        rolledFromDayKey: task.rolledFromDayKey,
      );
      if (h == UpcomingHorizon.overdue) {
        count += 1;
      }
    }
    return count;
  }

  /// Returns up to [limit] active upcoming tasks matching a live typing query
  /// on TodayScreen's add-task input, excluding tasks already on [activeDayKey].
  static List<UpcomingTask> matchSuggestions({
    required List<UpcomingTask> tasks,
    required String query,
    required DateTime today,
    String? activeDayKey,
    Set<String> activeTaskIds = const {},
    int limit = 3,
  }) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];

    final matches = <UpcomingTask>[];
    for (final task in tasks) {
      if (task.isCompleted) continue;
      if (activeDayKey != null && task.scheduledDateKey == activeDayKey) {
        continue;
      }
      if (activeTaskIds.contains(task.id)) continue;
      final lowerTitle = task.title.trim().toLowerCase();
      if (lowerTitle.contains(needle)) {
        matches.add(task);
      }
    }

    matches.sort((a, b) {
      final aStarts = a.title.trim().toLowerCase().startsWith(needle) ? 0 : 1;
      final bStarts = b.title.trim().toLowerCase().startsWith(needle) ? 0 : 1;
      if (aStarts != bStarts) return aStarts.compareTo(bStarts);
      final aHorizon = horizonFor(a.scheduledDateKey, today).index;
      final bHorizon = horizonFor(b.scheduledDateKey, today).index;
      if (aHorizon != bHorizon) return aHorizon.compareTo(bHorizon);
      return _compareActiveTasks(a, b);
    });

    if (matches.length <= limit) return matches;
    return matches.sublist(0, limit);
  }

  /// Produces a human-friendly badge label and urgency level for a task's date.
  static TaskDateBadge? dateBadge(String? scheduledDateKey, DateTime today) {
    if (scheduledDateKey == null || scheduledDateKey.trim().isEmpty) {
      return null;
    }
    final target = DaySettings.startOfDay(scheduledDateKey);
    if (target == null) return null;

    final diff = _calendarDayDiff(target, today);
    if (diff < 0) {
      return TaskDateBadge(
        label: diff == -1 ? 'Yesterday' : 'Overdue ${-diff}d',
        urgency: TaskDateUrgency.overdue,
      );
    }
    if (diff == 0) {
      return const TaskDateBadge(
        label: 'Today',
        urgency: TaskDateUrgency.today,
      );
    }
    if (diff == 1) {
      return const TaskDateBadge(
        label: 'Tomorrow',
        urgency: TaskDateUrgency.soon,
      );
    }
    if (diff <= 7) {
      return TaskDateBadge(
        label: DateFormat('EEE, MMM d').format(target),
        urgency: TaskDateUrgency.normal,
      );
    }
    if (target.year == today.year) {
      return TaskDateBadge(
        label: DateFormat('MMM d').format(target),
        urgency: TaskDateUrgency.normal,
      );
    }
    return TaskDateBadge(
      label: DateFormat('MMM d, y').format(target),
      urgency: TaskDateUrgency.normal,
    );
  }

  /// Formats a reminder timestamp concisely for a task metadata chip.
  static String formatReminderLabel(DateTime reminderAt, DateTime today) {
    final remDay = DateTime(reminderAt.year, reminderAt.month, reminderAt.day);
    final diff = _calendarDayDiff(remDay, today);
    final timeStr = DateFormat('h:mm a').format(reminderAt);
    if (diff == 0) return 'Today, $timeStr';
    if (diff == 1) return 'Tomorrow, $timeStr';
    return '${DateFormat('MMM d').format(remDay)}, $timeStr';
  }

  /// Computes quick-add preset dates (Today, Tomorrow, Weekend, Next Week)
  /// using DST-safe calendar arithmetic.
  static List<DatePresetOption> quickPresets(
    DateTime today, {
    bool weekStartsMonday = false,
  }) {
    final base = DateTime(today.year, today.month, today.day);
    final tomorrow = DateTime(base.year, base.month, base.day + 1);

    // Upcoming Saturday (if already Sat/Sun, jump to next Saturday).
    final daysUntilSat = base.weekday == DateTime.saturday
        ? 7
        : (DateTime.saturday - base.weekday + 7) % 7;
    final weekend = DateTime(base.year, base.month, base.day + daysUntilSat);

    // Start of next week (Monday or Sunday based on user preference).
    final firstWeekday =
        weekStartsMonday ? DateTime.monday : DateTime.sunday;
    final dayOffset = (base.weekday - firstWeekday + 7) % 7;
    final daysUntilNextWeek = 7 - dayOffset;
    final nextWeek = DateTime(
      base.year,
      base.month,
      base.day + daysUntilNextWeek,
    );

    final options = <DatePresetOption>[
      DatePresetOption(
        label: 'Today',
        dayKey: DaySettings.dayKey(base),
        date: base,
      ),
      DatePresetOption(
        label: 'Tomorrow',
        dayKey: DaySettings.dayKey(tomorrow),
        date: tomorrow,
      ),
    ];

    if (DaySettings.dayKey(weekend) != DaySettings.dayKey(tomorrow)) {
      options.add(
        DatePresetOption(
          label: 'Weekend',
          dayKey: DaySettings.dayKey(weekend),
          date: weekend,
        ),
      );
    }

    if (DaySettings.dayKey(nextWeek) != DaySettings.dayKey(tomorrow) &&
        DaySettings.dayKey(nextWeek) != DaySettings.dayKey(weekend)) {
      options.add(
        DatePresetOption(
          label: 'Next Week',
          dayKey: DaySettings.dayKey(nextWeek),
          date: nextWeek,
        ),
      );
    }

    return options;
  }

  static int _calendarDayDiff(DateTime target, DateTime today) {
    final utcTarget = DateTime.utc(target.year, target.month, target.day);
    final utcToday = DateTime.utc(today.year, today.month, today.day);
    return utcTarget.difference(utcToday).inDays;
  }

  static int _compareActiveTasks(UpcomingTask a, UpcomingTask b) {
    final dateA = a.scheduledDateKey;
    final dateB = b.scheduledDateKey;
    if (dateA != null && dateB != null) {
      final cmp = dateA.compareTo(dateB);
      if (cmp != 0) return cmp;
    } else if (dateA != null) {
      return -1;
    } else if (dateB != null) {
      return 1;
    }

    final remA = a.reminderAt;
    final remB = b.reminderAt;
    if (remA != null && remB != null) {
      final cmp = remA.compareTo(remB);
      if (cmp != 0) return cmp;
    } else if (remA != null) {
      return -1;
    } else if (remB != null) {
      return 1;
    }

    final sortCmp = a.sortOrder.compareTo(b.sortOrder);
    if (sortCmp != 0) return sortCmp;

    final createdA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final createdB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return createdA.compareTo(createdB);
  }
}
