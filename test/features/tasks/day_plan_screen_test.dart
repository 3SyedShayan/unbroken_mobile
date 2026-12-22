import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/views/day_plan/day_plan.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo() : super.test();

  final Map<String, dynamic> settingsData = {
    'dayEndHour': 3,
    'atRiskWindowHours': 4,
    'habitOrder': <String>[],
    'weekStartMonday': false,
    'hasOnboarded': true,
    'didCheckInOnce': true,
    'sleepTimeMinutes': 23 * 60,
    'wakeTimeMinutes': 7 * 60,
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
        'sleepTimeMinutes': settingsData['sleepTimeMinutes'],
        'wakeTimeMinutes': settingsData['wakeTimeMinutes'],
      };

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {}

  void dispose() => _ctrl.close();
}

class _FakeHabitsRepo extends HabitsRepo {
  _FakeHabitsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) =>
      Stream.value(const []);

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) => Stream.value(const []);
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();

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

  @override
  Future<void> deleteTask(String uid, String taskId) async {
    docs.removeWhere((d) => d['id'] == taskId);
    _ctrl.add(List<Map<String, dynamic>>.from(docs));
  }

  void dispose() => _ctrl.close();
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();

  final List<String> scheduledIds = [];
  final List<String> cancelledIds = [];

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<bool> requestExactAlarmPermissionIfNeeded() async => true;

  @override
  Future<void> rescheduleDailyReminders({
    required bool morningEnabled,
    required String morningTime,
    required bool nightEnabled,
    required String nightTime,
  }) async {}

  @override
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime scheduledAt,
    String? notes,
    String? customBody,
  }) async {
    scheduledIds.add(taskId);
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    cancelledIds.add(taskId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixedNow = DateTime(2026, 12, 17, 13, 20);
  const dayKey = '2026-12-17';

  late _FakeSettingsRepo settingsRepo;
  late _FakeHabitsRepo habitsRepo;
  late _FakeTasksRepo tasksRepo;
  late _FakeNotifications notifications;
  late LocalNotificationService originalNotifications;
  late SettingsCubit settingsCubit;
  late HabitsCubit habitsCubit;
  late TasksCubit tasksCubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    originalNotifications = LocalNotificationService.ins;
    settingsRepo = _FakeSettingsRepo();
    habitsRepo = _FakeHabitsRepo();
    tasksRepo = _FakeTasksRepo();
    notifications = _FakeNotifications();
    LocalNotificationService.ins = notifications;
    settingsCubit = SettingsCubit(repo: settingsRepo);
    habitsCubit = HabitsCubit(repo: habitsRepo, notifications: notifications);
    tasksCubit = TasksCubit(
      repo: tasksRepo,
      notifications: notifications,
      clock: () => fixedNow,
    );

    await settingsCubit.startObserving('u1');
    habitsCubit.startObserving('u1');
    tasksCubit.startObserving('u1');
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() async {
    await tasksCubit.close();
    await habitsCubit.close();
    await settingsCubit.close();
    LocalNotificationService.ins = originalNotifications;
    settingsRepo.dispose();
    tasksRepo.dispose();
  });

  Widget buildSubject({DateTime? customNow}) {
    final now = customNow ?? fixedNow;
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>.value(value: settingsCubit),
        BlocProvider<HabitsCubit>.value(value: habitsCubit),
        BlocProvider<TasksCubit>.value(value: tasksCubit),
      ],
      child: MaterialApp(
        scaffoldMessengerKey: scaffoldMessengerKey,
        onGenerateRoute: onGenerateRoutes,
        home: DayPlanScreen(nowBuilder: () => now),
      ),
    );
  }

  testWidgets('stacks back-to-back 30m tasks full-width and snaps to 2:30 PM on 2 PM row tap', (tester) async {
    await tasksCubit.addTask(
      title: 'First 30m',
      scheduledDateKey: dayKey,
      scheduledStartMinutes: 14 * 60,
      estimatedMinutes: 30,
    );
    await tasksCubit.addTask(
      title: 'Second 30m',
      scheduledDateKey: dayKey,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    // Earlier hours collapsed (at 1:20 PM, 12 PM is the 1 earlier hour shown, 3 AM - 12 PM collapsed)
    expect(find.textContaining('Earlier today'), findsOneWidget);
    expect(find.text('11 AM'), findsNothing);

    // Expand earlier hours
    await tester.tap(find.textContaining('Earlier today'));
    await tester.pumpAndSettle();
    expect(find.text('11 AM'), findsOneWidget);

    // Collapse back
    await tester.tap(find.textContaining('Hide earlier hours'));
    await tester.pumpAndSettle();
    expect(find.text('11 AM'), findsNothing);

    // Select unscheduled task and tap 2 PM row -> snaps to 2:30 PM right after First 30m
    await tester.tap(find.text('Second 30m'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('2 PM'));
    await tester.pumpAndSettle();
    final labelRect = tester.getRect(find.text('2 PM'));
    // Tap the visible lower half (:30) of the 2 PM row below First 30m
    await tester.tapAt(Offset(labelRect.right + 80, labelRect.top + 60));
    await tester.pumpAndSettle();

    final second = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Second 30m');
    expect(second.scheduledStartMinutes, 14 * 60 + 30);

    // Both blocks share the exact same left X (full width) and Second sits strictly below First
    final firstBox = tester.getRect(find.text('First 30m'));
    final secondBox = tester.getRect(find.text('Second 30m'));
    expect((firstBox.left - secondBox.left).abs(), lessThan(1.0));
    expect(secondBox.top, greaterThan(firstBox.bottom));
  });

  testWidgets('blocks scheduling in past hours on Today', (tester) async {
    await tasksCubit.addTask(
      title: 'Draft proposal',
      scheduledDateKey: dayKey,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Draft proposal'));
    await tester.pumpAndSettle();

    // 12 PM is the 1 visible past hour at 1:20 PM
    final labelRect = tester.getRect(find.text('12 PM'));
    await tester.tapAt(Offset(labelRect.right + 80, labelRect.center.dy + 12));
    await tester.pumpAndSettle();

    final task = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Draft proposal');
    expect(task.scheduledStartMinutes, isNull);
    expect(find.text('That time has already passed'), findsOneWidget);
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();
  });

  testWidgets('Auto-fill stops before sleep time, while manual tap prompts override and allows scheduling', (tester) async {
    final lateEvening = DateTime(2026, 12, 17, 22, 10);
    await tasksCubit.addTask(
      title: 'Evening wrap',
      scheduledDateKey: dayKey,
      estimatedMinutes: 30,
    );
    await tasksCubit.addTask(
      title: 'Extra task',
      scheduledDateKey: dayKey,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject(customNow: lateEvening));
    await tester.pumpAndSettle();

    expect(find.text('Sleep · 11:00 PM'), findsOneWidget);

    await tester.tap(find.text('Auto-fill'));
    await tester.pumpAndSettle();
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    final wrap = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Evening wrap');
    final extra = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Extra task');
    expect(wrap.scheduledStartMinutes, 22 * 60 + 15);
    expect(extra.scheduledStartMinutes, isNull); // stopped at 11:00 PM sleep time

    // Manually placing Extra task at 11 PM prompts sleep override sheet and succeeds on Schedule anyway
    await tester.tap(find.text('Extra task'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('11 PM'));
    await tester.pumpAndSettle();
    final sleepRect = tester.getRect(find.text('11 PM'));
    await tester.tapAt(Offset(sleepRect.right + 80, sleepRect.center.dy + 12));
    await tester.pumpAndSettle();

    expect(find.text('Schedule during sleep time?'), findsOneWidget);
    await tester.tap(find.text('Schedule anyway'));
    await tester.pumpAndSettle();

    final extraUpdated = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Extra task');
    expect(extraUpdated.scheduledStartMinutes, 23 * 60);
  });

  testWidgets('Plan Tomorrow shows Wake & Sleep boundaries, anchors Auto-fill at wake time, and allows morning sleep override', (tester) async {
    await settingsRepo.updateSettings('u1', {'earlyEndedDayKey': '2026-12-17'});
    const tomorrowKey = '2026-12-18';
    await tasksCubit.addTask(
      title: 'Morning routine',
      scheduledDateKey: tomorrowKey,
      estimatedMinutes: 30,
    );
    await tasksCubit.addTask(
      title: 'Early flight check-in',
      scheduledDateKey: tomorrowKey,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text("Tomorrow's Plan"), findsOneWidget);
    expect(find.text('Wake · 7:00 AM'), findsOneWidget);
    expect(find.text('Sleep · 11:00 PM'), findsOneWidget);

    // Manually place Early flight check-in into 5 AM morning sleep -> prompts override
    await tester.tap(find.text('Early flight check-in'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('5 AM'));
    await tester.pumpAndSettle();
    final earlyRect = tester.getRect(find.text('5 AM'));
    await tester.tapAt(Offset(earlyRect.right + 80, earlyRect.top + 16));
    await tester.pumpAndSettle();

    expect(find.text('Schedule during sleep time?'), findsOneWidget);
    expect(find.textContaining('11:00 PM – 7:00 AM'), findsOneWidget);
    await tester.tap(find.text('Schedule anyway'));
    await tester.pumpAndSettle();

    final early = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Early flight check-in');
    expect(early.scheduledStartMinutes, 5 * 60);

    // Auto-fill schedules remaining task at 7:00 AM (wakeTimeMinutes)
    await tester.tap(find.text('Auto-fill'));
    await tester.pumpAndSettle();
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    final morning = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Morning routine');
    expect(morning.scheduledStartMinutes, 7 * 60);
  });

  testWidgets('TaskScheduleSheet offers 1-tap Shift later on conflict and toggles notify', (tester) async {
    final futureDay = DateTime(2026, 12, 18);
    const futureDayKey = '2026-12-18';
    await settingsRepo.updateSettings('u1', {'earlyEndedDayKey': '2026-12-17'});

    await tasksCubit.addTask(
      title: 'Block A',
      scheduledDateKey: futureDayKey,
      scheduledStartMinutes: 14 * 60,
      estimatedMinutes: 30,
    );
    await tasksCubit.addTask(
      title: 'Block B',
      scheduledDateKey: futureDayKey,
      scheduledStartMinutes: 14 * 60 + 30,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Block A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block A'));
    await tester.pumpAndSettle();

    // Extend Block A to 1h -> conflicts with Block B and shows Shift later (+30m) + disables Save Schedule
    await tester.tap(find.text('1h'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Overlaps with "Block B"'), findsOneWidget);
    expect(find.text('Shift later (+30m)'), findsOneWidget);

    await tester.ensureVisible(find.text('Notify me at start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notify me at start'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Shift later (+30m)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shift later (+30m)'));
    await tester.pumpAndSettle();

    final blockA = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Block A');
    final blockB = tasksCubit.state.tasks.firstWhere((t) => t.title == 'Block B');
    expect(blockA.estimatedMinutes, 60);
    expect(blockA.reminderAt, DateTime(futureDay.year, futureDay.month, futureDay.day, 14, 0));
    expect(blockB.scheduledStartMinutes, 15 * 60);
    expect(notifications.scheduledIds, contains(blockA.id));
  });

  testWidgets('renders cleanly at narrow 360px width without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tasksCubit.addTask(
      title: 'Quick sync',
      scheduledDateKey: dayKey,
      scheduledStartMinutes: 14 * 60,
      estimatedMinutes: 15,
    );
    await tasksCubit.addTask(
      title: 'Backlog item',
      scheduledDateKey: dayKey,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Quick sync'), findsOneWidget);
  });

  testWidgets('adding or placing a task on a future time slot defaults exact-time notification ON', (tester) async {
    await settingsRepo.updateSettings('u1', {'earlyEndedDayKey': '2026-12-17'});
    const tomorrowKey = '2026-12-18';
    await tasksCubit.addTask(
      title: 'Deep focus block',
      scheduledDateKey: tomorrowKey,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    // Tap unscheduled task and place on 10 AM slot -> reminderAt set to 10:00 AM
    await tester.tap(find.text('Deep focus block'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('10 AM'));
    await tester.pumpAndSettle();
    final tenAmRect = tester.getRect(find.text('10 AM'));
    await tester.tapAt(Offset(tenAmRect.right + 80, tenAmRect.top + 16));
    await tester.pumpAndSettle();

    final placed = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Deep focus block',
    );
    expect(placed.scheduledStartMinutes, 10 * 60);
    expect(placed.reminderAt, DateTime(2026, 12, 18, 10, 0));
    expect(notifications.scheduledIds, contains(placed.id));

    // Tap empty 11 AM slot -> quick-pick sheet defaults Notify me ON -> Add & Schedule notifies at 11:00 AM
    await tester.ensureVisible(find.text('11 AM'));
    await tester.pumpAndSettle();
    final elevenAmRect = tester.getRect(find.text('11 AM'));
    await tester.tapAt(Offset(elevenAmRect.right + 80, elevenAmRect.top + 16));
    await tester.pumpAndSettle();

    expect(find.text('Notify me at 11:00 AM'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Call mentor');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add & Schedule'));
    await tester.tap(find.text('Add & Schedule'));
    await tester.pumpAndSettle();

    final created = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Call mentor',
    );
    expect(created.scheduledStartMinutes, 11 * 60);
    expect(created.reminderAt, DateTime(2026, 12, 18, 11, 0));
    expect(notifications.scheduledIds, contains(created.id));
  });

  testWidgets('quick-pick sheet respects disabled scheduledTaskNotificationsEnabled in Settings', (tester) async {
    await settingsRepo.updateSettings('u1', {'earlyEndedDayKey': '2026-12-17'});
    await tester.runAsync(() async {
      await settingsCubit.toggleScheduledTaskNotifications(false);
      await tasksCubit.syncNotificationPreferences(settingsCubit.state.settings);
    });

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('11 AM'));
    await tester.pumpAndSettle();
    final elevenAmRect = tester.getRect(find.text('11 AM'));
    await tester.tapAt(Offset(elevenAmRect.right + 80, elevenAmRect.top + 16));
    await tester.pumpAndSettle();

    expect(
      find.text('Scheduled task alerts are off in Settings'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Quiet block');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add & Schedule'));
    await tester.tap(find.text('Add & Schedule'));
    await tester.pumpAndSettle();

    final created = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Quiet block',
    );
    expect(created.scheduledStartMinutes, 11 * 60);
    expect(created.reminderAt, isNull);
    expect(notifications.scheduledIds, isNot(contains(created.id)));
  });

  testWidgets('surfaces overdue scheduled tasks in Earlier today, bottom tray, slot quick-pick, Reschedule sheet, and Auto-fill undo', (tester) async {
    // fixedNow is 2026-12-17 13:20 (1:20 PM)
    await tasksCubit.addTask(
      title: 'Missed morning sync',
      scheduledDateKey: dayKey,
      scheduledStartMinutes: 10 * 60,
      estimatedMinutes: 30,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    // Collapsed Earlier today pill flags 1 overdue task & bottom tray surfaces it
    expect(find.textContaining('1 overdue'), findsOneWidget);
    expect(find.text('OVERDUE · 1'), findsOneWidget);
    expect(find.text('Missed morning sync'), findsOneWidget);

    // Selecting overdue task in tray prompts to reschedule; tapping 2 PM reschedules it
    await tester.tap(find.text('Missed morning sync'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tap a slot to reschedule "Missed morning sync"'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('2 PM'));
    await tester.pumpAndSettle();
    final twoPmRect = tester.getRect(find.text('2 PM'));
    await tester.tapAt(Offset(twoPmRect.right + 80, twoPmRect.top + 16));
    await tester.pumpAndSettle();

    var task = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Missed morning sync',
    );
    expect(task.scheduledStartMinutes, 14 * 60);
    expect(find.text('ALL SCHEDULED ✓'), findsOneWidget);

    // Move it back to 10 AM and test Auto-fill + Undo restoring prior start time
    await tasksCubit.scheduleTaskBlock(
      task,
      dayKey: dayKey,
      startMinutes: 10 * 60,
      notifyAtStart: false,
      dayEndHour: 3,
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(
      tasksCubit.state.tasks
          .firstWhere((t) => t.title == 'Missed morning sync')
          .scheduledStartMinutes,
      10 * 60,
    );

    await tester.tap(find.text('Auto-fill'));
    await tester.pumpAndSettle();
    task = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Missed morning sync',
    );
    expect(task.scheduledStartMinutes, 13 * 60 + 30);

    await tester.tap(find.text('Undo'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    task = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Missed morning sync',
    );
    expect(task.scheduledStartMinutes, 10 * 60);
    scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Tapping empty 3 PM slot lists it under OVERDUE TASKS in quick-pick sheet
    final threePmFinder = find.text('3 PM');
    await tester.ensureVisible(threePmFinder);
    await tester.pumpAndSettle();
    final threePmRect = tester.getRect(threePmFinder);
    await tester.tapAt(Offset(threePmRect.right + 80, threePmRect.center.dy + 12));
    await tester.pumpAndSettle();
    expect(find.text('Schedule for 3:00 PM'), findsOneWidget);
    expect(find.text('OVERDUE TASKS'), findsOneWidget);
    expect(find.text('Missed 10:00 AM'), findsOneWidget);
    Navigator.of(tester.element(find.text('OVERDUE TASKS'))).pop();
    await tester.pumpAndSettle();

    // Expanding earlier hours shows Overdue badge on the block and tapping opens Reschedule Task
    await tester.ensureVisible(find.textContaining('Earlier today'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Earlier today'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Reschedule'));
    await tester.pumpAndSettle();
    expect(find.text('Overdue'), findsOneWidget);
    await tester.tap(find.byTooltip('Reschedule'));
    await tester.pumpAndSettle();
    expect(find.text('Reschedule Task'), findsWidgets);
    await tester.tap(find.text('Reschedule Task').last);
    await tester.pumpAndSettle();

    task = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Missed morning sync',
    );
    expect(task.scheduledStartMinutes, 13 * 60 + 30);
  });
}
