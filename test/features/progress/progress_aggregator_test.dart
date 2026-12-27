import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/habits/models/entry.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_aggregator.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

void main() {
  group('ProgressAggregator intensity helpers', () {
    test('ratioToLevel maps boundary thresholds to 0..4', () {
      expect(ProgressAggregator.ratioToLevel(0.0), 0);
      expect(ProgressAggregator.ratioToLevel(-0.1), 0);
      expect(ProgressAggregator.ratioToLevel(0.01), 1);
      expect(ProgressAggregator.ratioToLevel(0.34), 1);
      expect(ProgressAggregator.ratioToLevel(0.35), 2);
      expect(ProgressAggregator.ratioToLevel(0.67), 2);
      expect(ProgressAggregator.ratioToLevel(0.68), 3);
      expect(ProgressAggregator.ratioToLevel(0.99), 3);
      expect(ProgressAggregator.ratioToLevel(1.0), 4);
    });
  });

  group('ProgressAggregator.compute', () {
    const settings = DaySettings(dayEndHour: 3);
    final now = DateTime(2026, 11, 23, 15, 0); // logical today: 2026-11-23

    Entry entry(String habitId, DateTime day) {
      final key = DaySettings.dayKey(day);
      return Entry(
        id: '${habitId}_$key',
        habitId: habitId,
        logicalDayKey: key,
        timestamp: day,
      );
    }

    DailyFocus focusFor(DateTime day, List<(String text, bool done)> tasks) {
      final key = DaySettings.dayKey(day);
      final slots = <String, FocusItem>{};
      for (var i = 0; i < tasks.length; i++) {
        slots['$i'] = FocusItem(id: 's$i', text: tasks[i].$1, done: tasks[i].$2);
      }
      return DailyFocus(logicalDayKey: key, slots: slots);
    }

    test('newly created habit does not downgrade past perfect days', () {
      final oldHabit = Habit(
        id: 'h_old',
        name: 'Old Habit',
        createdAt: DateTime(2026, 10, 1, 9, 0),
      );
      final newHabit = Habit(
        id: 'h_new',
        name: 'New Habit',
        createdAt: DateTime(2026, 11, 23, 9, 0), // created today only
      );

      final yesterday = DateTime(2026, 11, 22);
      final snapshot = ProgressAggregator.compute(
        activeHabits: [oldHabit, newHabit],
        entries: [entry('h_old', yesterday)],
        focusList: const [],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneMonth,
        now: now,
      );

      final yesterdaySummary = snapshot.daysByKey['2026-11-22']!;
      expect(yesterdaySummary.habitsDone, 1);
      expect(yesterdaySummary.habitsTotal, 1);
      expect(yesterdaySummary.habitsLevel, 4);
      expect(yesterdaySummary.allLevel, 4);
      expect(yesterdaySummary.isUnbroken, isTrue);
      expect(yesterdaySummary.momentumPercent, 100);

      final todaySummary = snapshot.daysByKey['2026-11-23']!;
      expect(todaySummary.habitsTotal, 2);
      expect(todaySummary.habitsDone, 0);
      expect(todaySummary.momentumPercent, 0);
    });

    test('weights habits and tasks 50/50 on task days and habits-only on task-free days', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Run',
        createdAt: DateTime(2026, 10, 1, 8, 0),
      );

      final dayWithTasks = DateTime(2026, 11, 20);
      final dayWithoutTasks = DateTime(2026, 11, 21);

      final snapshot = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: [
          entry('h_1', dayWithTasks),
          entry('h_1', dayWithoutTasks),
        ],
        focusList: [
          // 1/3 tasks done (0.333) + 1/1 habit done (1.0) => avg 0.666 => level 2
          focusFor(dayWithTasks, [
            ('Secret task 1', true),
            ('Secret task 2', false),
            ('Secret task 3', false),
          ]),
        ],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneMonth,
        now: now,
      );

      final d1 = snapshot.daysByKey['2026-11-20']!;
      expect(d1.habitsLevel, 4);
      expect(d1.tasksLevel, 1); // 1/3 = 0.333 <= 0.34 => level 1
      expect(d1.allLevel, 2); // (1.0 + 0.333) / 2 = 0.666 <= 0.67 => level 2
      expect(d1.isUnbroken, isFalse);
      expect(d1.momentumPercent, 67);

      final d2 = snapshot.daysByKey['2026-11-21']!;
      expect(d2.habitsLevel, 4);
      expect(d2.tasksTotal, 0);
      expect(d2.allLevel, 4);
      expect(d2.isUnbroken, isTrue);
      expect(d2.momentumPercent, 100);
    });

    test('computes momentumPercent for tasks-only, partial habits+tasks, and empty days', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Run',
        createdAt: DateTime(2026, 11, 10, 8, 0),
      );
      final h2 = Habit(
        id: 'h_2',
        name: 'Read',
        createdAt: DateTime(2026, 11, 10, 8, 0),
      );

      final tasksOnlyDay = DateTime(2026, 11, 5); // before habits existed
      final emptyDay = DateTime(2026, 11, 6); // no habits existed and no tasks
      final partialDay = DateTime(2026, 11, 15); // 1/2 habits + 1/2 tasks => 50%

      final snapshot = ProgressAggregator.compute(
        activeHabits: [h1, h2],
        entries: [entry('h_1', partialDay)],
        focusList: [
          focusFor(tasksOnlyDay, [
            ('Task 1', true),
            ('Task 2', false),
          ]),
          focusFor(partialDay, [
            ('Task A', true),
            ('Task B', false),
          ]),
        ],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneMonth,
        now: now,
      );

      final tasksOnlySummary = snapshot.daysByKey['2026-11-05']!;
      expect(tasksOnlySummary.habitsTotal, 0);
      expect(tasksOnlySummary.tasksDone, 1);
      expect(tasksOnlySummary.tasksTotal, 2);
      expect(tasksOnlySummary.momentumPercent, 50);

      final emptySummary = snapshot.daysByKey[DaySettings.dayKey(emptyDay)]!;
      expect(emptySummary.hasEligible, isFalse);
      expect(emptySummary.momentumPercent, 0);

      final partialSummary = snapshot.daysByKey['2026-11-15']!;
      expect(partialSummary.habitsDone, 1);
      expect(partialSummary.habitsTotal, 2);
      expect(partialSummary.tasksDone, 1);
      expect(partialSummary.tasksTotal, 2);
      expect(partialSummary.momentumPercent, 50);
    });

    test('habit summary completedDayKeys includes completed days and excludes incomplete days', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Meditate',
        createdAt: DateTime(2026, 9, 1, 8, 0),
      );

      final startDay = DateTime(2026, 10, 25); // 30-day window: Oct 25..Nov 23
      final entries = <Entry>[
        for (var i = 19; i >= 0; i--)
          entry('h_1', DateTime(startDay.year, startDay.month, startDay.day - i)),
      ];

      final snapshot = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: entries,
        focusList: const [],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneMonth,
        now: now,
      );

      final completedKeys = snapshot.habitSummaries.single.completedDayKeys;
      expect(completedKeys.contains('2026-10-25'), isTrue);
      expect(completedKeys.contains('2026-10-24'), isTrue);
      expect(completedKeys.contains('2026-10-26'), isFalse);
    });

    test('computes period-over-period delta when prior window is valid and observed', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Read',
        createdAt: DateTime(2026, 8, 1, 8, 0),
      );

      // 3 active days in previous 30d window (Sep 25..Oct 24), 10 in current 30d (Oct 25..Nov 23)
      final entries = <Entry>[
        entry('h_1', DateTime(2026, 10, 1)),
        entry('h_1', DateTime(2026, 10, 2)),
        entry('h_1', DateTime(2026, 10, 3)),
        for (var d = 1; d <= 10; d++) entry('h_1', DateTime(2026, 11, d)),
      ];

      final withDelta = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: entries,
        focusList: const [],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneMonth,
        now: now,
        observedWindowDays: 95,
      );
      // current = round(10/30 * 100) = 33, prev = round(3/30 * 100) = 10 => delta = +23
      expect(withDelta.deltaVsPreviousPercent, 23);

      // When observedWindowDays < range.days * 2, delta is suppressed (null)
      final truncated = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: entries,
        focusList: const [],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneMonth,
        now: now,
        observedWindowDays: 45,
      );
      expect(truncated.deltaVsPreviousPercent, isNull);
    });

    test('computes strongestWeekday, topHabit, and goalsCompletedInRange across 3M and 6M', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Lift',
        createdAt: DateTime(2026, 5, 1, 8, 0),
      );
      final h2 = Habit(
        id: 'h_2',
        name: 'Stretch',
        createdAt: DateTime(2026, 5, 1, 8, 0),
      );

      // Populate 8 Tuesdays in Nov/Oct/Sep so activeDaysCount >= 7 and Tuesdays dominate
      final entries = <Entry>[];
      for (var i = 0; i < 12; i++) {
        final d = DateTime(2026, 11, 17 - i * 7); // Tuesdays!
        entries.add(entry('h_1', d));
        entries.add(entry('h_2', d));
      }

      final goals = [
        Goal(
          id: 'g1',
          horizon: GoalHorizonType.weekly,
          title: 'In range completed',
          isCompleted: true,
          completedAt: DateTime(2026, 11, 10, 14),
        ),
        Goal(
          id: 'g2',
          horizon: GoalHorizonType.weekly,
          title: 'Incomplete',
          isCompleted: false,
        ),
        Goal(
          id: 'g3',
          horizon: GoalHorizonType.monthly,
          title: 'Old completed',
          isCompleted: true,
          completedAt: DateTime(2026, 6, 1, 14),
        ),
      ];

      final snapshot3M = ProgressAggregator.compute(
        activeHabits: [h1, h2],
        entries: entries,
        focusList: const [],
        goals: goals,
        settings: settings,
        range: ProgressRange.threeMonths,
        now: now,
      );

      expect(snapshot3M.daysByKey.length, 91);
      expect(snapshot3M.strongestWeekday?.weekday, DateTime.tuesday);
      expect(snapshot3M.strongestWeekday?.weekdayName, 'Tuesdays');
      expect(snapshot3M.topHabit?.habit.id, 'h_1');
      expect(snapshot3M.goalsCompletedInRange, 1);

      final snapshot6M = ProgressAggregator.compute(
        activeHabits: [h1, h2],
        entries: entries,
        focusList: const [],
        goals: goals,
        settings: settings,
        range: ProgressRange.sixMonths,
        now: now,
      );
      expect(snapshot6M.daysByKey.length, 182);
      expect(snapshot3M.chartPoints.length, 13);
      expect(snapshot3M.chartPoints.every((p) => p.isWeeklyBucket), isTrue);
      expect(snapshot6M.chartPoints.length, 26);
    });

    test('1W range produces 7-day window, daily chart points, weekly delta, and GoalsRangeSummary', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Run',
        createdAt: DateTime(2026, 10, 1, 8, 0),
      );
      final entries = [
        // 4 days in current 7d (Nov 17..Nov 23)
        entry('h_1', DateTime(2026, 11, 20)),
        entry('h_1', DateTime(2026, 11, 21)),
        entry('h_1', DateTime(2026, 11, 22)),
        entry('h_1', DateTime(2026, 11, 23)),
        // 2 days in previous 7d (Nov 10..Nov 16) -> qualifies for >= 2 active days threshold
        entry('h_1', DateTime(2026, 11, 11)),
        entry('h_1', DateTime(2026, 11, 12)),
      ];
      final customHorizons = [
        const CustomGoalHorizon(
          id: 'gh_1',
          name: 'Q4 Sprint',
          startDateKey: '2026-10-01',
          endDateKey: '2026-12-31',
        ),
      ];
      final goals = [
        const Goal(
          id: 'gw1',
          horizon: GoalHorizonType.weekly,
          title: 'Weekly 1',
        ),
        Goal(
          id: 'gm1',
          horizon: GoalHorizonType.monthly,
          title: 'Monthly 1',
          isCompleted: true,
          completedAt: DateTime(2026, 11, 22, 12),
        ),
        Goal(
          id: 'gc1',
          horizon: GoalHorizonType.custom,
          customHorizonId: 'gh_1',
          title: 'Custom win',
          isCompleted: true,
          completedAt: DateTime(2026, 11, 20, 18),
        ),
      ];
      final tasks = [
        const UpcomingTask(id: 't1', title: 'Sub 1', sourceGoalId: 'gw1', isCompleted: true),
        const UpcomingTask(id: 't2', title: 'Sub 2', sourceGoalId: 'gw1', isCompleted: false),
      ];

      final snapshot = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: entries,
        focusList: const [],
        goals: goals,
        customHorizons: customHorizons,
        tasks: tasks,
        settings: settings,
        range: ProgressRange.oneWeek,
        now: now,
        observedWindowDays: 21,
      );

      expect(snapshot.daysByKey.length, 7);
      expect(snapshot.chartPoints.length, 7);
      expect(snapshot.chartPoints.every((p) => !p.isWeeklyBucket), isTrue);
      // Current = 4/7 (57%), Prev = 2/7 (29%) => delta = +28
      expect(snapshot.deltaVsPreviousPercent, 28);

      // Custom goal completed on Nov 20 + monthly goal on Nov 22 both count in range
      expect(snapshot.goalsCompletedInRange, 2);
      expect(snapshot.daysByKey['2026-11-20']!.goalsCompleted, 1);
      expect(snapshot.daysByKey['2026-11-22']!.goalsCompleted, 1);

      expect(snapshot.goalsSummary.weekly, isNotNull);
      expect(snapshot.goalsSummary.weekly!.percent, 50); // 1 of 2 linked subtasks done
      expect(snapshot.goalsSummary.weekly!.completedTasks, 1);
      expect(snapshot.goalsSummary.weekly!.totalTasks, 2);
      expect(snapshot.goalsSummary.monthly, isNotNull);
      expect(snapshot.goalsSummary.monthly!.pace, HorizonGoalPace.completed);
      expect(snapshot.goalsSummary.customHorizons.length, 1);
      expect(snapshot.goalsSummary.customHorizons.first.title, 'Q4 Sprint');
    });

    test('marks only trailing chart point as ongoing until day is ended early or finalized', () {
      final h1 = Habit(
        id: 'h_1',
        name: 'Run',
        createdAt: DateTime(2026, 10, 1, 8, 0),
      );

      final activeSnap = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: [entry('h_1', DateTime(2026, 11, 22))],
        focusList: const [],
        goals: const [],
        settings: settings,
        range: ProgressRange.oneWeek,
        now: now,
      );
      expect(activeSnap.chartPoints.last.isOngoing, isTrue);
      for (var i = 0; i < activeSnap.chartPoints.length - 1; i++) {
        expect(activeSnap.chartPoints[i].isOngoing, isFalse);
      }

      // Ended early via settings clears isOngoing on today's point
      final endedEarlySnap = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: [entry('h_1', DateTime(2026, 11, 22))],
        focusList: const [],
        goals: const [],
        settings: settings.copyWith(earlyEndedDayKey: '2026-11-23'),
        range: ProgressRange.oneWeek,
        now: now,
      );
      expect(endedEarlySnap.chartPoints.last.isOngoing, isFalse);

      // Finalized focus doc also clears isOngoing on today's point
      final finalizedSnap = ProgressAggregator.compute(
        activeHabits: [h1],
        entries: [entry('h_1', DateTime(2026, 11, 22))],
        focusList: const [
          DailyFocus(
            logicalDayKey: '2026-11-23',
            slots: {
              '0': FocusItem(id: 't1', text: 'Task', done: false),
            },
            isFinalized: true,
          ),
        ],
        goals: const [],
        settings: settings,
        range: ProgressRange.threeMonths,
        now: now,
      );
      expect(finalizedSnap.chartPoints.last.isOngoing, isFalse);
      expect(
        ProgressAggregator.compute(
          activeHabits: [h1],
          entries: [entry('h_1', DateTime(2026, 11, 22))],
          focusList: const [],
          goals: const [],
          settings: settings,
          range: ProgressRange.threeMonths,
          now: now,
        ).chartPoints.last.isOngoing,
        isTrue,
      );
    });
  });
}
