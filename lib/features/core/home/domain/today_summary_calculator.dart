import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/habits/domain/icon_state_resolver.dart';
import 'package:unbroken_mobile/features/core/habits/models/entry.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

class TodaySummary {
  final int habitsCompleted;
  final int habitsTotal;
  final int tasksCompleted;
  final int tasksTotal;
  final int habitWorkMinutes;
  final int remainingHabitWorkMinutes;
  final int taskWorkMinutes;
  final int remainingTaskWorkMinutes;
  final double combinedRatio;
  final int combinedPercent;
  final bool isUnbroken;
  final bool isAtRisk;
  final String greeting;
  final bool isPlanningTomorrow;

  const TodaySummary({
    required this.habitsCompleted,
    required this.habitsTotal,
    required this.tasksCompleted,
    required this.tasksTotal,
    this.habitWorkMinutes = 0,
    this.remainingHabitWorkMinutes = 0,
    this.taskWorkMinutes = 0,
    this.remainingTaskWorkMinutes = 0,
    required this.combinedRatio,
    required this.combinedPercent,
    required this.isUnbroken,
    required this.isAtRisk,
    required this.greeting,
    this.isPlanningTomorrow = false,
  });

  int get totalWorkMinutes => habitWorkMinutes + taskWorkMinutes;
  int get remainingWorkMinutes =>
      remainingHabitWorkMinutes + remainingTaskWorkMinutes;
  int get completedWorkMinutes =>
      (totalWorkMinutes - remainingWorkMinutes).clamp(0, totalWorkMinutes);
}

abstract class TodaySummaryCalculator {
  static TodaySummary compute({
    required List<Habit> activeHabits,
    required List<Entry> entries,
    required List<UpcomingTask> todayTasks,
    required DateTime now,
    required DaySettings settings,
  }) {
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final validTasks =
        todayTasks.where((it) => it.title.trim().isNotEmpty).toList();
    final tasksTotal = validTasks.length;
    final tasksCompleted = validTasks.where((it) => it.isCompleted).length;
    final habitsTotal = activeHabits.length;

    var habitWorkMinutes = 0;
    for (final habit in activeHabits) {
      habitWorkMinutes += TaskEstimate.sanitize(habit.estimatedMinutes) ?? 0;
    }

    var taskWorkMinutes = 0;
    var remainingTaskWorkMinutes = 0;
    for (final task in validTasks) {
      final mins = TaskEstimate.sanitize(task.estimatedMinutes) ?? 0;
      taskWorkMinutes += mins;
      if (!task.isCompleted) {
        remainingTaskWorkMinutes += mins;
      }
    }

    if (isPlanningTomorrow) {
      final greeting =
          tasksTotal > 0 ? 'Tomorrow is taking shape' : 'Plan for tomorrow';
      return TodaySummary(
        habitsCompleted: 0,
        habitsTotal: habitsTotal,
        tasksCompleted: tasksCompleted,
        tasksTotal: tasksTotal,
        habitWorkMinutes: habitWorkMinutes,
        remainingHabitWorkMinutes: habitWorkMinutes,
        taskWorkMinutes: taskWorkMinutes,
        remainingTaskWorkMinutes: remainingTaskWorkMinutes,
        combinedRatio: 0.0,
        combinedPercent: 0,
        isUnbroken: false,
        isAtRisk: false,
        greeting: greeting,
        isPlanningTomorrow: true,
      );
    }

    final todayKey = settings.logicalDayKey(now);

    final completedIds = entries
        .where((e) => e.logicalDayKey == todayKey)
        .map((e) => e.habitId)
        .toSet();
    final habitsCompleted =
        activeHabits.where((h) => completedIds.contains(h.id)).length;

    var remainingHabitWorkMinutes = 0;
    for (final habit in activeHabits) {
      if (!completedIds.contains(habit.id)) {
        remainingHabitWorkMinutes +=
            TaskEstimate.sanitize(habit.estimatedMinutes) ?? 0;
      }
    }

    final habitRatio =
        habitsTotal > 0 ? (habitsCompleted / habitsTotal).clamp(0.0, 1.0) : 0.0;
    final taskRatio =
        tasksTotal > 0 ? (tasksCompleted / tasksTotal).clamp(0.0, 1.0) : 0.0;

    final double combinedRatio;
    if (habitsTotal > 0 && tasksTotal > 0) {
      combinedRatio = (habitRatio + taskRatio) / 2.0;
    } else if (habitsTotal > 0) {
      combinedRatio = habitRatio;
    } else if (tasksTotal > 0) {
      combinedRatio = taskRatio;
    } else {
      combinedRatio = 0.0;
    }

    final hasAnything = habitsTotal > 0 || tasksTotal > 0;
    final isUnbroken = hasAnything &&
        (habitsTotal == 0 || habitsCompleted >= habitsTotal) &&
        (tasksTotal == 0 || tasksCompleted >= tasksTotal);

    final iconState = IconStateResolver.state(
      habits: activeHabits,
      entries: entries,
      asOf: now,
      settings: settings,
    );
    final isAtRisk = iconState == IconState.atRisk;

    final String greeting;
    if (!hasAnything) {
      greeting = 'Let\'s build momentum';
    } else if (isUnbroken) {
      greeting = 'You\'re unbroken today';
    } else if (isAtRisk) {
      greeting = 'Protect your streak';
    } else if (habitsCompleted == 0 && tasksCompleted == 0) {
      greeting = 'Let\'s get going';
    } else if (combinedRatio >= 0.7) {
      greeting = 'Almost unbroken';
    } else {
      greeting = 'Keep it rolling';
    }

    return TodaySummary(
      habitsCompleted: habitsCompleted,
      habitsTotal: habitsTotal,
      tasksCompleted: tasksCompleted,
      tasksTotal: tasksTotal,
      habitWorkMinutes: habitWorkMinutes,
      remainingHabitWorkMinutes: remainingHabitWorkMinutes,
      taskWorkMinutes: taskWorkMinutes,
      remainingTaskWorkMinutes: remainingTaskWorkMinutes,
      combinedRatio: combinedRatio,
      combinedPercent: (combinedRatio * 100).round().clamp(0, 100),
      isUnbroken: isUnbroken,
      isAtRisk: isAtRisk,
      greeting: greeting,
    );
  }
}
