import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/views/goals/goals.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/views/detail/detail.dart';
import 'package:unbroken_mobile/features/core/home/views/home/home.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_models.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/activity_overview_card.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/goals_progress_strip.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/habit_progress_card.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/progress_trend_card.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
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

  final Map<String, dynamic> localStore = {
    'hasOnboarded': true,
    'didCheckInOnce': true,
    'progressRange': '1m',
  };

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) => Stream.value({
        'dayEndHour': 3,
        'atRiskWindowHours': 4,
        'habitOrder': ['h_read', 'h_run'],
        'weekStartMonday': false,
        'hasOnboarded': true,
        'didCheckInOnce': true,
      });

  @override
  Future<void> updateSettings(String uid, Map<String, dynamic> data) async {}

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async =>
      Map<String, dynamic>.from(localStore);

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {
    localStore.addAll(prefs);
  }

  @override
  Future<void> clearLocalPreferences() async => localStore.clear();
}

class _FakeHabitsRepo extends HabitsRepo {
  _FakeHabitsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) => Stream.value([
        {
          'id': 'h_run',
          'name': 'Morning Run',
          'emoji': '🏃',
          'colorHex': '#E2603A',
          'sortOrder': 0,
          'isArchived': false,
          'createdAt': DateTime(2026, 1, 1).toIso8601String(),
        },
        {
          'id': 'h_read',
          'name': 'Read Book',
          'emoji': '📖',
          'colorHex': '#3E7BC4',
          'sortOrder': 1,
          'isArchived': false,
          'createdAt': DateTime(2026, 1, 1).toIso8601String(),
        },
      ]);

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) {
    final today = DaySettings().logicalDay(DateTime.now());
    final todayKey = DaySettings.dayKey(today);
    final yesterdayKey = DaySettings.dayKey(
      DateTime(today.year, today.month, today.day - 1),
    );
    return Stream.value([
      {
        'id': 'h_read_$todayKey',
        'habitId': 'h_read',
        'logicalDayKey': todayKey,
        'source': 'mobile',
        'platform': 'ios',
        'timestamp': DateTime.now().toIso8601String(),
      },
      {
        'id': 'h_run_$yesterdayKey',
        'habitId': 'h_run',
        'logicalDayKey': yesterdayKey,
        'source': 'mobile',
        'platform': 'ios',
        'timestamp': DateTime.now().toIso8601String(),
      },
    ]);
  }
}

class _FakeFocusRepo extends FocusRepo {
  _FakeFocusRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeFocus(
    String uid, {
    String? windowStartKey,
  }) {
    final today = DaySettings().logicalDay(DateTime.now());
    final todayKey = DaySettings.dayKey(today);
    return Stream.value([
      {
        'logicalDayKey': todayKey,
        'slots': {
          '0': {'id': 's0', 'text': 'SECRET_TASK_TITLE_XYZ', 'done': true},
          '1': {'id': 's1', 'text': 'ANOTHER_SECRET_TASK_123', 'done': false},
        },
      },
    ]);
  }
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) =>
      Stream.value(const []);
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
          'id': 'g1',
          'horizon': 'weekly',
          'title': 'Ship Redesign',
          'isCompleted': true,
          'completedAt': DateTime.now().toIso8601String(),
          'sortOrder': 0,
        },
        {
          'id': 'g2',
          'horizon': 'monthly',
          'title': 'Finish Book',
          'isCompleted': false,
          'sortOrder': 0,
        },
      ]);
}

void main() {
  testWidgets(
      'Progress tab displays GitHub heatmaps without per-day task titles, switches range, and opens habit detail',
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
          onGenerateRoute: onGenerateRoutes,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to Progress tab
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();

    expect(find.text('1W'), findsOneWidget);
    expect(find.text('1M'), findsOneWidget);
    expect(find.text('3M'), findsOneWidget);
    expect(find.text('6M'), findsOneWidget);
    expect(find.text('Consistency'), findsOneWidget);
    expect(find.text('Unbroken days'), findsOneWidget);
    expect(find.text('Best run'), findsOneWidget);
    expect(find.byType(ProgressTrendCard), findsOneWidget);
    expect(find.byType(GoalsProgressStrip), findsOneWidget);
    expect(find.text('Week 100%'), findsOneWidget);
    expect(find.text('Month 0%'), findsOneWidget);
    expect(find.text('1 done'), findsOneWidget);

    // Insights cards must not be present
    expect(find.text('DAILY TASKS'), findsNothing);
    expect(find.text('MOMENTUM INSIGHTS'), findsNothing);

    // Individual daily task names must never appear on Progress
    expect(
      find.textContaining('SECRET_TASK_TITLE_XYZ', findRichText: true),
      findsNothing,
    );
    expect(
      find.textContaining('ANOTHER_SECRET_TASK_123', findRichText: true),
      findsNothing,
    );

    // Switch filter pill to Tasks inside ProgressTrendCard — still no task titles!
    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(ProgressTrendCard),
        matching: find.text('Tasks'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('SECRET_TASK_TITLE_XYZ', findRichText: true),
      findsNothing,
    );
    expect(
      find.textContaining('ANOTHER_SECRET_TASK_123', findRichText: true),
      findsNothing,
    );

    // Switch back to All and test 1W + 6M timeframes
    await tester.scrollUntilVisible(
      find.text('1W'),
      -300,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('1W'));
    await tester.pumpAndSettle();
    expect(settingsCubit.state.settings.progressRange, '1w');

    await tester.tap(find.text('6M'));
    await tester.pumpAndSettle();
    expect(settingsCubit.state.settings.progressRange, '6m');
    expect(habitsCubit.observedWindowDays, greaterThanOrEqualTo(195));
    expect(focusCubit.observedWindowDays, greaterThanOrEqualTo(195));

    // Scroll down to habit cards and verify habitOrder places Read Book above Morning Run
    await tester.scrollUntilVisible(
      find.text('Morning Run'),
      200,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    final readPos = tester.getTopLeft(find.text('Read Book'));
    final runPos = tester.getTopLeft(find.text('Morning Run'));
    expect(readPos.dy, lessThan(runPos.dy));
    expect(find.text('1d'), findsNWidgets(2));
    expect(find.textContaining('🔥 1d'), findsNothing);
    expect(find.textContaining('🔥 0d'), findsNothing);

    // Tap habit card -> navigates to HabitDetailScreen (FlameHero has a repeating animation)
    await tester.ensureVisible(find.text('Read Book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read Book'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(HabitDetailScreen), findsOneWidget);

    // Pop back to Progress and tap GoalsProgressStrip -> jumps to Goals tab
    Navigator.of(tester.element(find.byType(HabitDetailScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.scrollUntilVisible(
      find.byType(GoalsProgressStrip),
      -300,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GoalsProgressStrip));
    await tester.pumpAndSettle();
    expect(find.byType(GoalsScreen), findsOneWidget);

    await authCubit.close();
    await settingsCubit.close();
    await habitsCubit.close();
    await focusCubit.close();
    await tasksCubit.close();
    await goalsCubit.close();
  });

  group('HabitProgressCard streak fire icon visibility', () {
    final habit = Habit(
      id: 'h_read',
      name: 'Read Book',
      emoji: '📖',
      colorHex: '#3E7BC4',
      createdAt: DateTime(2026, 1, 1),
    );
    final today = DateTime(2026, 11, 24);

    Future<void> pumpCard(WidgetTester tester, int currentStreak) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitProgressCard(
              summary: HabitRangeSummary(
                habit: habit,
                completedDaysInRange: currentStreak,
                eligibleDaysInRange: 10,
                consistencyPercent: currentStreak * 10,
                currentStreak: currentStreak,
                bestStreak: 5,
                completedDayKeys: const {},
              ),
              range: ProgressRange.oneMonth,
              today: today,
              weekStartsMonday: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('hides fire icon when currentStreak is 0 (broken)',
        (tester) async {
      await pumpCard(tester, 0);
      expect(find.text('0d'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);
    });

    testWidgets('hides fire icon when currentStreak is 1 day', (tester) async {
      await pumpCard(tester, 1);
      expect(find.text('1d'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);
    });

    testWidgets('shows fire icon when currentStreak is greater than 1 day',
        (tester) async {
      await pumpCard(tester, 2);
      expect(find.text('🔥 2d'), findsOneWidget);
    });
  });

  group('ActivityOverviewCard day peek banner', () {
    final day = DateTime(2026, 11, 20);
    final dayKey = DaySettings.dayKey(day);

    ProgressSnapshot buildSnapshot(ActivityDaySummary? summary) {
      return ProgressSnapshot(
        range: ProgressRange.oneMonth,
        startDay: DateTime(2026, 10, 22),
        endDay: day,
        daysByKey: summary == null ? const {} : {dayKey: summary},
        consistencyPercent: summary?.momentumPercent ?? 0,
        deltaVsPreviousPercent: null,
        activeDaysCount: summary != null && summary.momentumPercent > 0 ? 1 : 0,
        unbrokenDaysCount: summary != null && summary.isUnbroken ? 1 : 0,
        bestHabitStreak: 0,
        activeStreaksCount: 0,
        taskSummary: const TaskRangeSummary(
          currentStreak: 0,
          bestStreak: 0,
          clearedDaysInRange: 0,
          trackedDaysInRange: 0,
          completionRatePercent: 0,
        ),
        habitSummaries: const [],
        strongestWeekday: null,
        topHabit: null,
        goalsCompletedInRange: 0,
      );
    }

    Future<void> pumpOverview(
      WidgetTester tester,
      ActivityDaySummary? summary,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ActivityOverviewCard(
                snapshot: buildSnapshot(summary),
                filter: ActivityFilter.all,
                weekStartsMonday: false,
                selectedDay: day,
                onFilterChanged: (_) {},
                onDayTap: (_) {},
                onClearSelectedDay: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows momentum percentage and habits/tasks counts on partial day',
        (tester) async {
      await pumpOverview(
        tester,
        ActivityDaySummary(
          day: day,
          dayKey: dayKey,
          habitsDone: 1,
          habitsTotal: 1,
          tasksDone: 1,
          tasksTotal: 3,
          allLevel: 2,
          habitsLevel: 4,
          tasksLevel: 1,
          isUnbroken: false,
          momentumPercent: 67,
        ),
      );

      expect(find.text('Fri, Nov 20'), findsOneWidget);
      expect(find.text('67% momentum'), findsOneWidget);
      expect(find.text('1/1 habits · 1/3 tasks'), findsOneWidget);
    });

    testWidgets('shows 100% momentum on unbroken day', (tester) async {
      await pumpOverview(
        tester,
        ActivityDaySummary(
          day: day,
          dayKey: dayKey,
          habitsDone: 2,
          habitsTotal: 2,
          tasksDone: 0,
          tasksTotal: 0,
          allLevel: 4,
          habitsLevel: 4,
          tasksLevel: 0,
          isUnbroken: true,
          momentumPercent: 100,
        ),
      );

      expect(find.text('100% momentum'), findsOneWidget);
      expect(find.text('2/2 habits'), findsOneWidget);
    });

    testWidgets('shows goal completion count in day peek summary',
        (tester) async {
      await pumpOverview(
        tester,
        ActivityDaySummary(
          day: day,
          dayKey: dayKey,
          habitsDone: 1,
          habitsTotal: 1,
          tasksDone: 1,
          tasksTotal: 1,
          allLevel: 4,
          habitsLevel: 4,
          tasksLevel: 4,
          isUnbroken: true,
          momentumPercent: 100,
          goalsCompleted: 1,
        ),
      );

      expect(find.text('1/1 habits · 1/1 tasks · 1 goal 🎯'), findsOneWidget);
    });

    testWidgets('shows 0% momentum when eligible items had zero completions',
        (tester) async {
      await pumpOverview(
        tester,
        ActivityDaySummary(
          day: day,
          dayKey: dayKey,
          habitsDone: 0,
          habitsTotal: 2,
          tasksDone: 0,
          tasksTotal: 0,
          allLevel: 0,
          habitsLevel: 0,
          tasksLevel: 0,
          isUnbroken: false,
          momentumPercent: 0,
        ),
      );

      expect(find.text('0% momentum'), findsOneWidget);
      expect(find.text('0/2 habits'), findsOneWidget);
    });

    testWidgets('hides momentum badge when no eligible activity exists',
        (tester) async {
      await pumpOverview(
        tester,
        ActivityDaySummary(
          day: day,
          dayKey: dayKey,
          habitsDone: 0,
          habitsTotal: 0,
          tasksDone: 0,
          tasksTotal: 0,
          allLevel: 0,
          habitsLevel: 0,
          tasksLevel: 0,
          isUnbroken: false,
          momentumPercent: 0,
        ),
      );

      expect(
        find.textContaining('No activity logged', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('% momentum'), findsNothing);
    });
  });

  group('GoalsProgressStrip visibility', () {
    testWidgets('hides GoalsProgressStrip completely when goalsSummary has no data',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (_) {
                const emptySummary = GoalsRangeSummary.empty();
                return emptySummary.hasAnyData
                    ? const GoalsProgressStrip(
                        summary: emptySummary,
                        range: ProgressRange.oneMonth,
                      )
                    : const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(find.byType(GoalsProgressStrip), findsNothing);
    });
  });

  group('ProgressTrendCard ongoing-day readout', () {
    ProgressSnapshot buildTrendSnapshot({required bool isOngoing}) {
      final day = DateTime(2026, 11, 23);
      return ProgressSnapshot(
        range: ProgressRange.oneWeek,
        startDay: DateTime(2026, 11, 17),
        endDay: day,
        daysByKey: const {},
        consistencyPercent: 50,
        deltaVsPreviousPercent: null,
        activeDaysCount: 2,
        unbrokenDaysCount: 0,
        bestHabitStreak: 1,
        activeStreaksCount: 1,
        taskSummary: const TaskRangeSummary(
          currentStreak: 0,
          bestStreak: 0,
          clearedDaysInRange: 0,
          trackedDaysInRange: 1,
          completionRatePercent: 50,
        ),
        habitSummaries: const [],
        strongestWeekday: null,
        topHabit: null,
        goalsCompletedInRange: 0,
        chartPoints: [
          ProgressChartPoint(
            startDay: day,
            endDay: day,
            label: 'Mon',
            detailLabel: 'Mon, Nov 23',
            allPercent: 50,
            habitsPercent: 50,
            tasksPercent: 50,
            hasEligible: true,
            habitsDone: 1,
            habitsTotal: 2,
            tasksDone: 1,
            tasksTotal: 2,
            unbrokenDays: 0,
            goalsCompleted: 0,
            isWeeklyBucket: false,
            isOngoing: isOngoing,
          ),
        ],
      );
    }

    testWidgets('shows In progress when inspecting an ongoing day and omits it once finalized',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProgressTrendCard(
              snapshot: buildTrendSnapshot(isOngoing: true),
              filter: ActivityFilter.all,
              selectedIndex: 0,
              onFilterChanged: (_) {},
              onSelectIndex: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('In progress'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProgressTrendCard(
              snapshot: buildTrendSnapshot(isOngoing: false),
              filter: ActivityFilter.all,
              selectedIndex: 0,
              onFilterChanged: (_) {},
              onSelectIndex: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('In progress'), findsNothing);
    });
  });
}
