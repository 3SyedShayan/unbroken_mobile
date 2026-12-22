import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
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
        'uid': 'test_user',
        'email': 'test@example.com',
      };
  @override
  Stream<Map<String, dynamic>?> authStateChanges() =>
      Stream.value({'uid': 'test_user', 'email': 'test@example.com'});
}

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo() : super.test();
  @override
  Stream<Map<String, dynamic>> observeSettings(String uid) =>
      const Stream.empty();
}

class _FakeHabitsRepo extends HabitsRepo {
  _FakeHabitsRepo() : super.test();
  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) =>
      const Stream.empty();
  @override
  Stream<List<Map<String, dynamic>>> observeEntries(String uid,
          {String? windowStartKey}) =>
      const Stream.empty();
}

class _FakeFocusRepo extends FocusRepo {
  _FakeFocusRepo() : super.test();
  @override
  Stream<List<Map<String, dynamic>>> observeFocus(String uid,
          {String? windowStartKey}) =>
      const Stream.empty();
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();
  int observeTasksCalls = 0;

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) {
    observeTasksCalls++;
    return Stream.value(const []);
  }
}

class _FakeGoalsRepo extends GoalsRepo {
  _FakeGoalsRepo() : super.test();
  int observeHorizonsCalls = 0;
  int observeGoalsCalls = 0;

  @override
  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) {
    observeHorizonsCalls++;
    return Stream.value(const []);
  }

  @override
  Stream<List<Map<String, dynamic>>> observeGoals(String uid) {
    observeGoalsCalls++;
    return Stream.value(const []);
  }
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

void main() {
  testWidgets(
      'Tapping Tasks, Goals, and Progress tabs switches IndexedStack and lazily observes repos',
      (tester) async {
    final authRepo = _FakeAuthRepo();
    final settingsRepo = _FakeSettingsRepo();
    final habitsRepo = _FakeHabitsRepo();
    final focusRepo = _FakeFocusRepo();
    final tasksRepo = _FakeTasksRepo();
    final goalsRepo = _FakeGoalsRepo();
    final notifications = _FakeNotifications();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(create: (_) => AuthCubit(repo: authRepo)),
          BlocProvider<SettingsCubit>(
              create: (_) => SettingsCubit(repo: settingsRepo)),
          BlocProvider<HabitsCubit>(
              create: (_) => HabitsCubit(repo: habitsRepo)),
          BlocProvider<FocusCubit>(create: (_) => FocusCubit(repo: focusRepo)),
          BlocProvider<TasksCubit>(
              create: (_) =>
                  TasksCubit(repo: tasksRepo, notifications: notifications)),
          BlocProvider<GoalsCubit>(create: (_) => GoalsCubit(repo: goalsRepo)),
        ],
        child: const MaterialApp(
          onGenerateRoute: onGenerateRoutes,
          home: HomeScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify initially on Today (Dashboard) and lazy tabs have not mounted
    expect(find.text('Capture tasks for later'), findsNothing);
    expect(find.text('This Week'), findsNothing);
    expect(tasksRepo.observeTasksCalls, 0);
    expect(goalsRepo.observeHorizonsCalls, 0);
    expect(goalsRepo.observeGoalsCalls, 0);

    // Verify Settings is not in the bottom nav bar, and is accessible from Today header
    expect(find.text('Settings'), findsNothing);
    final settingsButtonFinder = find.byTooltip('Settings');
    expect(settingsButtonFinder, findsOneWidget);

    await tester.tap(settingsButtonFinder);
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('APPEARANCE'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('APPEARANCE'), findsNothing);

    // Tap on Tasks tab
    final tasksTabFinder = find.text('Tasks');
    expect(tasksTabFinder, findsOneWidget);

    await tester.tap(tasksTabFinder);
    await tester.pumpAndSettle();

    expect(find.text('Capture tasks for later'), findsOneWidget);
    expect(tasksRepo.observeTasksCalls, 1);

    // Tap on Goals tab
    final goalsTabFinder = find.text('Goals');
    expect(goalsTabFinder, findsOneWidget);

    await tester.tap(goalsTabFinder);
    await tester.pumpAndSettle();

    // Verify Goals tab is now visible and Goals listeners started
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('This Month'), findsOneWidget);
    expect(goalsRepo.observeHorizonsCalls, 1);
    expect(goalsRepo.observeGoalsCalls, 1);

    // Tap on Progress tab
    final progressTabFinder = find.text('Progress');
    expect(progressTabFinder, findsOneWidget);

    await tester.tap(progressTabFinder);
    await tester.pumpAndSettle();

    // Verify Progress tab is now visible
    expect(find.text('Your Progress Starts Today'), findsOneWidget);
  });
}
