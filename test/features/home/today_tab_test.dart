import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/repositories/active_task_repo.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/flame_check_button.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_reorder_sheet.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_row_card.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/today_hero_card.dart';
import 'package:unbroken_mobile/features/core/home/views/home/home.dart';
import 'package:unbroken_mobile/features/core/home/widgets/end_day_sheet.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_aggregator.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/views/day_plan/day_plan.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_checkmark.dart';

class _FakeAuthRepo extends AuthRepo {
  _FakeAuthRepo() : super.test();

  @override
  Map<String, dynamic>? get currentUser => {
        'uid': 'u1',
        'email': 'u1@example.com',
      };

  @override
  Stream<Map<String, dynamic>?> authStateChanges() =>
      Stream.value({'uid': 'u1', 'email': 'u1@example.com'});
}

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo() : super.test();

  final Map<String, dynamic> settingsData = {
    'dayEndHour': 3,
    'atRiskWindowHours': 4,
    'habitOrder': ['h_1', 'h_2'],
    'weekStartMonday': false,
    'hasOnboarded': true,
    'didCheckInOnce': true,
  };
  final _ctrl = StreamController<Map<String, dynamic>?>.broadcast();

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) {
    scheduleMicrotask(() => _ctrl.add(Map<String, dynamic>.from(settingsData)));
    return _ctrl.stream;
  }

  @override
  Future<void> updateSettings(
    String uid,
    Map<String, dynamic> nextData,
  ) async {
    settingsData.addAll(nextData);
    _ctrl.add(Map<String, dynamic>.from(settingsData));
  }

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async => {
        'hasOnboarded': true,
        'didCheckInOnce': true,
      };

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {}

  void dispose() => _ctrl.close();
}

class _FakeHabitsRepo extends HabitsRepo {
  _FakeHabitsRepo() : super.test();

  final List<Map<String, dynamic>> habits = [
    {
      'id': 'h_1',
      'name': 'Meditate',
      'emoji': '🧘',
      'colorHex': '#E2603A',
      'sortOrder': 0,
      'isArchived': false,
      'createdAt': DateTime(2026, 1, 1).toIso8601String(),
    },
    {
      'id': 'h_2',
      'name': 'Workout',
      'emoji': '🏋️',
      'colorHex': '#4FA96A',
      'sortOrder': 1,
      'isArchived': false,
      'createdAt': DateTime(2026, 1, 1).toIso8601String(),
    },
  ];
  final List<Map<String, dynamic>> entries = [];
  List<String>? lastReorderedIds;
  final _habitsCtrl = StreamController<List<Map<String, dynamic>>>.broadcast();
  final _entriesCtrl = StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) {
    scheduleMicrotask(() => _habitsCtrl.add(List.from(habits)));
    return _habitsCtrl.stream;
  }

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) {
    scheduleMicrotask(() => _entriesCtrl.add(List.from(entries)));
    return _entriesCtrl.stream;
  }

  @override
  Future<void> recordCheckIn(
    String uid, {
    required String habitId,
    required String logicalDayKey,
    Map<String, dynamic>? habitStatsUpdate,
  }) async {
    entries.add({
      'id': '${habitId}_$logicalDayKey',
      'habitId': habitId,
      'logicalDayKey': logicalDayKey,
      'source': 'mobile',
      'platform': 'ios',
      'timestamp': DateTime.now().toIso8601String(),
    });
    _entriesCtrl.add(List.from(entries));
  }

  @override
  Future<void> removeCheckIn(
    String uid, {
    required String habitId,
    required String logicalDayKey,
    Map<String, dynamic>? habitStatsUpdate,
  }) async {
    entries.removeWhere(
      (e) => e['habitId'] == habitId && e['logicalDayKey'] == logicalDayKey,
    );
    _entriesCtrl.add(List.from(entries));
  }

  @override
  Future<void> reorderHabits(String uid, List<String> habitOrder) async {
    lastReorderedIds = List.from(habitOrder);
  }

  void dispose() {
    _habitsCtrl.close();
    _entriesCtrl.close();
  }
}

class _FakeFocusRepo extends FocusRepo {
  _FakeFocusRepo() : super.test();

  final List<Map<String, dynamic>> docs = [];
  final _ctrl = StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  Stream<List<Map<String, dynamic>>> observeFocus(
    String uid, {
    String? windowStartKey,
  }) {
    scheduleMicrotask(() => _ctrl.add(List.from(docs)));
    return _ctrl.stream;
  }

  @override
  Future<void> upsertFocus(
    String uid,
    String logicalDayKey,
    Map<String, dynamic> focusData,
  ) async {
    docs.removeWhere((d) => d['logicalDayKey'] == logicalDayKey);
    docs.add(Map.from(focusData));
    _ctrl.add(List.from(docs));
  }

  @override
  Future<void> deleteFocus(String uid, String logicalDayKey) async {
    docs.removeWhere((d) => d['logicalDayKey'] == logicalDayKey);
    _ctrl.add(List.from(docs));
  }

  void dispose() => _ctrl.close();
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();

  final List<Map<String, dynamic>> docs = [
    {
      'id': 't_1',
      'title': 'Pay electricity bill',
      'scheduledDateKey': '2026-12-05',
      'isCompleted': false,
      'sortOrder': 0,
      'createdAt': DateTime(2026, 11, 20).toIso8601String(),
    },
  ];
  final _ctrl = StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) {
    scheduleMicrotask(() => _ctrl.add(List.from(docs)));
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
    docs.add(Map.from(taskData));
    _ctrl.add(List.from(docs));
  }

  @override
  Future<void> deleteTask(String uid, String taskId) async {
    docs.removeWhere((d) => d['id'] == taskId);
    _ctrl.add(List.from(docs));
  }

  @override
  Future<void> deleteTasks(String uid, List<String> taskIds) async {
    final set = taskIds.toSet();
    docs.removeWhere((d) => set.contains(d['id']));
    _ctrl.add(List.from(docs));
  }

  void dispose() => _ctrl.close();
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

class _FakeGoalsRepo extends GoalsRepo {
  _FakeGoalsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) =>
      Stream.value(const []);

  @override
  Stream<List<Map<String, dynamic>>> observeGoals(String uid) =>
      Stream.value([
        {
          'id': 'g_1',
          'horizon': 'weekly',
          'title': 'Ship Today Screen',
          'isCompleted': false,
          'sortOrder': 0,
          'createdAt': DateTime(2026, 11, 20).toIso8601String(),
        },
      ]);
}

void main() {
  testWidgets(
      'Today tab displays unified momentum hero, Focus submit & undo, From Tasks/Goals pull, and habit reorder',
      (tester) async {
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Clean Today header with short date eyebrow + slim TodayHeroCard 0%
    final logicalToday = settingsCubit.state.settings.logicalDay(DateTime.now());
    final expectedDate = DateFormat('EEE, MMM d').format(logicalToday);
    expect(find.text(expectedDate), findsOneWidget);
    expect(find.byType(TodayHeroCard), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('0 of 2 done'), findsOneWidget);
    expect(find.text('+ Habit'), findsNothing);
    expect(find.text('Add a habit'), findsNothing);

    // 2. Add task via visible submit arrow, delete, and Undo restore
    final addField = find.widgetWithText(TextField, 'Add a task…');
    await tester.enterText(addField, 'Temporary Task');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Temporary Task'), findsOneWidget);

    await tester.drag(find.text('Temporary Task'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Temporary Task'), findsNothing);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Temporary Task'), findsOneWidget);
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Delete Temporary Task cleanly before From Goals test
    await tester.drag(find.text('Temporary Task'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // 3. Pick upcoming task AND pull goal into Today's Tasks via unified Pull sheet
    await tester.tap(find.textContaining('Pull'));
    await tester.pumpAndSettle();
    expect(find.text('Pick from Tasks'), findsOneWidget);
    expect(find.text('Pay electricity bill'), findsOneWidget);

    await tester.tap(find.text('+ Add'));
    await tester.pumpAndSettle();
    expect(find.text('In Today ✓'), findsOneWidget);

    // Switch to Goals tab inside the same picker sheet
    await tester.tap(find.text('Goals').last);
    await tester.pumpAndSettle();
    expect(find.text('Pick from Goals'), findsOneWidget);

    await tester.tap(find.text('+ Add'));
    await tester.pumpAndSettle();
    expect(find.text('In Today ✓'), findsOneWidget);

    Navigator.of(tester.element(find.text('Pick from Goals'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Pay electricity bill'), findsOneWidget);
    expect(find.text('Ship Today Screen'), findsOneWidget);
    expect(find.text('0 of 4 done'), findsOneWidget);

    // 4. Complete both tasks (collapses under Completed) + both habits => 100% Unbroken day
    for (final taskTitle in ['Pay electricity bill', 'Ship Today Screen']) {
      final taskCheckbox = find.descendant(
        of: find.ancestor(
          of: find.text(taskTitle),
          matching: find.byType(Dismissible),
        ),
        matching: find.byType(AnimatedContainer),
      );
      await tester.tap(taskCheckbox);
      await tester.pumpAndSettle();
    }
    expect(find.text('✨ Unbroken day locked in!'), findsNothing);

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    for (final name in ['Meditate', 'Workout']) {
      await tester.scrollUntilVisible(
        find.text(name),
        150,
        scrollable: verticalScrollable,
      );
      await tester.pumpAndSettle();
      final checkBtn = find.descendant(
        of: find.ancestor(
          of: find.text(name),
          matching: find.byType(HabitRowCard),
        ),
        matching: find.byType(FlameCheckButton),
      );
      await tester.ensureVisible(checkBtn);
      await tester.tap(checkBtn);
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.text("You're unbroken today"),
      -150,
      scrollable: verticalScrollable,
    );
    await tester.ensureVisible(find.text("You're unbroken today"));
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('✨ Unbroken day locked in!'), findsOneWidget);
    expect(find.text("You're unbroken today"), findsOneWidget);

    // 5. Open HabitReorderSheet & save order via compact icon button
    await tester.drag(verticalScrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Reorder habits'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reorder habits'));
    await tester.pumpAndSettle();
    expect(find.byType(HabitReorderSheet), findsOneWidget);

    await tester.tap(find.text('Save Order'));
    await tester.pumpAndSettle();
    expect(habitsRepo.lastReorderedIds, ['h_1', 'h_2']);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'End Day Early opens confirmation sheet after 11 PM, switches to tomorrow with read-only habits, and reopens today',
      (tester) async {
    final fixedNow = DateTime(2026, 11, 14, 23, 15);
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(nowBuilder: () => fixedNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Add a completed task AND an unfinished task for today (1/2)
    final addField = find.widgetWithText(TextField, 'Add a task…');
    await tester.enterText(addField, 'Done task');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    final doneTask = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Done task',
    );
    await tasksCubit.toggleTask(doneTask);
    await tester.pumpAndSettle();

    await tester.enterText(addField, 'Finish report');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    // Scroll down to contextual End Day footer card and tap it
    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('End Day'),
      150,
      scrollable: verticalScrollable,
    );
    await tester.ensureVisible(find.text('End Day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End Day'));
    await tester.pumpAndSettle();
    expect(find.byType(EndDaySheet), findsOneWidget);
    expect(find.textContaining('permanent'), findsWidgets);

    // Select To Tomorrow option and confirm
    await tester.tap(find.text('To Tomorrow'));
    await tester.pumpAndSettle();
    final naturalToday = settingsCubit.state.settings.logicalDay(fixedNow);
    final tomorrow = DateTime(
      naturalToday.year,
      naturalToday.month,
      naturalToday.day + 1,
    );
    final tomorrowName = DateFormat('EEEE').format(tomorrow);
    await tester.tap(find.text('Start Planning $tomorrowName'));
    await tester.pumpAndSettle();

    expect(find.text("TOMORROW'S PLAN"), findsOneWidget);
    expect(find.text('Finish report'), findsOneWidget);
    expect(find.textContaining('Back to'), findsNothing);
    expect(find.text('Reopen'), findsNothing);
    final todayKey = settingsCubit.state.settings.logicalDayKey(fixedNow);
    expect(settingsRepo.settingsData['earlyEndedDayKey'], todayKey);

    // Today's historical focus snapshot must preserve BOTH tasks (1/2, not 1/1)
    // and be durably locked with isFinalized: true.
    final savedTodayFocus = focusRepo.docs.firstWhere(
      (d) => d['logicalDayKey'] == todayKey,
    );
    expect(savedTodayFocus['isFinalized'], isTrue);
    final savedSlots = (savedTodayFocus['slots'] as Map).values.toList();
    expect(savedSlots.length, 2);
    expect(savedSlots.where((s) => (s as Map)['done'] == true).length, 1);

    // Simulate reconcile loop attempting to overwrite today with only remaining done task
    await focusCubit.syncDerivedDay(
      dayKey: todayKey,
      tasks: tasksCubit.state.tasksForDay(todayKey),
    );
    final afterSyncFocus = focusCubit.state.focusForDay(todayKey);
    expect(afterSyncFocus.isFinalized, isTrue);
    expect(afterSyncFocus.itemsList.length, 2);

    // Add a new task specifically for tomorrow
    final tomorrowAddField = find.widgetWithText(TextField, 'Add a task…');
    await tester.enterText(tomorrowAddField, 'Morning workout prep');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Morning workout prep'), findsOneWidget);

    // Tapping a habit check button in tomorrow planning mode stays read-only
    await tester.scrollUntilVisible(
      find.text('Meditate'),
      150,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    final checkBtn = find.descendant(
      of: find.ancestor(
        of: find.text('Meditate'),
        matching: find.byType(HabitRowCard),
      ),
      matching: find.byType(FlameCheckButton),
    );
    await tester.ensureVisible(checkBtn);
    await tester.tap(checkBtn);
    await tester.pumpAndSettle();
    expect(habitsRepo.entries, isEmpty);
    expect(find.text('Habits for Sunday unlock at 3:00 AM.'), findsOneWidget);
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // End Day footer is hidden once in tomorrow planning mode
    expect(find.text('Ready to wrap up?'), findsNothing);
    expect(find.text('End Day'), findsNothing);

    // Tomorrow's planned tasks remain persisted in TasksCubit
    final tomorrowKey = DaySettings.dayKey(tomorrow);
    expect(
      tasksCubit.state
          .tasksForDay(tomorrowKey)
          .map((e) => e.title)
          .toList(),
      containsAll(['Finish report', 'Morning workout prep']),
    );

    // Simulate 3:00 AM rollover & pruning earlyEndedDayKey — locked progress stays 1/2 (50%), never 100%
    final nextDay3Am = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      3,
      0,
    );
    await settingsCubit.pruneExpiredEarlyEnd(now: nextDay3Am, uid: 'u1');
    await tasksCubit.applyDailyRollover(
      asOf: nextDay3Am,
      settings: settingsCubit.state.settings,
      onSnapshotDayBeforeRollover: (fromDayKey, dayTasks) =>
          focusCubit.finalizeDay(dayKey: fromDayKey, tasks: dayTasks),
    );
    final progressSnapshot = ProgressAggregator.compute(
      activeHabits: const [],
      entries: const [],
      focusList: focusCubit.state.focusList,
      goals: const [],
      settings: settingsCubit.state.settings,
      range: ProgressRange.oneWeek,
      now: nextDay3Am,
    );
    final lockedDaySummary = progressSnapshot.daysByKey[todayKey]!;
    expect(lockedDaySummary.tasksDone, 1);
    expect(lockedDaySummary.tasksTotal, 2);
    expect(lockedDaySummary.momentumPercent, 50);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'End Day pill is hidden before 11 PM, while Back to <Day> still renders if already ended',
      (tester) async {
    final beforeCutoff = DateTime(2026, 11, 14, 22, 59);
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(nowBuilder: () => beforeCutoff),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('End Day'), findsNothing);

    // If earlyEndedDayKey is already set for today (e.g. synced), TOMORROW'S PLAN renders permanently
    await settingsRepo.updateSettings('u1', {'earlyEndedDayKey': '2026-11-14'});
    await tester.pumpAndSettle();

    expect(find.text('Back to Sat'), findsNothing);
    expect(find.text("TOMORROW'S PLAN"), findsOneWidget);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'Today screen hides date and unbroken countdown during at-risk window',
      (tester) async {
    final lateNight = DateTime(2026, 11, 15, 1, 30);
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(nowBuilder: () => lateNight),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final logicalToday = settingsCubit.state.settings.logicalDay(lateNight);
    final expectedDate = DateFormat('EEE, MMM d').format(logicalToday);
    expect(find.text(expectedDate), findsOneWidget);
    expect(find.textContaining('left to stay unbroken'), findsNothing);
    expect(find.text('Protect your streak'), findsOneWidget);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'Unified daily tasks share one TasksCubit store, support Later unscheduling, and keep completed tasks inline',
      (tester) async {
    final fixedNow = DateTime(2026, 12, 4, 14, 0);
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    tasksRepo.docs.add({
      'id': 't_2',
      'title': 'Renew gym membership',
      'scheduledDateKey': '2026-12-04',
      'isCompleted': false,
      'sortOrder': 1,
      'createdAt': DateTime(2026, 12, 1).toIso8601String(),
    });
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(nowBuilder: () => fixedNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dayKey = settingsCubit.state.settings.activeDayKey(fixedNow);
    // "Renew gym membership" (scheduled for 2026-12-04) appears in Daily Tasks automatically.
    expect(find.text('Renew gym membership'), findsOneWidget);

    // Pull "Pay electricity bill" from Tasks sheet into today
    await tester.tap(find.textContaining('Pull'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay electricity bill'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Pick from Tasks'))).pop();
    await tester.pumpAndSettle();

    expect(tasksCubit.state.tasksForDay(dayKey).length, 2);
    expect(tasksCubit.state.tasks.length, 2);

    // 1. Moving "Pay electricity bill" to Later via TaskDetailSheet unschedules it from today
    await tester.tap(find.text('Pay electricity bill'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to Later'));
    await tester.pumpAndSettle();

    expect(tasksCubit.state.tasksForDay(dayKey).length, 1);
    final keptTask = tasksCubit.state.tasks.firstWhere((t) => t.id == 't_1');
    expect(keptTask.scheduledDateKey, isNull);

    // 2. Completing "Renew gym membership" marks it completed in TasksCubit in place
    final rowFinder = find.ancestor(
      of: find.text('Renew gym membership'),
      matching: find.byType(Dismissible),
    );
    final checkboxFinder = find.descendant(
      of: rowFinder,
      matching: find.byType(AppAnimatedCheckmark),
    );
    await tester.tap(checkboxFinder);
    await tester.pumpAndSettle();

    final completedTask =
        tasksCubit.state.tasks.firstWhere((t) => t.id == 't_2');
    expect(completedTask.isCompleted, isTrue);
    expect(
      tasksCubit.state.tasksForDay(dayKey).any((t) => t.id == 't_2'),
      isTrue,
    );

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets('Today header shows remaining work time pill and decreases as habits and tasks are checked', (tester) async {
    final fixedNow = DateTime(2026, 12, 5, 14, 0);
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    habitsRepo.habits[0]['estimatedMinutes'] = 20;
    habitsRepo.habits[1]['estimatedMinutes'] = 40;
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    tasksRepo.docs.add({
      'id': 't_release',
      'title': 'Write release notes',
      'scheduledDateKey': '2026-12-05',
      'estimatedMinutes': 30,
      'isCompleted': false,
      'sortOrder': 1,
      'createdAt': DateTime(2026, 12, 5).toIso8601String(),
    });
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(nowBuilder: () => fixedNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 20m + 40m + 30m = 1h 30m remaining inside TodayHeroCard
    expect(find.text('1h 30m left'), findsOneWidget);

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );

    // Check off Meditate (20m) -> 1h 10m remaining
    await tester.scrollUntilVisible(
      find.text('Meditate'),
      150,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    final meditateBtn = find.descendant(
      of: find.ancestor(
        of: find.text('Meditate'),
        matching: find.byType(HabitRowCard),
      ),
      matching: find.byType(FlameCheckButton),
    );
    await tester.scrollUntilVisible(
      meditateBtn,
      150,
      scrollable: verticalScrollable,
    );
    await tester.ensureVisible(meditateBtn);
    await tester.pumpAndSettle();
    await tester.tap(meditateBtn);
    await tester.pumpAndSettle();
    expect(habitsRepo.entries.length, 1);

    await tester.scrollUntilVisible(
      find.text('1h 10m left'),
      -150,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('1h 10m left'), findsOneWidget);

    // Check off Write release notes (30m) -> 40m remaining
    final taskRow = find.ancestor(
      of: find.text('Write release notes'),
      matching: find.byType(Dismissible),
    );
    await tester.ensureVisible(taskRow);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: taskRow, matching: find.byType(AppAnimatedCheckmark)),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('40m left'),
      -150,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('40m left'), findsOneWidget);

    // Tap the work-time label to open breakdown sheet
    await tester.tap(find.text('40m left'));
    await tester.pumpAndSettle();
    expect(find.text("Today's Work Time"), findsOneWidget);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'Today shows Up Next strip within 1h, hides it while active task runs, and Plan navigates to DayPlanScreen without 360px overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fixedNow = DateTime(2026, 12, 17, 13, 40);
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    tasksRepo.docs.add({
      'id': 't_upcoming_block',
      'title': 'Finish API schema',
      'scheduledDateKey': '2026-12-17',
      'scheduledStartMinutes': 14 * 60,
      'estimatedMinutes': 45,
      'isCompleted': false,
      'sortOrder': 0,
      'createdAt': DateTime(2026, 12, 17).toIso8601String(),
    });
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();
    final activeRepo = ActiveTaskRepo.test();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final habitsCubit = HabitsCubit(repo: habitsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
    final goalsCubit = GoalsCubit(repo: goalsRepo);
    final activeTaskCubit = ActiveTaskCubit(
      repo: activeRepo,
      notifications: notifications,
      clock: () => fixedNow,
      enableTicker: false,
    );

    habitsCubit.startObserving('u1');
    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<HabitsCubit>.value(value: habitsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
          BlocProvider<ActiveTaskCubit>.value(value: activeTaskCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(nowBuilder: () => fixedNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Single inline Up next highlight inside FocusListCard (no duplicate strip in HeroCard)
    expect(find.text('Finish API schema'), findsOneWidget);
    expect(find.textContaining('Up next · 2:00 PM (in 20m)'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);

    // Tapping task row opens TaskDetailSheet with Schedule quick action
    await tester.tap(find.text('Finish API schema'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Schedule time block'), findsOneWidget);
    Navigator.of(tester.element(find.text('Edit Task'))).pop();
    await tester.pumpAndSettle();

    // Starting an active task switches inline label from Up next to Doing
    await activeTaskCubit.startTask(
      taskId: 't_upcoming_block',
      taskTitle: 'Finish API schema',
      dayKey: '2026-12-17',
      durationMinutes: 45,
      completionAlert: TimerCompletionAlert.notification,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Up next · 2:00 PM'), findsNothing);
    expect(find.text('Doing'), findsOneWidget);

    // Tapping Plan pill navigates to DayPlanScreen
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.byType(DayPlanScreen), findsOneWidget);

    await activeTaskCubit.close();
    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    settingsRepo.dispose();
    habitsRepo.dispose();
    focusRepo.dispose();
    tasksRepo.dispose();
  });
}
