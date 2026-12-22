import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/habits/models/entry.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/home/domain/today_summary_calculator.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

void main() {
  group('TodaySummaryCalculator', () {
    const settings = DaySettings(dayEndHour: 3, atRiskWindowHours: 4);
    final h1 = Habit(
      id: 'h_1',
      name: 'Meditate',
      createdAt: DateTime(2026, 11, 1),
    );
    final h2 = Habit(
      id: 'h_2',
      name: 'Read',
      createdAt: DateTime(2026, 11, 1),
    );

    Entry entry(String habitId, String dayKey) => Entry(
          id: '${habitId}_$dayKey',
          habitId: habitId,
          logicalDayKey: dayKey,
          timestamp: DateTime(2026, 11, 23, 12),
        );

    test('returns 0% and motivational prompt when both habits and tasks are empty', () {
      final summary = TodaySummaryCalculator.compute(
        activeHabits: const [],
        entries: const [],
        todayTasks: const [],
        now: DateTime(2026, 11, 23, 10, 0),
        settings: settings,
      );

      expect(summary.combinedPercent, 0);
      expect(summary.combinedRatio, 0.0);
      expect(summary.isUnbroken, isFalse);
      expect(summary.isAtRisk, isFalse);
      expect(summary.greeting, "Let's build momentum");
    });

    test('weights habits and tasks 50/50 and requires both for unbroken', () {
      final now = DateTime(2026, 11, 23, 14, 0);
      final dayKey = settings.logicalDayKey(now);

      // All 2 habits done, 0 of 1 tasks done => 50% (NOT unbroken)
      final halfSummary = TodaySummaryCalculator.compute(
        activeHabits: [h1, h2],
        entries: [entry('h_1', dayKey), entry('h_2', dayKey)],
        todayTasks: const [
          UpcomingTask(id: 't0', title: 'Ship PR', isCompleted: false),
        ],
        now: now,
        settings: settings,
      );
      expect(halfSummary.habitsCompleted, 2);
      expect(halfSummary.tasksCompleted, 0);
      expect(halfSummary.combinedPercent, 50);
      expect(halfSummary.isUnbroken, isFalse);
      expect(halfSummary.greeting, 'Keep it rolling');

      // Now task is also done => 100% and unbroken!
      final fullSummary = TodaySummaryCalculator.compute(
        activeHabits: [h1, h2],
        entries: [entry('h_1', dayKey), entry('h_2', dayKey)],
        todayTasks: const [
          UpcomingTask(id: 't0', title: 'Ship PR', isCompleted: true),
        ],
        now: now,
        settings: settings,
      );
      expect(fullSummary.combinedPercent, 100);
      expect(fullSummary.isUnbroken, isTrue);
      expect(fullSummary.greeting, "You're unbroken today");
    });

    test('falls back to habits-only when no tasks exist', () {
      final now = DateTime(2026, 11, 23, 14, 0);
      final dayKey = settings.logicalDayKey(now);

      final summary = TodaySummaryCalculator.compute(
        activeHabits: [h1, h2],
        entries: [entry('h_1', dayKey), entry('h_2', dayKey)],
        todayTasks: const [],
        now: now,
        settings: settings,
      );
      expect(summary.combinedPercent, 100);
      expect(summary.isUnbroken, isTrue);
    });

    test('marks summary as at-risk across dayEndHour boundary', () {
      // 1:30 AM on Nov 24 with dayEndHour=3 => logical day Nov 23, ends at 3:00 AM
      final lateNight = DateTime(2026, 11, 24, 1, 30);
      final summary = TodaySummaryCalculator.compute(
        activeHabits: [h1, h2],
        entries: const [],
        todayTasks: const [],
        now: lateNight,
        settings: settings,
      );

      expect(summary.isAtRisk, isTrue);
      expect(summary.greeting, 'Protect your streak');
    });

    test('returns calm planning summary when day is ended early', () {
      final now = DateTime(2026, 11, 23, 21, 0);
      final earlySettings = settings.copyWith(earlyEndedDayKey: '2026-11-23');

      final emptyTomorrow = TodaySummaryCalculator.compute(
        activeHabits: [h1, h2],
        entries: const [],
        todayTasks: const [],
        now: now,
        settings: earlySettings,
      );
      expect(emptyTomorrow.isPlanningTomorrow, isTrue);
      expect(emptyTomorrow.isAtRisk, isFalse);
      expect(emptyTomorrow.isUnbroken, isFalse);
      expect(emptyTomorrow.habitsCompleted, 0);
      expect(emptyTomorrow.greeting, 'Plan for tomorrow');

      final plannedTomorrow = TodaySummaryCalculator.compute(
        activeHabits: [h1, h2],
        entries: const [],
        todayTasks: const [
          UpcomingTask(id: 't0', title: 'Morning run', isCompleted: false),
        ],
        now: now,
        settings: earlySettings,
      );
      expect(plannedTomorrow.isPlanningTomorrow, isTrue);
      expect(plannedTomorrow.tasksTotal, 1);
      expect(plannedTomorrow.greeting, 'Tomorrow is taking shape');
    });

    test('computes combined habit and task work time and decreases remaining time as items complete', () {
      final now = DateTime(2026, 11, 23, 14, 0);
      final dayKey = settings.logicalDayKey(now);
      final timedHabit1 = h1.copyWith(estimatedMinutes: 30);
      final timedHabit2 = h2.copyWith(estimatedMinutes: 45);
      final tasks = [
        const UpcomingTask(
          id: 't0',
          title: 'Write spec',
          isCompleted: false,
          estimatedMinutes: 60,
        ),
        const UpcomingTask(
          id: 't1',
          title: 'Send email',
          isCompleted: false,
          estimatedMinutes: 15,
        ),
      ];

      // Initial: 75m habits + 75m tasks = 150m total, 150m remaining
      final initial = TodaySummaryCalculator.compute(
        activeHabits: [timedHabit1, timedHabit2],
        entries: const [],
        todayTasks: tasks,
        now: now,
        settings: settings,
      );
      expect(initial.habitWorkMinutes, 75);
      expect(initial.taskWorkMinutes, 75);
      expect(initial.totalWorkMinutes, 150);
      expect(initial.remainingWorkMinutes, 150);

      // Complete 1 habit (30m) and 1 task (60m) -> 60m remaining
      final partial = TodaySummaryCalculator.compute(
        activeHabits: [timedHabit1, timedHabit2],
        entries: [entry('h_1', dayKey)],
        todayTasks: [
          tasks[0].copyWith(isCompleted: true),
          tasks[1],
        ],
        now: now,
        settings: settings,
      );
      expect(partial.totalWorkMinutes, 150);
      expect(partial.remainingHabitWorkMinutes, 45);
      expect(partial.remainingTaskWorkMinutes, 15);
      expect(partial.remainingWorkMinutes, 60);
      expect(partial.completedWorkMinutes, 90);

      // Complete everything -> 0m remaining, total still 150m
      final doneAll = TodaySummaryCalculator.compute(
        activeHabits: [timedHabit1, timedHabit2],
        entries: [entry('h_1', dayKey), entry('h_2', dayKey)],
        todayTasks: [
          tasks[0].copyWith(isCompleted: true),
          tasks[1].copyWith(isCompleted: true),
        ],
        now: now,
        settings: settings,
      );
      expect(doneAll.totalWorkMinutes, 150);
      expect(doneAll.remainingWorkMinutes, 0);
    });
  });
}
