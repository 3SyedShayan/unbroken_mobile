import 'package:flutter/material.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

/// Pace status for a horizon goal group.
enum HorizonGoalPace {
  completed,
  ahead,
  onTrack,
  behind,
  notStarted,
}

/// Progress snapshot for a single [Goal] factoring in its linked [UpcomingTask] subtasks.
class GoalProgress {
  final Goal goal;
  final int completedTasks;
  final int totalTasks;
  final double ratio;
  final int percent;
  final bool isEffectivelyCompleted;

  const GoalProgress({
    required this.goal,
    required this.completedTasks,
    required this.totalTasks,
    required this.ratio,
    required this.percent,
    required this.isEffectivelyCompleted,
  });

  bool get hasSubtasks => totalTasks > 0;
}

/// Weighted progress & pace snapshot for a horizon (Weekly, Monthly, or Custom).
class HorizonGoalProgress {
  final GoalHorizonRef horizonRef;
  final CustomGoalHorizon? customHorizon;
  final String title;
  final int completedGoals;
  final int totalGoals;
  final int completedTasks;
  final int totalTasks;
  final double ratio;
  final int percent;
  final bool isComplete;
  final int daysElapsed;
  final int daysLeft;
  final double expectedPaceRatio;
  final String countdownLabel;
  final HorizonGoalPace pace;

  const HorizonGoalProgress({
    required this.horizonRef,
    this.customHorizon,
    required this.title,
    required this.completedGoals,
    required this.totalGoals,
    required this.completedTasks,
    required this.totalTasks,
    required this.ratio,
    required this.percent,
    required this.isComplete,
    required this.daysElapsed,
    required this.daysLeft,
    required this.expectedPaceRatio,
    required this.countdownLabel,
    required this.pace,
  });

  int get activeGoals => (totalGoals - completedGoals).clamp(0, totalGoals);
}

/// Resolved parent goal & horizon metadata for a task linked via `sourceGoalId`.
class GoalLinkInfo {
  final Goal goal;
  final CustomGoalHorizon? customHorizon;
  final int completedTasks;
  final int totalTasks;

  const GoalLinkInfo({
    required this.goal,
    this.customHorizon,
    required this.completedTasks,
    required this.totalTasks,
  });

  String get horizonDisplayLabel {
    switch (goal.horizon) {
      case GoalHorizonType.weekly:
        return 'Weekly Goal';
      case GoalHorizonType.monthly:
        return 'Monthly Goal';
      case GoalHorizonType.custom:
        return customHorizon?.name ?? 'Custom Goal';
    }
  }

  Color get accentColor {
    final cleanCategory = GoalCategory.sanitize(goal.category);
    if (cleanCategory != null) {
      return GoalCategory.colorFor(cleanCategory);
    }
    switch (goal.horizon) {
      case GoalHorizonType.weekly:
        return GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex);
      case GoalHorizonType.monthly:
        return GoalHorizonStyle.colorForHex(GoalHorizonStyle.monthlyColorHex);
      case GoalHorizonType.custom:
        return GoalHorizonStyle.colorForHex(customHorizon?.colorHex);
    }
  }

  IconData get iconData {
    switch (goal.horizon) {
      case GoalHorizonType.weekly:
        return GoalHorizonStyle.weeklyIcon;
      case GoalHorizonType.monthly:
        return GoalHorizonStyle.monthlyIcon;
      case GoalHorizonType.custom:
        return GoalHorizonStyle.iconFor(customHorizon?.iconKey);
    }
  }
}

/// Pure calculations for goal, horizon, and task-link progress.
abstract class GoalProgressCalculator {
  /// Computes fractional progress for a single [goal] given all [tasks].
  static GoalProgress goalProgress({
    required Goal goal,
    required List<UpcomingTask> tasks,
  }) {
    var totalTasks = 0;
    var completedTasks = 0;
    for (final task in tasks) {
      if (task.sourceGoalId == goal.id) {
        totalTasks += 1;
        if (task.isCompleted) completedTasks += 1;
      }
    }

    final bool isEffectivelyCompleted;
    final double ratio;
    if (totalTasks > 0) {
      isEffectivelyCompleted =
          goal.isCompleted || completedTasks >= totalTasks;
      ratio = isEffectivelyCompleted
          ? 1.0
          : (completedTasks / totalTasks).clamp(0.0, 1.0);
    } else {
      isEffectivelyCompleted = goal.isCompleted;
      ratio = goal.isCompleted ? 1.0 : 0.0;
    }

    return GoalProgress(
      goal: goal,
      completedTasks: completedTasks,
      totalTasks: totalTasks,
      ratio: ratio,
      percent: (ratio * 100).round().clamp(0, 100),
      isEffectivelyCompleted: isEffectivelyCompleted,
    );
  }

  /// Resolves the parent goal & horizon metadata for a task's [sourceGoalId].
  static GoalLinkInfo? resolveGoalLink({
    required String? sourceGoalId,
    required List<Goal> goals,
    required List<CustomGoalHorizon> customHorizons,
    required List<UpcomingTask> tasks,
  }) {
    final cleanId = sourceGoalId?.trim();
    if (cleanId == null || cleanId.isEmpty) return null;

    Goal? goal;
    for (final g in goals) {
      if (g.id == cleanId) {
        goal = g;
        break;
      }
    }
    if (goal == null) return null;

    CustomGoalHorizon? customHorizon;
    if (goal.horizon == GoalHorizonType.custom &&
        goal.customHorizonId != null) {
      for (final h in customHorizons) {
        if (h.id == goal.customHorizonId) {
          customHorizon = h;
          break;
        }
      }
    }

    var totalTasks = 0;
    var completedTasks = 0;
    for (final t in tasks) {
      if (t.sourceGoalId == goal.id) {
        totalTasks += 1;
        if (t.isCompleted) completedTasks += 1;
      }
    }

    return GoalLinkInfo(
      goal: goal,
      customHorizon: customHorizon,
      completedTasks: completedTasks,
      totalTasks: totalTasks,
    );
  }

  /// Computes weighted progress & pace for a horizon [ref].
  static HorizonGoalProgress computeHorizonProgress({
    required GoalHorizonRef ref,
    CustomGoalHorizon? customHorizon,
    required List<Goal> goals,
    required List<UpcomingTask> tasks,
    required DateTime today,
    bool weekStartsMonday = false,
  }) {
    final tasksByGoal = _groupTasksByGoal(tasks);
    var totalGoals = 0;
    var completedGoals = 0;
    var completedTasks = 0;
    var totalTasks = 0;
    var ratioSum = 0.0;

    for (final g in goals) {
      if (!ref.matchesGoal(g)) continue;
      totalGoals += 1;
      final linked = tasksByGoal[g.id] ?? const <UpcomingTask>[];
      final gp = goalProgress(goal: g, tasks: linked);
      if (gp.isEffectivelyCompleted) completedGoals += 1;
      completedTasks += gp.completedTasks;
      totalTasks += gp.totalTasks;
      ratioSum += gp.ratio;
    }

    final ratio =
        totalGoals > 0 ? (ratioSum / totalGoals).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).round().clamp(0, 100);
    final isComplete = totalGoals > 0 && completedGoals >= totalGoals;

    final d = DateTime(today.year, today.month, today.day);
    final int daysElapsed;
    final int daysLeft;
    final double expectedPaceRatio;
    final String countdownLabel;
    final String title;

    switch (ref.type) {
      case GoalHorizonType.weekly:
        title = GoalHorizonType.weekly.displayTitle;
        final firstWeekday =
            weekStartsMonday ? DateTime.monday : DateTime.sunday;
        final dayIndex = (d.weekday - firstWeekday + 7) % 7;
        daysElapsed = dayIndex + 1;
        daysLeft = 7 - dayIndex;
        expectedPaceRatio = (daysElapsed / 7.0).clamp(0.0, 1.0);
        countdownLabel = GoalPeriodHelper.weeklyCountdownLabel(
          d,
          weekStartsMonday: weekStartsMonday,
        );
      case GoalHorizonType.monthly:
        title = GoalHorizonType.monthly.displayTitle;
        final daysInMonth = DateTime(d.year, d.month + 1, 0).day;
        daysElapsed = d.day;
        daysLeft = daysInMonth - d.day + 1;
        expectedPaceRatio = (daysElapsed / daysInMonth).clamp(0.0, 1.0);
        countdownLabel = GoalPeriodHelper.monthlyCountdownLabel(d);
      case GoalHorizonType.custom:
        title = customHorizon?.name ?? GoalHorizonType.custom.displayTitle;
        if (customHorizon != null) {
          final summary =
              GoalPeriodHelper.customTimelineSummary(customHorizon, d);
          countdownLabel = summary.countdownLabel;
          final start = DaySettings.startOfDay(customHorizon.startDateKey);
          final end = DaySettings.startOfDay(customHorizon.endDateKey);
          if (start != null && end != null) {
            final utcStart = DateTime.utc(start.year, start.month, start.day);
            final utcEnd = DateTime.utc(end.year, end.month, end.day);
            final utcD = DateTime.utc(d.year, d.month, d.day);
            final totalSpan = (utcEnd.difference(utcStart).inDays + 1).clamp(
              1,
              36500,
            );
            if (utcD.isBefore(utcStart)) {
              daysElapsed = 0;
              daysLeft = totalSpan;
            } else if (utcD.isAfter(utcEnd)) {
              daysElapsed = totalSpan;
              daysLeft = 0;
            } else {
              daysElapsed = utcD.difference(utcStart).inDays + 1;
              daysLeft = utcEnd.difference(utcD).inDays + 1;
            }
            expectedPaceRatio = (daysElapsed / totalSpan).clamp(0.0, 1.0);
          } else {
            daysElapsed = 1;
            daysLeft = 1;
            expectedPaceRatio = 0.5;
          }
        } else {
          daysElapsed = 1;
          daysLeft = 1;
          expectedPaceRatio = 0.5;
          countdownLabel = '';
        }
    }

    final HorizonGoalPace pace;
    if (totalGoals == 0) {
      pace = HorizonGoalPace.notStarted;
    } else if (completedGoals >= totalGoals) {
      pace = HorizonGoalPace.completed;
    } else if (ratio <= 0.0) {
      pace = daysLeft <= 2
          ? HorizonGoalPace.behind
          : HorizonGoalPace.notStarted;
    } else if (ratio >= expectedPaceRatio + 0.1) {
      pace = HorizonGoalPace.ahead;
    } else if (ratio >= expectedPaceRatio - 0.15) {
      pace = HorizonGoalPace.onTrack;
    } else {
      pace = HorizonGoalPace.behind;
    }

    return HorizonGoalProgress(
      horizonRef: ref,
      customHorizon: customHorizon,
      title: title,
      completedGoals: completedGoals,
      totalGoals: totalGoals,
      completedTasks: completedTasks,
      totalTasks: totalTasks,
      ratio: ratio,
      percent: percent,
      isComplete: isComplete,
      daysElapsed: daysElapsed,
      daysLeft: daysLeft,
      expectedPaceRatio: expectedPaceRatio,
      countdownLabel: countdownLabel,
      pace: pace,
    );
  }

  static Map<String, List<UpcomingTask>> _groupTasksByGoal(
    List<UpcomingTask> tasks,
  ) {
    final map = <String, List<UpcomingTask>>{};
    for (final task in tasks) {
      final goalId = task.sourceGoalId?.trim();
      if (goalId != null && goalId.isNotEmpty) {
        map.putIfAbsent(goalId, () => <UpcomingTask>[]).add(task);
      }
    }
    return map;
  }
}
