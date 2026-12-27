import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/features/core/focus/domain/focus_streak_calculator.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/focus_list_card.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _MockFocusRepo extends FocusRepo {
  _MockFocusRepo() : super.test();

  final Map<String, Map<String, dynamic>> savedData = {};
  final Set<String> deletedKeys = {};
  int upsertCalls = 0;

  @override
  Stream<List<Map<String, dynamic>>> observeFocus(
    String uid, {
    String? windowStartKey,
  }) {
    return Stream.value(savedData.values.toList());
  }

  @override
  Future<List<Map<String, dynamic>>> fetchFocusRange(
    String uid, {
    required String startKey,
    required String endKeyExclusive,
    bool preferCache = false,
  }) async {
    final result = <Map<String, dynamic>>[];
    for (final entry in savedData.entries) {
      if (entry.key.compareTo(startKey) >= 0 &&
          entry.key.compareTo(endKeyExclusive) < 0) {
        result.add(entry.value);
      }
    }
    return result;
  }

  @override
  Future<void> upsertFocus(
    String uid,
    String logicalDayKey,
    Map<String, dynamic> focusData,
  ) async {
    upsertCalls++;
    savedData[logicalDayKey] = Map<String, dynamic>.from(focusData);
    deletedKeys.remove(logicalDayKey);
  }

  @override
  Future<void> deleteFocus(String uid, String logicalDayKey) async {
    savedData.remove(logicalDayKey);
    deletedKeys.add(logicalDayKey);
  }
}

class _MockTasksRepo extends TasksRepo {
  _MockTasksRepo() : super.test();

  final List<Map<String, dynamic>> docs = [];
  final _ctrl = StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) {
    scheduleMicrotask(() => _ctrl.add(List<Map<String, dynamic>>.from(docs)));
    return _ctrl.stream;
  }

  @override
  Future<void> upsertTask(
    String uid,
    Map<String, dynamic> taskData, {
    bool isUpdate = false,
  }) async {
    final id = taskData['id'] as String;
    docs.removeWhere((d) => d['id'] == id);
    docs.add(Map<String, dynamic>.from(taskData));
    _ctrl.add(List<Map<String, dynamic>>.from(docs));
  }

  void dispose() => _ctrl.close();
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DailyFocus Model', () {
    test('itemsList returns empty list when slots are empty (no dummy items)', () {
      const focus = DailyFocus(logicalDayKey: '2026-11-17');
      expect(focus.itemsList, isEmpty);
      expect(focus.isCleared, isFalse);
    });

    test('itemsList returns only non-empty unique tasks sorted by numeric slot key', () {
      const focus = DailyFocus(
        logicalDayKey: '2026-11-17',
        slots: {
          '2': FocusItem(id: 's2', text: 'Task 3', done: true),
          '0': FocusItem(id: 's0', text: 'Task 1', done: false),
          '1': FocusItem(id: 's1', text: '   ', done: false), // blank, ignored
          '3': FocusItem(id: 's3', text: 'Task 4', done: true),
          '4': FocusItem(id: 's3', text: 'Duplicate ID ignored', done: false),
        },
      );

      final items = focus.itemsList;
      expect(items.length, 3);
      expect(items[0].text, 'Task 1');
      expect(items[1].text, 'Task 3');
      expect(items[2].text, 'Task 4');
    });

    test('isCleared is true only when all non-empty tasks are done', () {
      const incompleteFocus = DailyFocus(
        logicalDayKey: '2026-11-17',
        slots: {
          '0': FocusItem(id: 's0', text: 'Task 1', done: true),
          '1': FocusItem(id: 's1', text: 'Task 2', done: false),
        },
      );
      expect(incompleteFocus.isCleared, isFalse);

      const completedFocus = DailyFocus(
        logicalDayKey: '2026-11-17',
        slots: {
          '0': FocusItem(id: 's0', text: 'Task 1', done: true),
          '1': FocusItem(id: 's1', text: 'Task 2', done: true),
        },
      );
      expect(completedFocus.isCleared, isTrue);
    });
  });

  group('FocusStreakCalculator', () {
    const settings = DaySettings(dayEndHour: 3);
    final now = DateTime(2026, 11, 17, 12, 0);

    test('calculates streak over consecutive cleared days', () {
      final list = [
        const DailyFocus(
          logicalDayKey: '2026-11-15',
          slots: {'0': FocusItem(id: 's0', text: 'Task', done: true)},
        ),
        const DailyFocus(
          logicalDayKey: '2026-11-16',
          slots: {'0': FocusItem(id: 's0', text: 'Task', done: true)},
        ),
        const DailyFocus(
          logicalDayKey: '2026-11-17',
          slots: {'0': FocusItem(id: 's0', text: 'Task', done: true)},
        ),
      ];

      final stats = FocusStreakCalculator.stats(
        focusList: list,
        asOf: now,
        settings: settings,
      );

      expect(stats.current, 3);
      expect(stats.best, 3);
    });

    test('retains grace when today is in progress but yesterday was cleared', () {
      final list = [
        const DailyFocus(
          logicalDayKey: '2026-11-16',
          slots: {'0': FocusItem(id: 's0', text: 'Task', done: true)},
        ),
        const DailyFocus(
          logicalDayKey: '2026-11-17',
          slots: {'0': FocusItem(id: 's0', text: 'Task', done: false)},
        ),
      ];

      final stats = FocusStreakCalculator.stats(
        focusList: list,
        asOf: now,
        settings: settings,
      );

      expect(stats.current, 1);
    });
  });

  group('FocusCubit Derived Historical Ledger', () {
    const settings = DaySettings(dayEndHour: 3);
    final asOf = DateTime(2026, 11, 17, 12, 0);
    late _MockFocusRepo repo;
    late FocusCubit cubit;

    setUp(() async {
      repo = _MockFocusRepo();
      cubit = FocusCubit(repo: repo)..startObserving('test_uid');
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('syncDerivedDay writes deterministic slots, skips unchanged writes, and deletes when empty', () async {
      final tasks = [
        const UpcomingTask(
          id: 't_1',
          title: 'Task 1',
          isCompleted: false,
          estimatedMinutes: 30,
        ),
        const UpcomingTask(
          id: 't_2',
          title: 'Task 2',
          isCompleted: true,
        ),
      ];

      await cubit.syncDerivedDay(dayKey: '2026-11-17', tasks: tasks);
      expect(repo.upsertCalls, 1);
      final items = cubit.state.focusForDay('2026-11-17').itemsList;
      expect(items.length, 2);
      expect(items[0].id, 't_1');
      expect(items[0].sourceTaskId, 't_1');
      expect(items[0].estimatedMinutes, 30);
      expect(items[1].done, isTrue);

      // Re-syncing identical tasks is a no-op
      await cubit.syncDerivedDay(dayKey: '2026-11-17', tasks: tasks);
      expect(repo.upsertCalls, 1);

      // Syncing empty deletes the document cleanly
      await cubit.syncDerivedDay(dayKey: '2026-11-17', tasks: const []);
      expect(cubit.state.focusForDay('2026-11-17').itemsList, isEmpty);
      expect(repo.deletedKeys, contains('2026-11-17'));
    });

    test('onlyIfMissing preserves existing snapshot and streakStats overlays live tasks', () async {
      await cubit.syncDerivedDay(
        dayKey: '2026-11-16',
        tasks: const [UpcomingTask(id: 't_y', title: 'Yesterday done', isCompleted: true)],
      );

      // Should NOT overwrite existing snapshot when onlyIfMissing is true
      await cubit.syncDerivedDay(
        dayKey: '2026-11-16',
        tasks: const [UpcomingTask(id: 't_y2', title: 'Other', isCompleted: false)],
        onlyIfMissing: true,
      );
      expect(
        cubit.state.focusForDay('2026-11-16').itemsList.single.id,
        't_y',
      );

      // Live day tasks complete -> streak becomes 2 without needing focus write
      final stats = cubit.state.streakStats(
        asOf: asOf,
        settings: settings,
        liveDayKey: '2026-11-17',
        liveDayTasks: const [
          UpcomingTask(id: 't_today', title: 'Today done', isCompleted: true),
        ],
      );
      expect(stats.current, 2);
    });

    test('finalizeDay persists isFinalized even when slots match and blocks later overwrites or deletes', () async {
      final tasks = [
        const UpcomingTask(id: 't_1', title: 'Done task', isCompleted: true),
        const UpcomingTask(id: 't_2', title: 'Moved task', isCompleted: false),
      ];

      // First live sync writes slots without isFinalized
      await cubit.syncDerivedDay(dayKey: '2026-11-17', tasks: tasks);
      expect(repo.upsertCalls, 1);
      expect(repo.savedData['2026-11-17']!['isFinalized'], isNull);

      // Finalizing with identical slots MUST still persist isFinalized: true
      await cubit.finalizeDay(dayKey: '2026-11-17', tasks: tasks);
      expect(repo.upsertCalls, 2);
      expect(repo.savedData['2026-11-17']!['isFinalized'], isTrue);
      expect(cubit.state.focusForDay('2026-11-17').isFinalized, isTrue);

      // Subsequent syncDerivedDay with only the done task (100%) is ignored
      await cubit.syncDerivedDay(
        dayKey: '2026-11-17',
        tasks: [tasks.first],
      );
      expect(repo.upsertCalls, 2);
      expect(cubit.state.focusForDay('2026-11-17').itemsList.length, 2);

      // Subsequent syncDerivedDay with empty list must NOT delete finalized doc
      await cubit.syncDerivedDay(dayKey: '2026-11-17', tasks: const []);
      expect(repo.deletedKeys, isEmpty);
      expect(cubit.state.focusForDay('2026-11-17').itemsList.length, 2);
    });
  });

  group('TaskEstimate', () {
    test('formats minutes into compact duration strings', () {
      expect(TaskEstimate.format(5), '5m');
      expect(TaskEstimate.format(45), '45m');
      expect(TaskEstimate.format(60), '1h');
      expect(TaskEstimate.format(90), '1h 30m');
      expect(TaskEstimate.format(120), '2h');
      expect(TaskEstimate.format(135), '2h 15m');
    });

    test('sanitizes out-of-range values cleanly', () {
      expect(TaskEstimate.sanitize(null), isNull);
      expect(TaskEstimate.sanitize(0), isNull);
      expect(TaskEstimate.sanitize(-10), isNull);
      expect(TaskEstimate.sanitize(30), 30);
      expect(TaskEstimate.sanitize(2000), 1440);
    });
  });

  group('FocusListCard streak fire icon visibility', () {
    const settings = DaySettings(dayEndHour: 3, streakSounds: false);
    final now = DateTime(2026, 11, 17, 12, 0);
    final today = settings.logicalDay(now);

    Future<({FocusCubit focus, TasksCubit tasks, _MockTasksRepo tasksRepo})>
        pumpFocusCard(
      WidgetTester tester, {
      required Map<String, Map<String, dynamic>> historyDocs,
      required List<UpcomingTask> todayTasks,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final focusRepo = _MockFocusRepo()..savedData.addAll(historyDocs);
      final tasksRepo = _MockTasksRepo();
      final focusCubit = FocusCubit(repo: focusRepo)..startObserving('test_uid');
      final tasksCubit = TasksCubit(
        repo: tasksRepo,
        notifications: _FakeNotifications(),
      )..startObserving('test_uid');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));

      for (final task in todayTasks) {
        await tasksCubit.addTask(
          id: task.id,
          title: task.title,
          scheduledDateKey: '2026-11-17',
          isCompleted: task.isCompleted,
        );
      }

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<FocusCubit>.value(value: focusCubit),
            BlocProvider<TasksCubit>.value(value: tasksCubit),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FocusListCard(
                  today: today,
                  now: now,
                  settings: settings,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (focus: focusCubit, tasks: tasksCubit, tasksRepo: tasksRepo);
    }

    Map<String, dynamic> focusDoc(String dayKey, {required bool done}) => {
          'logicalDayKey': dayKey,
          'slots': {
            '0': {'id': 's0', 'text': 'Ship feature', 'done': done},
          },
        };

    testWidgets('hides fire icon when cleared today only (1-day streak)',
        (tester) async {
      final ctx = await pumpFocusCard(
        tester,
        historyDocs: const {},
        todayTasks: const [
          UpcomingTask(id: 't_0', title: 'Ship feature', isCompleted: true),
        ],
      );

      expect(find.text('all done for today'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);

      await ctx.tasks.close();
      await ctx.focus.close();
      ctx.tasksRepo.dispose();
    });

    testWidgets('shows fire icon when cleared yesterday and today (2-day streak)',
        (tester) async {
      final ctx = await pumpFocusCard(
        tester,
        historyDocs: {'2026-11-16': focusDoc('2026-11-16', done: true)},
        todayTasks: const [
          UpcomingTask(id: 't_0', title: 'Ship feature', isCompleted: true),
        ],
      );

      expect(find.text('all done — 2 days in a row 🔥'), findsOneWidget);
      expect(find.text('🔥'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await ctx.tasks.close();
      await ctx.focus.close();
      ctx.tasksRepo.dispose();
    });

    testWidgets(
        'shows header fire icon during grace window for active 2-day streak',
        (tester) async {
      final ctx = await pumpFocusCard(
        tester,
        historyDocs: {
          '2026-11-15': focusDoc('2026-11-15', done: true),
          '2026-11-16': focusDoc('2026-11-16', done: true),
        },
        todayTasks: const [
          UpcomingTask(id: 't_0', title: 'Ship feature', isCompleted: false),
        ],
      );

      expect(find.text('0/1'), findsOneWidget);
      expect(find.text('🔥'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await ctx.tasks.close();
      await ctx.focus.close();
      ctx.tasksRepo.dispose();
    });

    testWidgets('hides fire icon when streak is broken', (tester) async {
      final ctx = await pumpFocusCard(
        tester,
        historyDocs: {
          '2026-11-14': focusDoc('2026-11-14', done: true),
          '2026-11-15': focusDoc('2026-11-15', done: true),
        },
        todayTasks: const [
          UpcomingTask(id: 't_0', title: 'Ship feature', isCompleted: false),
        ],
      );

      expect(find.text('0/1'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);

      await ctx.tasks.close();
      await ctx.focus.close();
      ctx.tasksRepo.dispose();
    });
  });
}
