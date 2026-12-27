import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';

enum ActivityFilter {
  all('All'),
  habits('Habits'),
  tasks('Tasks');

  final String label;
  const ActivityFilter(this.label);
}

class ActivityDaySummary {
  final DateTime day;
  final String dayKey;
  final int habitsDone;
  final int habitsTotal;
  final int tasksDone;
  final int tasksTotal;
  final int allLevel;
  final int habitsLevel;
  final int tasksLevel;
  final bool isUnbroken;
  final int momentumPercent;
  final int goalsCompleted;

  const ActivityDaySummary({
    required this.day,
    required this.dayKey,
    required this.habitsDone,
    required this.habitsTotal,
    required this.tasksDone,
    required this.tasksTotal,
    required this.allLevel,
    required this.habitsLevel,
    required this.tasksLevel,
    required this.isUnbroken,
    required this.momentumPercent,
    this.goalsCompleted = 0,
  });

  bool get hasEligible => habitsTotal > 0 || tasksTotal > 0;
  bool get hasAnyActivityOrGoal => hasEligible || goalsCompleted > 0;

  int levelFor(ActivityFilter filter) {
    switch (filter) {
      case ActivityFilter.all:
        return allLevel;
      case ActivityFilter.habits:
        return habitsLevel;
      case ActivityFilter.tasks:
        return tasksLevel;
    }
  }
}

/// A single plotted point on the Progress line graph (daily for 1W/1M, 7-day average for 3M/6M).
class ProgressChartPoint {
  final DateTime startDay;
  final DateTime endDay;
  final String label;
  final String detailLabel;
  final int allPercent;
  final int habitsPercent;
  final int tasksPercent;
  final bool hasEligible;
  final int habitsDone;
  final int habitsTotal;
  final int tasksDone;
  final int tasksTotal;
  final int unbrokenDays;
  final int goalsCompleted;
  final bool isWeeklyBucket;
  final bool isOngoing;

  const ProgressChartPoint({
    required this.startDay,
    required this.endDay,
    required this.label,
    required this.detailLabel,
    required this.allPercent,
    required this.habitsPercent,
    required this.tasksPercent,
    required this.hasEligible,
    required this.habitsDone,
    required this.habitsTotal,
    required this.tasksDone,
    required this.tasksTotal,
    required this.unbrokenDays,
    required this.goalsCompleted,
    required this.isWeeklyBucket,
    this.isOngoing = false,
  });

  int percentFor(ActivityFilter filter) {
    switch (filter) {
      case ActivityFilter.all:
        return allPercent;
      case ActivityFilter.habits:
        return habitsPercent;
      case ActivityFilter.tasks:
        return tasksPercent;
    }
  }
}

/// Aggregated Weekly, Monthly, and Custom horizon Goals progress within a Progress window.
class GoalsRangeSummary {
  final HorizonGoalProgress? weekly;
  final HorizonGoalProgress? monthly;
  final List<HorizonGoalProgress> customHorizons;
  final int totalActiveGoals;
  final int completedInRange;
  final double overallRatio;
  final Map<String, int> completedGoalsByDayKey;

  const GoalsRangeSummary({
    required this.weekly,
    required this.monthly,
    required this.customHorizons,
    required this.totalActiveGoals,
    required this.completedInRange,
    required this.overallRatio,
    required this.completedGoalsByDayKey,
  });

  const GoalsRangeSummary.empty()
      : weekly = null,
        monthly = null,
        customHorizons = const [],
        totalActiveGoals = 0,
        completedInRange = 0,
        overallRatio = 0.0,
        completedGoalsByDayKey = const {};

  bool get hasAnyData =>
      weekly != null ||
      monthly != null ||
      customHorizons.isNotEmpty ||
      completedInRange > 0;
}

class HabitRangeSummary {
  final Habit habit;
  final int completedDaysInRange;
  final int eligibleDaysInRange;
  final int consistencyPercent;
  final int currentStreak;
  final int bestStreak;
  final Set<String> completedDayKeys;

  const HabitRangeSummary({
    required this.habit,
    required this.completedDaysInRange,
    required this.eligibleDaysInRange,
    required this.consistencyPercent,
    required this.currentStreak,
    required this.bestStreak,
    required this.completedDayKeys,
  });
}

class TaskRangeSummary {
  final int currentStreak;
  final int bestStreak;
  final int clearedDaysInRange;
  final int trackedDaysInRange;
  final int completionRatePercent;

  const TaskRangeSummary({
    required this.currentStreak,
    required this.bestStreak,
    required this.clearedDaysInRange,
    required this.trackedDaysInRange,
    required this.completionRatePercent,
  });
}

class DayOfWeekInsight {
  final int weekday;
  final String weekdayName;
  final int averagePercent;

  const DayOfWeekInsight({
    required this.weekday,
    required this.weekdayName,
    required this.averagePercent,
  });
}

class ProgressSnapshot {
  final ProgressRange range;
  final DateTime startDay;
  final DateTime endDay;
  final Map<String, ActivityDaySummary> daysByKey;
  final int consistencyPercent;
  final int? deltaVsPreviousPercent;
  final int activeDaysCount;
  final int unbrokenDaysCount;
  final int bestHabitStreak;
  final int activeStreaksCount;
  final TaskRangeSummary taskSummary;
  final List<HabitRangeSummary> habitSummaries;
  final DayOfWeekInsight? strongestWeekday;
  final HabitRangeSummary? topHabit;
  final int goalsCompletedInRange;
  final List<ProgressChartPoint> chartPoints;
  final GoalsRangeSummary goalsSummary;

  const ProgressSnapshot({
    required this.range,
    required this.startDay,
    required this.endDay,
    required this.daysByKey,
    required this.consistencyPercent,
    required this.deltaVsPreviousPercent,
    required this.activeDaysCount,
    required this.unbrokenDaysCount,
    required this.bestHabitStreak,
    required this.activeStreaksCount,
    required this.taskSummary,
    required this.habitSummaries,
    required this.strongestWeekday,
    required this.topHabit,
    required this.goalsCompletedInRange,
    this.chartPoints = const [],
    this.goalsSummary = const GoalsRangeSummary.empty(),
  });
}
