import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/repositories/active_task_repo.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/active_task/views/alarm/task_alarm.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/active_task_banner.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/start_doing_sheet.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/focus_list_card.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _FakeActiveTaskRepo extends ActiveTaskRepo {
  _FakeActiveTaskRepo() : super.test();
  Map<String, dynamic>? saved;

  @override
  Future<Map<String, dynamic>?> loadSession() async => saved;

  @override
  Future<void> saveSession(Map<String, dynamic> data) async => saved = data;

  @override
  Future<void> clearSession() async => saved = null;
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

class _FakeFocusRepo extends FocusRepo {
  _FakeFocusRepo() : super.test();
  final Map<String, Map<String, dynamic>> data = {};

  @override
  Stream<List<Map<String, dynamic>>> observeFocus(
    String uid, {
    String? windowStartKey,
  }) => Stream.value(data.values.toList());

  @override
  Future<void> upsertFocus(
    String uid,
    String logicalDayKey,
    Map<String, dynamic> focusData,
  ) async {
    data[logicalDayKey] = Map<String, dynamic>.from(focusData);
  }
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();
  final Map<String, Map<String, dynamic>> data = {};

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) =>
      Stream.value(data.values.toList());

  @override
  Future<void> upsertTask(
    String uid,
    Map<String, dynamic> taskData, {
    bool isUpdate = false,
  }) async {
    data[taskData['id'] as String] = Map<String, dynamic>.from(taskData);
  }
}

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo() : super.test();

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) =>
      const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'StartDoingSheet toggles Notification/Alarm options when a timer is picked',
    (tester) async {
      StartDoingSelection? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showStartDoingSheet(
                    context,
                    taskTitle: 'Write quarterly update',
                    currentlyDoingTitle: 'Previous task',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Switch warning visible because another task is active
      expect(find.textContaining('Previous task'), findsOneWidget);
      // Defaults to "No timer" so completion alert options are hidden
      expect(find.text('WHEN THE TIMER COMPLETES'), findsNothing);

      // Select 30m preset -> completion options appear
      await tester.tap(find.text('30m'));
      await tester.pumpAndSettle();
      expect(find.text('WHEN THE TIMER COMPLETES'), findsOneWidget);
      expect(find.text('Notification'), findsOneWidget);
      expect(find.text('Alarm'), findsOneWidget);

      // Switch completion mode to Alarm and start
      await tester.ensureVisible(find.text('Alarm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alarm'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Start Doing · 30m'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Doing · 30m'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.durationMinutes, 30);
      expect(result!.completionAlert, TimerCompletionAlert.alarm);
    },
  );

  testWidgets(
    'ActiveTaskBanner displays active session, pauses/resumes, and triggers Done',
    (tester) async {
      final now = DateTime(2026, 12, 3, 15, 0, 0);
      final cubit = ActiveTaskCubit(
        repo: _FakeActiveTaskRepo(),
        notifications: _FakeNotifications(),
        clock: () => now,
        enableTicker: false,
      );
      var doneTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<ActiveTaskCubit>.value(
            value: cubit,
            child: Scaffold(
              body: ActiveTaskBanner(
                onTapBanner: () {},
                onMarkDone: () => doneTapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('NOW DOING'), findsNothing);

      await cubit.startTask(
        taskId: 't1',
        taskTitle: 'Design onboarding',
        dayKey: '2026-12-03',
        durationMinutes: 25,
        completionAlert: TimerCompletionAlert.alarm,
      );
      await tester.pumpAndSettle();

      expect(find.text('NOW DOING'), findsOneWidget);
      expect(find.text('Design onboarding'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);

      // Pause from banner
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect(find.text('PAUSED'), findsOneWidget);

      // Mark done from banner
      await tester.tap(find.byTooltip('Mark task done'));
      await tester.pumpAndSettle();
      expect(doneTapped, isTrue);

      await cubit.close();
    },
  );

  testWidgets(
    'FocusListCard shows Doing subtitle on active task and expands Start action on tap',
    (tester) async {
      const settings = DaySettings(dayEndHour: 3);
      final now = DateTime(2026, 12, 3, 12, 0);
      final today = DateTime(2026, 12, 3);

      final focusRepo = _FakeFocusRepo();
      final focusCubit = FocusCubit(repo: focusRepo)..startObserving('u1');
      final tasksCubit = TasksCubit(
        repo: _FakeTasksRepo(),
        notifications: _FakeNotifications(),
      )..startObserving('u1');
      await tasksCubit.addTask(title: 'Task A', scheduledDateKey: '2026-12-03');
      await tasksCubit.addTask(title: 'Task B', scheduledDateKey: '2026-12-03');

      final items = tasksCubit.state.tasksForDay('2026-12-03');
      UpcomingTask? startedItem;
      var tappedActive = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<FocusCubit>.value(value: focusCubit),
                BlocProvider<TasksCubit>.value(value: tasksCubit),
              ],
              child: FocusListCard(
                today: today,
                now: now,
                settings: settings,
                activeTaskId: items[0].id,
                onStartDoing: (item) => startedItem = item,
                onTapActiveTask: () => tappedActive = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Task A shows Doing subtitle + Active pill; idle Task B exposes 1-tap Start doing icon
      expect(find.text('Doing'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.byTooltip('Start doing'), findsOneWidget);

      // Tapping active Task A invokes onTapActiveTask
      await tester.tap(find.text('Task A'));
      await tester.pump();
      expect(tappedActive, isTrue);

      // Tapping idle Task B's Start doing play icon invokes onStartDoing directly
      await tester.tap(find.byTooltip('Start doing'));
      await tester.pump();
      expect(startedItem?.title, 'Task B');

      await tasksCubit.close();
      await focusCubit.close();
    },
  );

  testWidgets(
    'TaskAlarmScreen completes task and stops alarm when Mark Task Done is tapped',
    (tester) async {
      final now = DateTime(2026, 12, 3, 16, 0);
      final tasksCubit = TasksCubit(
        repo: _FakeTasksRepo(),
        notifications: _FakeNotifications(),
      )..startObserving('u1');
      await tasksCubit.addTask(
        title: 'Finish proposal',
        scheduledDateKey: '2026-12-03',
      );
      final task = tasksCubit.state.tasksForDay('2026-12-03').single;

      final settingsCubit = SettingsCubit(repo: _FakeSettingsRepo());
      final activeCubit = ActiveTaskCubit(
        repo: _FakeActiveTaskRepo(),
        notifications: _FakeNotifications(),
        clock: () => now,
        enableTicker: false,
      );
      await activeCubit.startTask(
        taskId: task.id,
        taskTitle: task.title,
        dayKey: '2026-12-03',
        durationMinutes: 10,
        completionAlert: TimerCompletionAlert.alarm,
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<TasksCubit>.value(value: tasksCubit),
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<ActiveTaskCubit>.value(value: activeCubit),
          ],
          child: const MaterialApp(home: TaskAlarmScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Finish proposal'), findsOneWidget);
      expect(find.text('Mark Task Done'), findsOneWidget);
      expect(find.text('Snooze +5 min'), findsOneWidget);
      expect(find.text('Stop Alarm'), findsOneWidget);

      await tester.tap(find.text('Mark Task Done'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(activeCubit.state.session, isNull);
      expect(
        tasksCubit.state.tasksForDay('2026-12-03').single.isCompleted,
        isTrue,
      );

      await activeCubit.close();
      await tasksCubit.close();
      await settingsCubit.close();
    },
  );
}
