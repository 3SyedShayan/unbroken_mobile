import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/focus/domain/focus_streak_calculator.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/focus_list_card.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

class _MockFocusRepo extends FocusRepo {
  _MockFocusRepo() : super.test();

  final Map<String, Map<String, dynamic>> savedData = {};
  final Set<String> deletedKeys = {};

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
    savedData[logicalDayKey] = Map<String, dynamic>.from(focusData);
    deletedKeys.remove(logicalDayKey);
  }

  @override
  Future<void> deleteFocus(String uid, String logicalDayKey) async {
    savedData.remove(logicalDayKey);
    deletedKeys.add(logicalDayKey);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DailyFocus Model', () {
    test('itemsList returns empty list when slots are empty (no dummy items)', () {
      const focus = DailyFocus(logicalDayKey: '2026-11-17');
      expect(focus.itemsList, isEmpty);
      expect(focus.isCleared, isFalse);
    });

    test('itemsList returns only non-empty tasks sorted by numeric slot key', () {
      const focus = DailyFocus(
        logicalDayKey: '2026-11-17',
        slots: {
          '2': FocusItem(id: 's2', text: 'Task 3', done: true),
          '0': FocusItem(id: 's0', text: 'Task 1', done: false),
          '1': FocusItem(id: 's1', text: '   ', done: false), // blank, ignored
          '3': FocusItem(id: 's3', text: 'Task 4', done: true),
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
          slots: {'0': FocusItem(id: 's0', text: 'Task', done: false)}, // in progress
        ),
      ];

      final stats = FocusStreakCalculator.stats(
        focusList: list,
        asOf: now,
        settings: settings,
      );

      expect(stats.current, 1); // Anchored on yesterday
    });
  });

  group('FocusCubit Operations', () {
    const settings = DaySettings(dayEndHour: 3);
    final asOf = DateTime(2026, 11, 17, 12, 0);
    late _MockFocusRepo repo;
    late FocusCubit cubit;

    setUp(() {
      repo = _MockFocusRepo();
      cubit = FocusCubit(repo: repo);
      cubit.startObserving('test_uid');
    });

    tearDown(() {
      cubit.close();
    });

    test('addTask adds tasks dynamically without overwriting slot 2', () async {
      await cubit.addTask(text: 'Task 1', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task 2', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task 3', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task 4', asOf: asOf, settings: settings);

      final focus = cubit.state.focusForDay('2026-11-17');
      final items = focus.itemsList;

      expect(items.length, 4);
      expect(items[0].text, 'Task 1');
      expect(items[1].text, 'Task 2');
      expect(items[2].text, 'Task 3');
      expect(items[3].text, 'Task 4');
      expect(repo.savedData['2026-11-17'], isNotNull);
    });

    test('deleteTask removes task and shifts remaining items', () async {
      await cubit.addTask(text: 'Task A', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task B', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task C', asOf: asOf, settings: settings);

      // Delete Task B (index 1)
      await cubit.deleteTask(index: 1, asOf: asOf, settings: settings);

      final focus = cubit.state.focusForDay('2026-11-17');
      final items = focus.itemsList;

      expect(items.length, 2);
      expect(items[0].text, 'Task A');
      expect(items[1].text, 'Task C');
    });

    test('deleting all tasks deletes the Firestore document to avoid dummy empty history', () async {
      await cubit.addTask(text: 'Task A', asOf: asOf, settings: settings);
      expect(repo.savedData['2026-11-17'], isNotNull);

      await cubit.deleteTask(index: 0, asOf: asOf, settings: settings);

      final focus = cubit.state.focusForDay('2026-11-17');
      expect(focus.itemsList, isEmpty);
      expect(repo.savedData['2026-11-17'], isNull);
      expect(repo.deletedKeys.contains('2026-11-17'), isTrue);
    });

    test('toggleSlot updates task done status', () async {
      await cubit.addTask(text: 'Task 1', asOf: asOf, settings: settings);
      expect(cubit.state.focusForDay('2026-11-17').itemsList[0].done, isFalse);

      await cubit.toggleSlot(index: 0, asOf: asOf, settings: settings);
      expect(cubit.state.focusForDay('2026-11-17').itemsList[0].done, isTrue);

      await cubit.toggleSlot(index: 0, asOf: asOf, settings: settings);
      expect(cubit.state.focusForDay('2026-11-17').itemsList[0].done, isFalse);
    });

    test('dailyTaskResults excludes days with 0 tasks', () async {
      // Add a task for today
      await cubit.addTask(text: 'Task Today', asOf: asOf, settings: settings);

      // Daily task results should only include today
      final results = cubit.state.dailyTaskResults;
      expect(results.length, 1);
      expect(results.first.totalCount, 1);
      expect(results.first.dayKey, '2026-11-17');
    });

    test('writes tasks to tomorrow when earlyEndedDayKey matches today', () async {
      final earlySettings = settings.copyWith(earlyEndedDayKey: '2026-11-17');
      await cubit.addTask(
        text: 'Tomorrow task',
        asOf: asOf,
        settings: earlySettings,
      );

      expect(cubit.state.focusForDay('2026-11-17').itemsList, isEmpty);
      final tomorrowItems = cubit.state.focusForDay('2026-11-18').itemsList;
      expect(tomorrowItems.length, 1);
      expect(tomorrowItems.first.text, 'Tomorrow task');
      expect(repo.savedData['2026-11-18'], isNotNull);
    });

    test('applyRolloverIfEnabled skips while day is ended early', () async {
      await cubit.addTask(
        text: 'Yesterday unfinished',
        asOf: DateTime(2026, 11, 16, 12, 0),
        settings: settings,
      );
      final earlySettings = settings.copyWith(
        rolloverTasks: true,
        earlyEndedDayKey: '2026-11-17',
      );
      await cubit.applyRolloverIfEnabled(
        asOf: asOf,
        settings: earlySettings,
      );

      expect(cubit.state.focusForDay('2026-11-17').itemsList, isEmpty);
      expect(cubit.state.focusForDay('2026-11-18').itemsList, isEmpty);
    });

    test('carryOverUnfinishedTasks copies only unfinished unique tasks up to maxTasks', () async {
      await cubit.addTask(text: 'Done Task', asOf: asOf, settings: settings);
      await cubit.toggleSlot(index: 0, asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Unfinished A', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Unfinished B', asOf: asOf, settings: settings);

      final earlySettings = settings.copyWith(earlyEndedDayKey: '2026-11-17');
      await cubit.addTask(
        text: 'unfinished a',
        asOf: asOf,
        settings: earlySettings,
      );

      await cubit.carryOverUnfinishedTasks(
        fromDayKey: '2026-11-17',
        toDayKey: '2026-11-18',
      );

      final tomorrowTexts = cubit.state
          .focusForDay('2026-11-18')
          .itemsList
          .map((e) => e.text)
          .toList();
      expect(tomorrowTexts, ['unfinished a', 'Unfinished B']);
    });

    test('preparePendingForDay flushes pending text edits before deleting another task so edits are not lost', () async {
      await cubit.addTask(text: 'Task 1', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task 2', asOf: asOf, settings: settings);
      await cubit.addTask(text: 'Task 3', asOf: asOf, settings: settings);

      // Edit Task 1 (debounce pending)
      await cubit.updateSlotText(
        index: 0,
        text: 'Task 1 Edited',
        asOf: asOf,
        settings: settings,
      );

      // Delete Task 3 (index 2) - should prepare and flush pending edit for Task 1
      await cubit.deleteTask(index: 2, asOf: asOf, settings: settings);

      final focus = cubit.state.focusForDay('2026-11-17');
      final items = focus.itemsList;
      expect(items.length, 2);
      expect(items[0].text, 'Task 1 Edited');
      expect(items[1].text, 'Task 2');

      // Verify remote saved data preserved the edited text and removed deleted task
      final savedSlots = repo.savedData['2026-11-17']?['slots'] as Map<String, dynamic>?;
      expect(savedSlots?['0']?['text'], 'Task 1 Edited');
      expect(savedSlots?['1']?['text'], 'Task 2');
      expect(savedSlots?['2'], isNull);
    });

    test('applyRolloverIfEnabled carries over yesterday\'s edited and remaining tasks without deleted tasks', () async {
      final yesterday = DateTime(2026, 11, 16, 12, 0);
      final today = DateTime(2026, 11, 17, 12, 0);

      // Set up yesterday with 3 tasks
      await cubit.addTask(text: 'Task A', asOf: yesterday, settings: settings);
      await cubit.addTask(text: 'Task B', asOf: yesterday, settings: settings);
      await cubit.addTask(text: 'Task C', asOf: yesterday, settings: settings);

      // Edit Task A, complete Task B, delete Task C yesterday
      await cubit.updateSlotText(
        index: 0,
        text: 'Task A (refined)',
        asOf: yesterday,
        settings: settings,
      );
      await cubit.flushPendingCommits();
      await cubit.toggleSlot(index: 1, asOf: yesterday, settings: settings);
      await cubit.deleteTask(index: 2, asOf: yesterday, settings: settings);

      // Run rollover on today
      final rolloverSettings = settings.copyWith(rolloverTasks: true);
      await cubit.applyRolloverIfEnabled(asOf: today, settings: rolloverSettings);

      // Today should ONLY have 'Task A (refined)'
      final todayFocus = cubit.state.focusForDay('2026-11-17');
      final todayItems = todayFocus.itemsList;
      expect(todayItems.length, 1);
      expect(todayItems.first.text, 'Task A (refined)');
      expect(todayItems.first.done, isFalse);

      // Remote today should match
      final todaySavedSlots = repo.savedData['2026-11-17']?['slots'] as Map<String, dynamic>?;
      expect(todaySavedSlots?['0']?['text'], 'Task A (refined)');
      expect(todaySavedSlots?['1'], isNull);
    });

    test('applyRolloverIfEnabled does not overwrite existing tasks for today', () async {
      final yesterday = DateTime(2026, 11, 16, 12, 0);
      final today = DateTime(2026, 11, 17, 12, 0);

      await cubit.addTask(text: 'Yesterday Task', asOf: yesterday, settings: settings);
      await cubit.addTask(text: 'Today Existing Task', asOf: today, settings: settings);

      final rolloverSettings = settings.copyWith(rolloverTasks: true);
      await cubit.applyRolloverIfEnabled(asOf: today, settings: rolloverSettings);

      final todayItems = cubit.state.focusForDay('2026-11-17').itemsList;
      expect(todayItems.length, 1);
      expect(todayItems.first.text, 'Today Existing Task');
    });
  });

  group('FocusListCard streak fire icon visibility', () {
    const settings = DaySettings(dayEndHour: 3, streakSounds: false);
    final now = DateTime(2026, 11, 17, 12, 0);
    final today = settings.logicalDay(now);

    Future<FocusCubit> pumpFocusCard(
      WidgetTester tester,
      Map<String, Map<String, dynamic>> docsByDay,
    ) async {
      final repo = _MockFocusRepo();
      repo.savedData.addAll(docsByDay);
      final cubit = FocusCubit(repo: repo);
      cubit.startObserving('test_uid');

      await tester.pumpWidget(
        BlocProvider<FocusCubit>.value(
          value: cubit,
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
      return cubit;
    }

    Map<String, dynamic> focusDoc(String dayKey, {required bool done}) => {
          'logicalDayKey': dayKey,
          'slots': {
            '0': {'id': 's0', 'text': 'Ship feature', 'done': done},
          },
        };

    testWidgets('hides fire icon when cleared today only (1-day streak)',
        (tester) async {
      final cubit = await pumpFocusCard(tester, {
        '2026-11-17': focusDoc('2026-11-17', done: true),
      });

      expect(find.text('all done for today'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);

      await cubit.close();
    });

    testWidgets('shows fire icon when cleared yesterday and today (2-day streak)',
        (tester) async {
      final cubit = await pumpFocusCard(tester, {
        '2026-11-16': focusDoc('2026-11-16', done: true),
        '2026-11-17': focusDoc('2026-11-17', done: true),
      });

      expect(find.text('all done — 2 days in a row 🔥'), findsOneWidget);
      expect(find.text('🔥'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await cubit.close();
    });

    testWidgets(
        'shows header fire icon during grace window for active 2-day streak',
        (tester) async {
      final cubit = await pumpFocusCard(tester, {
        '2026-11-15': focusDoc('2026-11-15', done: true),
        '2026-11-16': focusDoc('2026-11-16', done: true),
        '2026-11-17': focusDoc('2026-11-17', done: false),
      });

      expect(find.text('0 of 1 done today'), findsOneWidget);
      expect(find.text('🔥'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await cubit.close();
    });

    testWidgets('hides fire icon when streak is broken', (tester) async {
      final cubit = await pumpFocusCard(tester, {
        '2026-11-14': focusDoc('2026-11-14', done: true),
        '2026-11-15': focusDoc('2026-11-15', done: true),
        '2026-11-17': focusDoc('2026-11-17', done: false),
      });

      expect(find.text('0 of 1 done today'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);

      await cubit.close();
    });
  });
}
