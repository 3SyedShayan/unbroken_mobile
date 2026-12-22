import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/models/streak_stats.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_row_card.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _RecordingHabitsRepo extends HabitsRepo {
  final List<({Map<String, dynamic> data, bool isUpdate})> upserts = [];
  final StreamController<List<Map<String, dynamic>>> habitsController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  _RecordingHabitsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) =>
      habitsController.stream;

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) => Stream.value(const []);

  @override
  Future<void> upsertHabit(
    String uid,
    Map<String, dynamic> habitData, {
    bool isUpdate = false,
    List<String>? appendHabitOrder,
  }) async {
    upserts.add((
      data: Map<String, dynamic>.from(habitData),
      isUpdate: isUpdate,
    ));
  }

  @override
  Future<void> deleteHabit(String uid, String habitId) async {}

  Future<void> dispose() => habitsController.close();
}

class _FakeHabitNotificationService extends LocalNotificationService {
  _FakeHabitNotificationService() : super.test();

  final List<({String habitId, String name, int startMinutes})> scheduled = [];
  final List<String> cancelled = [];

  @override
  Future<void> scheduleHabitReminder({
    required String habitId,
    required String habitName,
    String emoji = '',
    required int startMinutes,
  }) async {
    scheduled.add((
      habitId: habitId,
      name: habitName,
      startMinutes: startMinutes,
    ));
  }

  @override
  Future<void> cancelHabitReminder(String habitId) async {
    cancelled.add(habitId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const settings = DaySettings(
    dayEndHour: 3,
    sleepTimeMinutes: 23 * 60,
    wakeTimeMinutes: 7 * 60,
  );

  group('Habit scheduling model', () {
    test('round-trips scheduledStartMinutes and reminderEnabled', () {
      final habit = Habit(
        id: 'h_run',
        name: 'Morning Run',
        emoji: '🏃',
        scheduledStartMinutes: 7 * 60 + 30,
        reminderEnabled: true,
        estimatedMinutes: 30,
        createdAt: DateTime(2026, 12, 23),
      );

      expect(habit.isScheduled, isTrue);
      final roundTripped = Habit.fromJson(habit.toJson());
      expect(roundTripped.scheduledStartMinutes, 450);
      expect(roundTripped.reminderEnabled, isTrue);
      expect(roundTripped.isScheduled, isTrue);
    });

    test('sanitizes out-of-range scheduledStartMinutes to null', () {
      final json = Habit(
        id: 'h_bad',
        name: 'Invalid',
        createdAt: DateTime(2026, 12, 23),
      ).toJson();
      json['scheduledStartMinutes'] = 1500;
      final parsed = Habit.fromJson(json);
      expect(parsed.scheduledStartMinutes, isNull);
      expect(parsed.isScheduled, isFalse);
    });
  });

  group('DaySchedulePlanner unified tasks + habits', () {
    final now = DateTime(2026, 12, 23, 8, 45);
    final habit = Habit(
      id: 'h_meditate',
      name: 'Meditate',
      emoji: '🧘',
      scheduledStartMinutes: 9 * 60,
      estimatedMinutes: 30,
      createdAt: DateTime(2026, 12, 1),
    );
    const taskUnscheduled = UpcomingTask(
      id: 't_write',
      title: 'Write spec',
      scheduledDateKey: '2026-12-23',
      estimatedMinutes: 30,
    );

    test('detects conflict with incomplete scheduled habit and ignores completed habit', () {
      final conflict = DaySchedulePlanner.findConflictTitle(
        dayTasks: const [],
        scheduledHabits: [habit],
        completedHabitIds: const {},
        startMinutes: 9 * 60 + 15,
        durationMinutes: 30,
        dayEndHour: 3,
      );
      expect(conflict, 'Meditate');

      final cleared = DaySchedulePlanner.findConflictTitle(
        dayTasks: const [],
        scheduledHabits: [habit],
        completedHabitIds: const {'h_meditate'},
        startMinutes: 9 * 60 + 15,
        durationMinutes: 30,
        dayEndHour: 3,
      );
      expect(cleared, isNull);
    });

    test('auto-fill routes unscheduled tasks around incomplete scheduled habits', () {
      final assignments = DaySchedulePlanner.computeAutoFill(
        dayTasks: const [taskUnscheduled],
        now: now,
        settings: settings,
        isPlanningTomorrow: false,
        scheduledHabits: [habit],
        completedHabitIds: const {},
      );
      expect(assignments, hasLength(1));
      expect(assignments.single.startMinutes, 9 * 60 + 30);

      // Once habit is completed, its slot is freed
      final assignmentsAfterDone = DaySchedulePlanner.computeAutoFill(
        dayTasks: const [taskUnscheduled],
        now: now,
        settings: settings,
        isPlanningTomorrow: false,
        scheduledHabits: [habit],
        completedHabitIds: const {'h_meditate'},
      );
      expect(assignmentsAfterDone.single.startMinutes, 9 * 60);
    });

    test('layoutHabitBlocks clips completed habit blocks before later incomplete task', () {
      final completedHabit = habit.copyWith(
        scheduledStartMinutes: 9 * 60,
        estimatedMinutes: 60,
      );
      const laterTask = UpcomingTask(
        id: 't_standup',
        title: 'Standup',
        scheduledDateKey: '2026-12-23',
        scheduledStartMinutes: 9 * 60 + 30,
        estimatedMinutes: 30,
      );

      final layouts = DaySchedulePlanner.layoutHabitBlocks(
        scheduledHabits: [completedHabit],
        completedHabitIds: const {'h_meditate'},
        dayTasks: const [laterTask],
        dayEndHour: 3,
      );
      expect(layouts, hasLength(1));
      expect(layouts.single.isCompleted, isTrue);
      expect(layouts.single.durationMinutes, 60);
      expect(layouts.single.displayDurationMinutes, 30);
    });

    test('resolveUpNext surfaces upcoming scheduled habit when no task is sooner', () {
      final upNext = DaySchedulePlanner.resolveUpNext(
        dayTasks: const [],
        dayKey: '2026-12-23',
        now: now,
        settings: settings,
        scheduledHabits: [habit],
        completedHabitIds: const {},
      );
      expect(upNext, isNotNull);
      expect(upNext!.isHabit, isTrue);
      expect(upNext.title, 'Meditate');
      expect(upNext.isCurrent, isFalse);

      final afterDone = DaySchedulePlanner.resolveUpNext(
        dayTasks: const [],
        dayKey: '2026-12-23',
        now: now,
        settings: settings,
        scheduledHabits: [habit],
        completedHabitIds: const {'h_meditate'},
      );
      expect(afterDone, isNull);
    });
  });

  group('HabitsCubit scheduleHabit & reminder sync', () {
    late _RecordingHabitsRepo repo;
    late _FakeHabitNotificationService notifications;
    late HabitsCubit cubit;

    setUp(() {
      repo = _RecordingHabitsRepo();
      notifications = _FakeHabitNotificationService();
      cubit = HabitsCubit(repo: repo, notifications: notifications);
      cubit.startObserving('u1');
    });

    tearDown(() async {
      await cubit.close();
      await repo.dispose();
    });

    test('scheduleHabit persists time & schedules reminder; clearHabitSchedule cancels it', () async {
      final habit = Habit(
        id: 'h_read',
        name: 'Read',
        emoji: '📚',
        createdAt: DateTime(2026, 12, 1),
      );

      await cubit.scheduleHabit(
        habit,
        startMinutes: 20 * 60 + 15,
        estimatedMinutes: 30,
        reminderEnabled: true,
      );

      expect(repo.upserts.last.data['scheduledStartMinutes'], 20 * 60 + 15);
      expect(repo.upserts.last.data['reminderEnabled'], isTrue);
      expect(notifications.scheduled, hasLength(1));
      expect(notifications.scheduled.last.habitId, 'h_read');
      expect(notifications.scheduled.last.startMinutes, 20 * 60 + 15);

      await cubit.clearHabitSchedule(
        habit.copyWith(
          scheduledStartMinutes: 20 * 60 + 15,
          reminderEnabled: true,
        ),
      );

      expect(repo.upserts.last.data['scheduledStartMinutes'], isNull);
      expect(repo.upserts.last.data['reminderEnabled'], isFalse);
      expect(notifications.cancelled, contains('h_read'));
    });

    test('syncNotificationPreferences cancels reminders when habitRemindersEnabled is false', () async {
      final scheduledHabit = Habit(
        id: 'h_walk',
        name: 'Walk',
        scheduledStartMinutes: 18 * 60,
        reminderEnabled: true,
        createdAt: DateTime(2026, 12, 1),
      );
      repo.habitsController.add([scheduledHabit.toJson()]);
      await pumpEventQueue();
      expect(notifications.scheduled, hasLength(1));

      await cubit.syncNotificationPreferences(
        const DaySettings(habitRemindersEnabled: false),
      );
      expect(notifications.cancelled, contains('h_walk'));

      await cubit.syncNotificationPreferences(
        const DaySettings(habitRemindersEnabled: true),
      );
      expect(notifications.scheduled, hasLength(2));
    });
  });

  group('Habit scheduling UI widgets', () {
    testWidgets('HabitRowCard shows time tag only when scheduled', (
      tester,
    ) async {
      final unscheduled = Habit(
        id: 'h1',
        name: 'Water',
        createdAt: DateTime(2026, 12, 1),
      );
      final scheduled = unscheduled.copyWith(
        id: 'h2',
        name: 'Journal',
        scheduledStartMinutes: 7 * 60 + 30,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                HabitRowCard(
                  habit: unscheduled,
                  isDone: false,
                  stats: const StreakStats(current: 3, best: 5),
                  recentDays: const [true, true, true, false, false, false, false],
                  onTap: () {},
                  onToggle: () {},
                ),
                HabitRowCard(
                  habit: scheduled,
                  isDone: false,
                  stats: const StreakStats(current: 4, best: 4),
                  recentDays: const [true, true, true, true, false, false, false],
                  onTap: () {},
                  onToggle: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7:30 AM'), findsOneWidget);
    });

    testWidgets('HabitRowCard shows inline Now / Up next indicator when active', (
      tester,
    ) async {
      final habit = Habit(
        id: 'h_yoga',
        name: 'Morning Yoga',
        emoji: '🧘',
        scheduledStartMinutes: 8 * 60,
        estimatedMinutes: 20,
        createdAt: DateTime(2026, 12, 1),
      );
      final now = DateTime(2026, 12, 23, 8, 5);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitRowCard(
              habit: habit,
              isDone: false,
              stats: const StreakStats(current: 4, best: 4),
              recentDays: const [true, true, true, true, false, false, false],
              upNext: UpNextBlock(
                habit: habit,
                startAt: DateTime(2026, 12, 23, 8, 0),
                endAt: DateTime(2026, 12, 23, 8, 20),
                isCurrent: true,
              ),
              now: now,
              onTap: () {},
              onToggle: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Morning Yoga'), findsOneWidget);
      expect(find.textContaining('Now · ends'), findsOneWidget);
    });
  });
}
