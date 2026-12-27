import 'package:intl/intl.dart';
import 'package:unbroken_mobile/features/core/focus/domain/focus_streak_calculator.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/habits/domain/streak_calculator.dart';
import 'package:unbroken_mobile/features/core/habits/models/entry.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_models.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

abstract class ProgressAggregator {
  static const Map<int, String> _weekdayNames = {
    DateTime.monday: 'Mondays',
    DateTime.tuesday: 'Tuesdays',
    DateTime.wednesday: 'Wednesdays',
    DateTime.thursday: 'Thursdays',
    DateTime.friday: 'Fridays',
    DateTime.saturday: 'Saturdays',
    DateTime.sunday: 'Sundays',
  };

  /// Maps a completion ratio in [0.0, 1.0] to a 5-level GitHub intensity bucket (0..4).
  static int ratioToLevel(double ratio) {
    if (ratio <= 0.0) return 0;
    if (ratio <= 0.34) return 1;
    if (ratio <= 0.67) return 2;
    if (ratio < 1.0) return 3;
    return 4;
  }

  static ProgressSnapshot compute({
    required List<Habit> activeHabits,
    required List<Entry> entries,
    required List<DailyFocus> focusList,
    required List<Goal> goals,
    List<CustomGoalHorizon> customHorizons = const [],
    List<UpcomingTask> tasks = const [],
    required DaySettings settings,
    required ProgressRange range,
    required DateTime now,
    int? observedWindowDays,
  }) {
    final today = settings.logicalDay(now);
    final endDay = DateTime(today.year, today.month, today.day);
    final startDay = DateTime(
      endDay.year,
      endDay.month,
      endDay.day - (range.days - 1),
    );

    // Index entries by dayKey and by habitId for O(1) lookups.
    final habitsDoneByDay = <String, Set<String>>{};
    final daysDoneByHabit = <String, Set<String>>{};
    for (final entry in entries) {
      habitsDoneByDay
          .putIfAbsent(entry.logicalDayKey, () => <String>{})
          .add(entry.habitId);
      daysDoneByHabit
          .putIfAbsent(entry.habitId, () => <String>{})
          .add(entry.logicalDayKey);
    }

    // Index focus documents by logicalDayKey.
    final focusByDay = <String, DailyFocus>{
      for (final f in focusList) f.logicalDayKey: f,
    };

    // Index goal completions by logicalDayKey across all goals (including archived folders).
    final completedGoalsByDayKey = <String, int>{};
    var goalsCompletedInRange = 0;
    for (final goal in goals) {
      if (!goal.isCompleted || goal.completedAt == null) continue;
      final completedLogicalDay = settings.logicalDay(goal.completedAt!);
      if (!completedLogicalDay.isBefore(startDay) &&
          !completedLogicalDay.isAfter(endDay)) {
        goalsCompletedInRange += 1;
        final key = DaySettings.dayKey(completedLogicalDay);
        completedGoalsByDayKey[key] = (completedGoalsByDayKey[key] ?? 0) + 1;
      }
    }

    // Precompute logical creation day for each active habit.
    final habitCreatedDay = <String, DateTime>{
      for (final h in activeHabits) h.id: settings.logicalDay(h.createdAt),
    };

    final currentPeriod = _evaluateWindow(
      startDay: startDay,
      endDay: endDay,
      activeHabits: activeHabits,
      habitCreatedDay: habitCreatedDay,
      habitsDoneByDay: habitsDoneByDay,
      focusByDay: focusByDay,
      completedGoalsByDayKey: completedGoalsByDayKey,
    );

    int? deltaVsPrevious;
    final canComputeDelta =
        observedWindowDays == null || observedWindowDays >= range.days * 2;
    if (canComputeDelta) {
      final prevEnd = DateTime(startDay.year, startDay.month, startDay.day - 1);
      final prevStart = DateTime(
        prevEnd.year,
        prevEnd.month,
        prevEnd.day - (range.days - 1),
      );
      final prevPeriod = _evaluateWindow(
        startDay: prevStart,
        endDay: prevEnd,
        activeHabits: activeHabits,
        habitCreatedDay: habitCreatedDay,
        habitsDoneByDay: habitsDoneByDay,
        focusByDay: focusByDay,
        completedGoalsByDayKey: const {},
      );
      final minPrevActiveDays = range == ProgressRange.oneWeek ? 2 : 3;
      if (prevPeriod.activeDaysCount >= minPrevActiveDays &&
          prevPeriod.eligibleDaysCount > 0) {
        deltaVsPrevious =
            currentPeriod.consistencyPercent - prevPeriod.consistencyPercent;
      }
    }

    // Per-habit summaries preserving caller's activeHabits order.
    final habitSummaries = <HabitRangeSummary>[];
    var bestHabitStreak = 0;
    var activeStreaksCount = 0;

    for (final habit in activeHabits) {
      final completedKeys = daysDoneByHabit[habit.id] ?? const <String>{};
      final created = habitCreatedDay[habit.id]!;
      var completedInRange = 0;
      var eligibleInRange = 0;

      var cursor = startDay;
      while (!cursor.isAfter(endDay)) {
        final key = DaySettings.dayKey(cursor);
        final done = completedKeys.contains(key);
        if (done) completedInRange += 1;
        if (!created.isAfter(cursor) || done) {
          eligibleInRange += 1;
        }
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
      }

      final consistency = eligibleInRange > 0
          ? (completedInRange / eligibleInRange * 100).round().clamp(0, 100)
          : 0;

      final stats = StreakCalculator.stats(
        habit: habit,
        entries: entries,
        asOf: now,
        settings: settings,
      );

      if (stats.best > bestHabitStreak) bestHabitStreak = stats.best;
      if (stats.current > 0) activeStreaksCount += 1;

      habitSummaries.add(
        HabitRangeSummary(
          habit: habit,
          completedDaysInRange: completedInRange,
          eligibleDaysInRange: eligibleInRange,
          consistencyPercent: consistency,
          currentStreak: stats.current,
          bestStreak: stats.best,
          completedDayKeys: Set<String>.unmodifiable(completedKeys),
        ),
      );
    }

    final taskStats = FocusStreakCalculator.stats(
      focusList: focusList,
      asOf: now,
      settings: settings,
    );

    final taskSummary = TaskRangeSummary(
      currentStreak: taskStats.current,
      bestStreak: taskStats.best,
      clearedDaysInRange: currentPeriod.tasksClearedDays,
      trackedDaysInRange: currentPeriod.tasksTrackedDays,
      completionRatePercent: currentPeriod.taskCompletionRatePercent,
    );

    final strongestWeekday = _computeStrongestWeekday(
      activeDaysCount: currentPeriod.activeDaysCount,
      weekdayRatios: currentPeriod.weekdayRatios,
    );

    HabitRangeSummary? topHabit;
    for (final summary in habitSummaries) {
      if (summary.completedDaysInRange == 0) continue;
      if (topHabit == null ||
          summary.consistencyPercent > topHabit.consistencyPercent ||
          (summary.consistencyPercent == topHabit.consistencyPercent &&
              summary.completedDaysInRange > topHabit.completedDaysInRange)) {
        topHabit = summary;
      }
    }

    final todayKey = DaySettings.dayKey(endDay);
    final isTodayFinalized = settings.isDayEndedEarly(now) ||
        (focusByDay[todayKey]?.isFinalized ?? false);

    final chartPoints = _buildChartPoints(
      range: range,
      startDay: startDay,
      endDay: endDay,
      dayEvalByKey: currentPeriod.dayEvalByKey,
      isTodayFinalized: isTodayFinalized,
    );

    final goalsSummary = _computeGoalsSummary(
      customHorizons: customHorizons,
      goals: goals,
      tasks: tasks,
      today: endDay,
      weekStartsMonday: settings.weekStartMonday,
      completedInRange: goalsCompletedInRange,
      completedGoalsByDayKey: completedGoalsByDayKey,
    );

    return ProgressSnapshot(
      range: range,
      startDay: startDay,
      endDay: endDay,
      daysByKey: currentPeriod.daysByKey,
      consistencyPercent: currentPeriod.consistencyPercent,
      deltaVsPreviousPercent: deltaVsPrevious,
      activeDaysCount: currentPeriod.activeDaysCount,
      unbrokenDaysCount: currentPeriod.unbrokenDaysCount,
      bestHabitStreak: bestHabitStreak,
      activeStreaksCount: activeStreaksCount,
      taskSummary: taskSummary,
      habitSummaries: habitSummaries,
      strongestWeekday: strongestWeekday,
      topHabit: topHabit,
      goalsCompletedInRange: goalsCompletedInRange,
      chartPoints: chartPoints,
      goalsSummary: goalsSummary,
    );
  }

  static GoalsRangeSummary _computeGoalsSummary({
    required List<CustomGoalHorizon> customHorizons,
    required List<Goal> goals,
    required List<UpcomingTask> tasks,
    required DateTime today,
    required bool weekStartsMonday,
    required int completedInRange,
    required Map<String, int> completedGoalsByDayKey,
  }) {
    final weeklyRaw = GoalProgressCalculator.computeHorizonProgress(
      ref: const GoalHorizonRef.weekly(),
      goals: goals,
      tasks: tasks,
      today: today,
      weekStartsMonday: weekStartsMonday,
    );
    final weekly = weeklyRaw.totalGoals > 0 ? weeklyRaw : null;

    final monthlyRaw = GoalProgressCalculator.computeHorizonProgress(
      ref: const GoalHorizonRef.monthly(),
      goals: goals,
      tasks: tasks,
      today: today,
      weekStartsMonday: weekStartsMonday,
    );
    final monthly = monthlyRaw.totalGoals > 0 ? monthlyRaw : null;

    final sortedCustom = List<CustomGoalHorizon>.from(customHorizons)
      ..sort((a, b) {
        final endCmp = a.endDateKey.compareTo(b.endDateKey);
        if (endCmp != 0) return endCmp;
        return a.sortOrder.compareTo(b.sortOrder);
      });
    final customProgress = <HorizonGoalProgress>[];
    for (final h in sortedCustom) {
      final cp = GoalProgressCalculator.computeHorizonProgress(
        ref: GoalHorizonRef.custom(h.id),
        customHorizon: h,
        goals: goals,
        tasks: tasks,
        today: today,
        weekStartsMonday: weekStartsMonday,
      );
      if (cp.totalGoals > 0) {
        customProgress.add(cp);
      }
    }

    final allActiveHorizons = <HorizonGoalProgress>[
      ?weekly,
      ?monthly,
      ...customProgress,
    ];
    var totalGoals = 0;
    var ratioSum = 0.0;
    for (final hp in allActiveHorizons) {
      totalGoals += hp.totalGoals;
      ratioSum += hp.ratio * hp.totalGoals;
    }
    final overallRatio =
        totalGoals > 0 ? (ratioSum / totalGoals).clamp(0.0, 1.0) : 0.0;
    final totalActiveGoals = goals.where((g) => !g.isCompleted).length;

    return GoalsRangeSummary(
      weekly: weekly,
      monthly: monthly,
      customHorizons: List.unmodifiable(customProgress),
      totalActiveGoals: totalActiveGoals,
      completedInRange: completedInRange,
      overallRatio: overallRatio,
      completedGoalsByDayKey: Map.unmodifiable(completedGoalsByDayKey),
    );
  }

  static List<ProgressChartPoint> _buildChartPoints({
    required ProgressRange range,
    required DateTime startDay,
    required DateTime endDay,
    required Map<String, _DayEval> dayEvalByKey,
    required bool isTodayFinalized,
  }) {
    final shortWeekFmt = DateFormat('EEE');
    final shortDateFmt = DateFormat('MMM d');
    final detailDateFmt = DateFormat('EEE, MMM d');

    if (range == ProgressRange.oneWeek || range == ProgressRange.oneMonth) {
      final points = <ProgressChartPoint>[];
      var cursor = startDay;
      while (!cursor.isAfter(endDay)) {
        final key = DaySettings.dayKey(cursor);
        final eval = dayEvalByKey[key];
        final label = range == ProgressRange.oneWeek
            ? shortWeekFmt.format(cursor)
            : shortDateFmt.format(cursor);
        points.add(
          ProgressChartPoint(
            startDay: cursor,
            endDay: cursor,
            label: label,
            detailLabel: detailDateFmt.format(cursor),
            allPercent: eval?.allPercent ?? 0,
            habitsPercent: eval?.habitsPercent ?? 0,
            tasksPercent: eval?.tasksPercent ?? 0,
            hasEligible: eval?.hasEligible ?? false,
            habitsDone: eval?.summary.habitsDone ?? 0,
            habitsTotal: eval?.summary.habitsTotal ?? 0,
            tasksDone: eval?.summary.tasksDone ?? 0,
            tasksTotal: eval?.summary.tasksTotal ?? 0,
            unbrokenDays: (eval?.summary.isUnbroken ?? false) ? 1 : 0,
            goalsCompleted: eval?.summary.goalsCompleted ?? 0,
            isWeeklyBucket: false,
            isOngoing: cursor == endDay && !isTodayFinalized,
          ),
        );
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
      }
      return List.unmodifiable(points);
    }

    // 3M (13 weeks) & 6M (26 weeks): consecutive 7-day buckets.
    final points = <ProgressChartPoint>[];
    var bucketStart = startDay;
    while (!bucketStart.isAfter(endDay)) {
      final rawEnd = DateTime(
        bucketStart.year,
        bucketStart.month,
        bucketStart.day + 6,
      );
      final bucketEnd = rawEnd.isAfter(endDay) ? endDay : rawEnd;

      var allSum = 0.0;
      var allEligibleCount = 0;
      var habitsSum = 0.0;
      var habitsEligibleCount = 0;
      var tasksSum = 0.0;
      var tasksEligibleCount = 0;

      var habitsDone = 0;
      var habitsTotal = 0;
      var tasksDone = 0;
      var tasksTotal = 0;
      var unbrokenDays = 0;
      var goalsCompleted = 0;

      var day = bucketStart;
      while (!day.isAfter(bucketEnd)) {
        final eval = dayEvalByKey[DaySettings.dayKey(day)];
        if (eval != null) {
          if (eval.hasEligible) {
            allSum += eval.allRatio;
            allEligibleCount += 1;
          }
          if (eval.summary.habitsTotal > 0) {
            habitsSum += eval.habitRatio;
            habitsEligibleCount += 1;
          }
          if (eval.summary.tasksTotal > 0) {
            tasksSum += eval.taskRatio;
            tasksEligibleCount += 1;
          }
          habitsDone += eval.summary.habitsDone;
          habitsTotal += eval.summary.habitsTotal;
          tasksDone += eval.summary.tasksDone;
          tasksTotal += eval.summary.tasksTotal;
          if (eval.summary.isUnbroken) unbrokenDays += 1;
          goalsCompleted += eval.summary.goalsCompleted;
        }
        day = DateTime(day.year, day.month, day.day + 1);
      }

      final allPercent = allEligibleCount > 0
          ? (allSum / allEligibleCount * 100).round().clamp(0, 100)
          : 0;
      final habitsPercent = habitsEligibleCount > 0
          ? (habitsSum / habitsEligibleCount * 100).round().clamp(0, 100)
          : 0;
      final tasksPercent = tasksEligibleCount > 0
          ? (tasksSum / tasksEligibleCount * 100).round().clamp(0, 100)
          : 0;

      points.add(
        ProgressChartPoint(
          startDay: bucketStart,
          endDay: bucketEnd,
          label: shortDateFmt.format(bucketStart),
          detailLabel:
              '${shortDateFmt.format(bucketStart)} – ${shortDateFmt.format(bucketEnd)}',
          allPercent: allPercent,
          habitsPercent: habitsPercent,
          tasksPercent: tasksPercent,
          hasEligible: allEligibleCount > 0,
          habitsDone: habitsDone,
          habitsTotal: habitsTotal,
          tasksDone: tasksDone,
          tasksTotal: tasksTotal,
          unbrokenDays: unbrokenDays,
          goalsCompleted: goalsCompleted,
          isWeeklyBucket: true,
          isOngoing: bucketEnd == endDay && !isTodayFinalized,
        ),
      );

      bucketStart = DateTime(
        bucketStart.year,
        bucketStart.month,
        bucketStart.day + 7,
      );
    }

    return List.unmodifiable(points);
  }

  static _WindowEval _evaluateWindow({
    required DateTime startDay,
    required DateTime endDay,
    required List<Habit> activeHabits,
    required Map<String, DateTime> habitCreatedDay,
    required Map<String, Set<String>> habitsDoneByDay,
    required Map<String, DailyFocus> focusByDay,
    required Map<String, int> completedGoalsByDayKey,
  }) {
    final daysByKey = <String, ActivityDaySummary>{};
    final dayEvalByKey = <String, _DayEval>{};
    final weekdayRatios = <int, List<double>>{};

    var sumAllRatio = 0.0;
    var eligibleDaysCount = 0;
    var activeDaysCount = 0;
    var unbrokenDaysCount = 0;
    var tasksClearedDays = 0;
    var tasksTrackedDays = 0;
    var sumTaskRatio = 0.0;

    var cursor = startDay;
    while (!cursor.isAfter(endDay)) {
      final key = DaySettings.dayKey(cursor);
      final doneSet = habitsDoneByDay[key] ?? const <String>{};

      var eligibleHabits = 0;
      var habitsDone = 0;
      for (final h in activeHabits) {
        final didComplete = doneSet.contains(h.id);
        final created = habitCreatedDay[h.id]!;
        if (!created.isAfter(cursor) || didComplete) {
          eligibleHabits += 1;
          if (didComplete) habitsDone += 1;
        }
      }

      final habitRatio = eligibleHabits > 0
          ? (habitsDone / eligibleHabits).clamp(0.0, 1.0)
          : 0.0;

      final focus = focusByDay[key];
      final focusItems = focus?.itemsList ?? const [];
      final tasksTotal = focusItems.length;
      final tasksDone = focusItems.where((it) => it.done).length;
      final taskRatio = tasksTotal > 0
          ? (tasksDone / tasksTotal).clamp(0.0, 1.0)
          : 0.0;

      if (tasksTotal > 0) {
        tasksTrackedDays += 1;
        sumTaskRatio += taskRatio;
        if (tasksDone >= tasksTotal) {
          tasksClearedDays += 1;
        }
      }

      final double allRatio;
      if (eligibleHabits > 0 && tasksTotal > 0) {
        allRatio = (habitRatio + taskRatio) / 2.0;
      } else if (eligibleHabits > 0) {
        allRatio = habitRatio;
      } else if (tasksTotal > 0) {
        allRatio = taskRatio;
      } else {
        allRatio = 0.0;
      }

      final momentumPercent = (allRatio * 100).round().clamp(0, 100);
      final goalsCompleted = completedGoalsByDayKey[key] ?? 0;

      final hasAnyActivity = habitsDone > 0 || tasksDone > 0;
      if (hasAnyActivity) activeDaysCount += 1;

      final hasEligible = eligibleHabits > 0 || tasksTotal > 0;
      if (hasEligible) {
        eligibleDaysCount += 1;
        sumAllRatio += allRatio;
        weekdayRatios
            .putIfAbsent(cursor.weekday, () => <double>[])
            .add(allRatio);
      }

      final isUnbroken =
          hasEligible &&
          (eligibleHabits == 0 || habitsDone >= eligibleHabits) &&
          (tasksTotal == 0 || tasksDone >= tasksTotal);
      if (isUnbroken) unbrokenDaysCount += 1;

      final allLevel = isUnbroken
          ? 4
          : ratioToLevel(allRatio >= 1.0 ? 0.99 : allRatio);

      final summary = ActivityDaySummary(
        day: cursor,
        dayKey: key,
        habitsDone: habitsDone,
        habitsTotal: eligibleHabits,
        tasksDone: tasksDone,
        tasksTotal: tasksTotal,
        allLevel: allLevel,
        habitsLevel: ratioToLevel(habitRatio),
        tasksLevel: ratioToLevel(taskRatio),
        isUnbroken: isUnbroken,
        momentumPercent: momentumPercent,
        goalsCompleted: goalsCompleted,
      );

      daysByKey[key] = summary;
      dayEvalByKey[key] = _DayEval(
        summary: summary,
        allRatio: allRatio,
        habitRatio: habitRatio,
        taskRatio: taskRatio,
        allPercent: momentumPercent,
        habitsPercent: (habitRatio * 100).round().clamp(0, 100),
        tasksPercent: (taskRatio * 100).round().clamp(0, 100),
        hasEligible: hasEligible,
      );

      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }

    final consistencyPercent = eligibleDaysCount > 0
        ? (sumAllRatio / eligibleDaysCount * 100).round().clamp(0, 100)
        : 0;
    final taskCompletionRatePercent = tasksTrackedDays > 0
        ? (sumTaskRatio / tasksTrackedDays * 100).round().clamp(0, 100)
        : 0;

    return _WindowEval(
      daysByKey: daysByKey,
      dayEvalByKey: dayEvalByKey,
      consistencyPercent: consistencyPercent,
      eligibleDaysCount: eligibleDaysCount,
      activeDaysCount: activeDaysCount,
      unbrokenDaysCount: unbrokenDaysCount,
      tasksClearedDays: tasksClearedDays,
      tasksTrackedDays: tasksTrackedDays,
      taskCompletionRatePercent: taskCompletionRatePercent,
      weekdayRatios: weekdayRatios,
    );
  }

  static DayOfWeekInsight? _computeStrongestWeekday({
    required int activeDaysCount,
    required Map<int, List<double>> weekdayRatios,
  }) {
    if (activeDaysCount < 7 || weekdayRatios.isEmpty) return null;

    int? bestWeekday;
    double bestAvg = -1.0;

    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      final list = weekdayRatios[weekday];
      if (list == null || list.isEmpty) continue;
      final avg = list.reduce((a, b) => a + b) / list.length;
      if (avg > bestAvg) {
        bestAvg = avg;
        bestWeekday = weekday;
      }
    }

    if (bestWeekday == null || bestAvg <= 0.0) return null;
    return DayOfWeekInsight(
      weekday: bestWeekday,
      weekdayName: _weekdayNames[bestWeekday] ?? '',
      averagePercent: (bestAvg * 100).round().clamp(0, 100),
    );
  }
}

class _DayEval {
  final ActivityDaySummary summary;
  final double allRatio;
  final double habitRatio;
  final double taskRatio;
  final int allPercent;
  final int habitsPercent;
  final int tasksPercent;
  final bool hasEligible;

  const _DayEval({
    required this.summary,
    required this.allRatio,
    required this.habitRatio,
    required this.taskRatio,
    required this.allPercent,
    required this.habitsPercent,
    required this.tasksPercent,
    required this.hasEligible,
  });
}

class _WindowEval {
  final Map<String, ActivityDaySummary> daysByKey;
  final Map<String, _DayEval> dayEvalByKey;
  final int consistencyPercent;
  final int eligibleDaysCount;
  final int activeDaysCount;
  final int unbrokenDaysCount;
  final int tasksClearedDays;
  final int tasksTrackedDays;
  final int taskCompletionRatePercent;
  final Map<int, List<double>> weekdayRatios;

  const _WindowEval({
    required this.daysByKey,
    required this.dayEvalByKey,
    required this.consistencyPercent,
    required this.eligibleDaysCount,
    required this.activeDaysCount,
    required this.unbrokenDaysCount,
    required this.tasksClearedDays,
    required this.tasksTrackedDays,
    required this.taskCompletionRatePercent,
    required this.weekdayRatios,
  });
}
