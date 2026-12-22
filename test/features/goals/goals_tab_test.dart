import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/views/horizon_detail/horizon_detail.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_tile.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/home/views/home/home.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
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

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async => {
        'hasOnboarded': true,
        'didCheckInOnce': true,
      };

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {}
}

class _FakeHabitsRepo extends HabitsRepo {
  _FakeHabitsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) =>
      const Stream.empty();

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) =>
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

  void dispose() => _ctrl.close();
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();
  final Map<String, Map<String, dynamic>> tasks = {};

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) =>
      Stream.value(tasks.values.toList());

  @override
  Future<void> upsertTask(
    String uid,
    Map<String, dynamic> taskData, {
    bool isUpdate = false,
  }) async {
    tasks[taskData['id'] as String] = Map<String, dynamic>.from(taskData);
  }

  @override
  Future<void> deleteTask(String uid, String taskId) async {
    tasks.remove(taskId);
  }
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

class _FakeGoalsRepo extends GoalsRepo {
  _FakeGoalsRepo() : super.test();

  final List<Map<String, dynamic>> horizons = [];
  final List<Map<String, dynamic>> goals = [];
  final _horizonsCtrl =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  final _goalsCtrl = StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) {
    scheduleMicrotask(() => _horizonsCtrl.add(List.from(horizons)));
    return _horizonsCtrl.stream;
  }

  @override
  Stream<List<Map<String, dynamic>>> observeGoals(String uid) {
    scheduleMicrotask(() => _goalsCtrl.add(List.from(goals)));
    return _goalsCtrl.stream;
  }

  @override
  Future<void> upsertHorizon(
    String uid,
    Map<String, dynamic> horizonData, {
    bool isUpdate = false,
  }) async {
    final idx = horizons.indexWhere((h) => h['id'] == horizonData['id']);
    if (idx >= 0) {
      horizons[idx] = Map.from(horizonData);
    } else {
      horizons.add(Map.from(horizonData));
    }
    _horizonsCtrl.add(List.from(horizons));
  }

  @override
  Future<void> deleteHorizon(
    String uid,
    String horizonId, {
    required bool moveGoalsToMonthly,
  }) async {
    horizons.removeWhere((h) => h['id'] == horizonId);
    if (moveGoalsToMonthly) {
      for (var i = 0; i < goals.length; i++) {
        if (goals[i]['customHorizonId'] == horizonId) {
          goals[i] = {
            ...goals[i],
            'horizon': 'monthly',
            'customHorizonId': null,
          };
        }
      }
    } else {
      goals.removeWhere((g) => g['customHorizonId'] == horizonId);
    }
    _horizonsCtrl.add(List.from(horizons));
    _goalsCtrl.add(List.from(goals));
  }

  @override
  Future<void> upsertGoal(
    String uid,
    Map<String, dynamic> goalData, {
    bool isUpdate = false,
  }) async {
    final idx = goals.indexWhere((g) => g['id'] == goalData['id']);
    if (idx >= 0) {
      goals[idx] = Map.from(goalData);
    } else {
      goals.add(Map.from(goalData));
    }
    _goalsCtrl.add(List.from(goals));
  }

  @override
  Future<void> deleteGoal(String uid, String goalId) async {
    goals.removeWhere((g) => g['id'] == goalId);
    _goalsCtrl.add(List.from(goals));
  }

  @override
  Future<void> deleteGoals(String uid, List<String> goalIds) async {
    final set = goalIds.toSet();
    goals.removeWhere((g) => set.contains(g['id']));
    _goalsCtrl.add(List.from(goals));
  }

  void dispose() {
    _horizonsCtrl.close();
    _goalsCtrl.close();
  }
}

void main() {
  testWidgets(
      'Goals tab displays vertical horizons, drills down to detail, adds & pushes goal, and supports Completed dropdown',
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

    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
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

    // Switch to Goals tab
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    // Built-in horizons render cleanly with zero folder setup
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('This Month'), findsOneWidget);
    expect(find.text('MY HORIZONS'), findsOneWidget);
    expect(find.text('Add custom horizon'), findsOneWidget);

    // Create a custom horizon from starter row
    await tester.tap(find.text('Add custom horizon'));
    await tester.pumpAndSettle();
    expect(find.text('New Custom Horizon'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'e.g. Q2 Launch, Summer Prep, 2026'),
      'Q2 Launch',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Horizon'));
    await tester.pumpAndSettle();

    expect(find.text('Q2 Launch'), findsOneWidget);
    expect(goalsCubit.state.customHorizons.length, 1);

    // Tap 'This Week' row -> navigates to GoalHorizonDetailScreen
    await tester.tap(find.text('This Week'));
    await tester.pumpAndSettle();
    expect(find.byType(GoalHorizonDetailScreen), findsOneWidget);

    // Add two goals via quick-add bar
    final quickAddField =
        find.widgetWithText(TextField, 'Add a goal to This Week…');
    await tester.enterText(quickAddField, 'Ship Goals redesign');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    await tester.enterText(quickAddField, 'Run 20km');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Ship Goals redesign'), findsOneWidget);
    expect(find.text('Run 20km'), findsOneWidget);

    // Push 'Ship Goals redesign' to Today
    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    expect(find.text('In Today ✓'), findsOneWidget);
    expect(tasksCubit.state.tasks.length, 1);
    expect(
      tasksCubit.state.tasks.first.sourceGoalId,
      goalsCubit.state.goals.first.id,
    );

    // Complete first goal -> sinks into Completed (1) inside detail screen
    await goalsCubit.toggleGoal(goalsCubit.state.goals.first);
    await tester.pumpAndSettle();
    expect(find.text('Completed (1)'), findsOneWidget);

    // Navigate back to Goals overview -> verify Completed dropdown appears
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(GoalHorizonDetailScreen), findsNothing);
    expect(find.text('Completed'), findsOneWidget);

    // Expand Completed dropdown
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Ship Goals redesign'), findsOneWidget);

    // Switch to Today tab and verify inline goal origin label is shown
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Weekly Goal', findRichText: true),
      findsOneWidget,
    );

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    focusRepo.dispose();
    goalsRepo.dispose();
  });

  testWidgets('GoalTile expands subtasks and updates live progress bar',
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

    focusCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    goalsCubit.startObserving('u1');
    await settingsCubit.startObserving('u1');

    await goalsCubit.addGoal(
      horizon: GoalHorizonType.weekly,
      title: 'Launch Mobile v2',
    );
    final goalId = goalsCubit.state.goals.first.id;
    await tasksCubit.addTask(title: 'Build UI', sourceGoalId: goalId);
    await tasksCubit.addTask(title: 'Write Tests', sourceGoalId: goalId);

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
          onGenerateRoute: onGenerateRoutes,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This Week'));
    await tester.pumpAndSettle();

    expect(find.byType(GoalTile), findsOneWidget);
    expect(find.text('0/2 tasks'), findsOneWidget);

    await tester.tap(find.text('0/2'));
    await tester.pumpAndSettle();
    expect(find.text('Build UI'), findsOneWidget);
    expect(find.text('Write Tests'), findsOneWidget);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
    focusRepo.dispose();
    goalsRepo.dispose();
  });
}
