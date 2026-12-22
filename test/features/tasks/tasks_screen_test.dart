import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/views/tasks/tasks.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/upcoming_task_tile.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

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

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) =>
      const Stream.empty();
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

  final List<Map<String, dynamic>> docs = [];
  List<String> savedCategoriesStore = [];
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
  Future<List<String>> loadSavedCategories() async =>
      List<String>.from(savedCategoriesStore);

  @override
  Future<void> saveCategories(List<String> categories) async {
    savedCategoriesStore = List<String>.from(categories);
  }

  void dispose() => _ctrl.close();
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

void main() {
  testWidgets(
      'TasksScreen expandable quick-add, 4-bucket layout, Today summary card, and TaskDetailSheet edit',
      (tester) async {
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);

    focusCubit.startObserving('u1@example.com');
    tasksCubit.startObserving('u1@example.com');

    var openedTodayCount = 0;

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          home: Scaffold(
            body: TasksScreen(
              onOpenToday: () => openedTodayCount += 1,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Empty state shown initially, duplicate + Task button absent
    expect(find.text('Capture tasks for later'), findsOneWidget);
    expect(find.text('+ Task'), findsNothing);

    // Quick-add bar is collapsed at rest (no accessory icons visible)
    expect(find.byTooltip('Set estimated time'), findsNothing);

    // Focusing quick-add reveals preset date chips & accessory icons
    final quickField = find.widgetWithText(TextField, 'Add a task…');
    await tester.tap(quickField);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Set estimated time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30m'));
    await tester.pumpAndSettle();

    await tester.enterText(quickField, 'Prepare sprint slides');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('UPCOMING'), findsOneWidget);
    expect(find.text('Prepare sprint slides'), findsOneWidget);
    expect(find.text('30m'), findsOneWidget);

    final tileTodayBtn = find.descendant(
      of: find.byType(UpcomingTaskTile),
      matching: find.text('+ Today'),
    );
    expect(tileTodayBtn, findsOneWidget);

    // Push directly to Today -> moves into compact Today summary card
    await tester.tap(tileTodayBtn);
    await tester.pumpAndSettle();

    // Unfocus quick-add so its preset strip collapses cleanly before verifying Today card
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('1 task'), findsOneWidget);
    expect(find.text('View'), findsOneWidget);
    expect(find.text('In Today ✓'), findsNothing);

    // Tapping Today summary card jumps to Today tab
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(openedTodayCount, 1);

    final todayKey = settingsCubit.state.settings.activeDayKey(DateTime.now());
    final todayItems = tasksCubit.state.tasksForDay(todayKey);
    expect(todayItems.single.title, 'Prepare sprint slides');
    expect(todayItems.single.estimatedMinutes, 30);

    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Add a Someday task and edit via unified TaskDetailSheet
    await tester.enterText(quickField, 'Read design book');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    expect(find.text('SOMEDAY'), findsOneWidget);

    await tester.tap(find.text('Read design book'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Task'), findsOneWidget);

    final titleField = find.widgetWithText(TextField, 'Read design book');
    await tester.enterText(titleField, 'Read refactoring book');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Read refactoring book'), findsOneWidget);

    await authCubit.close();
    await settingsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'TasksScreen merges Needs Attention with Move all to Today and filters via header sheet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    tasksRepo.docs.addAll([
      {
        'id': 'old_2026-12-03_s0',
        'title': 'Finish tax form',
        'rolledFromDayKey': '2026-12-03',
        'isCompleted': false,
        'sortOrder': 0,
        'createdAt': DateTime(2026, 12, 4).toIso8601String(),
      },
      {
        'id': 'overdue_1',
        'title': 'Pay internet bill',
        'scheduledDateKey': '2026-12-01',
        'isCompleted': false,
        'sortOrder': 0,
        'createdAt': DateTime(2026, 11, 30).toIso8601String(),
      },
    ]);
    final notifications = _FakeNotifications();

    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);

    focusCubit.startObserving('u1@example.com');
    tasksCubit.startObserving('u1@example.com');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          home: const Scaffold(body: TasksScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('NEEDS ATTENTION'), findsOneWidget);
    expect(find.text('Move all to Today'), findsOneWidget);
    expect(find.text('Finish tax form'), findsOneWidget);
    expect(find.text('From Dec 3'), findsOneWidget);
    expect(find.text('Pay internet bill'), findsOneWidget);

    // Focus quick-add, create custom category "Home", and add two tasks
    final quickField = find.widgetWithText(TextField, 'Add a task…');
    await tester.tap(quickField);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Set category'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Set category'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'New category name…'),
      'Home',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    await tester.enterText(quickField, 'Fix kitchen sink');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Fix kitchen sink'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);

    // Open header Filter sheet and filter by Home (1)
    await tester.tap(find.byTooltip('Filter tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Filter Tasks'), findsOneWidget);
    await tester.tap(find.text('Home (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Filtered: Home'), findsOneWidget);
    expect(find.text('Fix kitchen sink'), findsOneWidget);
    expect(find.text('Finish tax form'), findsNothing);

    // Clear active filter banner
    await tester.tap(find.text('Filtered: Home'));
    await tester.pumpAndSettle();
    expect(find.text('Finish tax form'), findsOneWidget);

    // Bulk move Needs Attention items to Today
    await tester.tap(find.text('Move all to Today'));
    await tester.pumpAndSettle();
    expect(find.text('NEEDS ATTENTION'), findsNothing);
    expect(find.text('2 tasks'), findsOneWidget);

    final todayKey = settingsCubit.state.settings.activeDayKey(DateTime.now());
    expect(tasksCubit.state.tasksForDay(todayKey).length, 2);

    await authCubit.close();
    await settingsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    focusRepo.dispose();
    tasksRepo.dispose();
  });

  testWidgets(
      'TasksScreen supports Today preset quick-add, Today summary count updates, and Tomorrow -> Today rollover',
      (tester) async {
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final notifications = _FakeNotifications();

    final now = DateTime.now();
    final authCubit = AuthCubit(repo: authRepo);
    final settingsCubit = SettingsCubit(repo: settingsRepo, clock: () => now);
    final focusCubit = FocusCubit(repo: focusRepo);
    final tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);

    focusCubit.startObserving('u1@example.com');
    tasksCubit.startObserving('u1@example.com');

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<FocusCubit>.value(value: focusCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          home: const Scaffold(body: TasksScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final naturalToday = settingsCubit.state.settings.logicalDay(now);
    final todayKey = DaySettings.dayKey(naturalToday);
    final nextDay = DateTime(
      naturalToday.year,
      naturalToday.month,
      naturalToday.day + 1,
      12,
    );
    final tomorrowKey = DaySettings.dayKey(nextDay);

    final quickField = find.widgetWithText(TextField, 'Add a task…');
    await tester.tap(quickField);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    await tester.enterText(quickField, 'First today task');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    await tester.enterText(quickField, 'Second today task');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tomorrow').first);
    await tester.pumpAndSettle();
    await tester.enterText(quickField, 'Tomorrow prep task');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('2 tasks'), findsOneWidget);
    expect(find.text('UPCOMING'), findsOneWidget);

    final firstTask = tasksCubit.state.tasksForDay(todayKey).first;
    await tasksCubit.toggleTask(
      firstTask,
      settings: settingsCubit.state.settings,
      activeDayKey: todayKey,
    );
    await tester.pumpAndSettle();

    expect(find.text('1/2 done'), findsOneWidget);
    expect(find.textContaining('COMPLETED ('), findsNothing);

    // Advance logical day -> Tomorrow task becomes Today task
    settingsCubit.refreshLogicalDay(nextDay);
    await tester.pumpAndSettle();
    expect(settingsCubit.state.currentDayKey, tomorrowKey);
    final rolledBuckets = UpcomingTaskGrouper.groupForTasksScreen(
      tasksCubit.state.tasks,
      nextDay,
      activeDayKey: tomorrowKey,
    );
    expect(
      rolledBuckets.todayTasks.map((t) => t.title).toList(),
      ['Tomorrow prep task'],
    );

    await authCubit.close();
    await settingsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    focusRepo.dispose();
    tasksRepo.dispose();
  });
}
