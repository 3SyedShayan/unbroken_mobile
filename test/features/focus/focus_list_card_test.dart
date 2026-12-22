import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  @override
  Stream<List<Map<String, dynamic>>> observeFocus(
    String uid, {
    String? windowStartKey,
  }) {
    return Stream.value(savedData.values.toList());
  }

  @override
  Future<void> upsertFocus(
    String uid,
    String logicalDayKey,
    Map<String, dynamic> focusData,
  ) async {
    savedData[logicalDayKey] = Map<String, dynamic>.from(focusData);
  }

  @override
  Future<void> deleteFocus(String uid, String logicalDayKey) async {
    savedData.remove(logicalDayKey);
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

  @override
  Future<void> deleteTask(String uid, String taskId) async {
    docs.removeWhere((d) => d['id'] == taskId);
    _ctrl.add(List<Map<String, dynamic>>.from(docs));
  }

  void dispose() => _ctrl.close();
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const settings = DaySettings(dayEndHour: 3, streakSounds: false);
  final now = DateTime(2026, 11, 18, 12, 0);
  final today = DateTime(2026, 11, 18);
  const todayKey = '2026-11-18';

  late _MockFocusRepo focusRepo;
  late _MockTasksRepo tasksRepo;
  late FocusCubit focusCubit;
  late TasksCubit tasksCubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    focusRepo = _MockFocusRepo();
    tasksRepo = _MockTasksRepo();
    focusCubit = FocusCubit(repo: focusRepo)..startObserving('test_uid');
    tasksCubit = TasksCubit(
      repo: tasksRepo,
      notifications: _FakeNotifications(),
      textDebounceDuration: const Duration(milliseconds: 20),
    )..startObserving('test_uid');
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() async {
    await tasksCubit.close();
    await focusCubit.close();
    tasksRepo.dispose();
  });

  Widget buildSubject({
    List<UpcomingTask> upcomingTasks = const [],
    ValueChanged<UpcomingTask>? onPickUpcomingTask,
    ValueChanged<UpcomingTask>? onSendTaskToTasks,
    ValueChanged<UpcomingTask>? onTaskDeleted,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MultiBlocProvider(
            providers: [
              BlocProvider<FocusCubit>.value(value: focusCubit),
              BlocProvider<TasksCubit>.value(value: tasksCubit),
            ],
            child: FocusListCard(
              today: today,
              now: now,
              settings: settings,
              upcomingTasks: upcomingTasks,
              onPickUpcomingTask: onPickUpcomingTask,
              onSendTaskToTasks: onSendTaskToTasks,
              onTaskDeleted: onTaskDeleted,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders all incomplete tasks directly without a 3-task cutoff', (tester) async {
    for (var i = 1; i <= 5; i++) {
      await tasksCubit.addTask(title: 'Task $i', scheduledDateKey: todayKey);
    }

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    for (var i = 1; i <= 5; i++) {
      expect(find.text('Task $i'), findsOneWidget);
    }
    expect(find.textContaining('more task'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('adding 4th task displays it immediately and creates UpcomingTask for today', (tester) async {
    await tasksCubit.addTask(title: 'Task 1', scheduledDateKey: todayKey);
    await tasksCubit.addTask(title: 'Task 2', scheduledDateKey: todayKey);
    await tasksCubit.addTask(title: 'Task 3', scheduledDateKey: todayKey);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    final addField = find.widgetWithText(TextField, 'Add a task…');
    await tester.enterText(addField, 'Task 4 Direct');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Task 4 Direct'), findsOneWidget);
    final created = tasksCubit.state.tasks.firstWhere(
      (t) => t.title == 'Task 4 Direct',
    );
    expect(created.scheduledDateKey, todayKey);
  });

  testWidgets('allows more than 10 tasks and keeps add field visible', (tester) async {
    for (var i = 1; i <= 11; i++) {
      await tasksCubit.addTask(title: 'Task $i', scheduledDateKey: todayKey);
    }

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Maximum 10 tasks reached for today'), findsNothing);
    expect(find.text('Add a task…'), findsOneWidget);
    expect(find.text('Task 11'), findsOneWidget);
  });

  testWidgets('checkbox toggle collapses completed task under Completed (1) and expands on tap', (tester) async {
    await tasksCubit.addTask(title: 'First Task', scheduledDateKey: todayKey);
    await tasksCubit.addTask(title: 'Second Task', scheduledDateKey: todayKey);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Completed (1)'), findsNothing);

    final checkboxFinder = find.byType(AnimatedContainer).first;
    await tester.tap(checkboxFinder);
    await tester.pumpAndSettle();

    final ordered = tasksCubit.state.tasksForDay(todayKey);
    expect(ordered.map((t) => t.title).toList(), ['Second Task', 'First Task']);
    expect(ordered.last.isCompleted, isTrue);

    expect(find.text('Completed (1)'), findsOneWidget);
    expect(find.text('Second Task'), findsOneWidget);

    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('First Task'), findsOneWidget);
  });

  testWidgets('typing in add field suggests matching upcoming tasks and picks on tap', (tester) async {
    UpcomingTask? picked;
    final t1 = await tasksCubit.addTask(
      title: 'Call dentist',
      scheduledDateKey: '2026-11-19',
    );
    await tasksCubit.addTask(
      title: 'Buy groceries',
      scheduledDateKey: '2026-11-20',
    );

    await tester.pumpWidget(
      buildSubject(
        upcomingTasks: tasksCubit.state.activeTasks,
        onPickUpcomingTask: (task) {
          picked = task;
          tasksCubit.moveToDay(task, todayKey);
        },
      ),
    );
    await tester.pumpAndSettle();

    final addField = find.widgetWithText(TextField, 'Add a task…');
    await tester.enterText(addField, 'dent');
    await tester.pumpAndSettle();

    expect(find.text('Call dentist · Tomorrow'), findsOneWidget);
    expect(find.textContaining('Buy groceries'), findsNothing);

    await tester.tap(find.text('Call dentist · Tomorrow'));
    await tester.pumpAndSettle();

    expect(picked?.id, t1!.id);
    expect(tasksCubit.state.tasksForDay(todayKey).single.id, t1.id);
  });

  testWidgets('shows inline clock icon and formatted estimate on tasks', (tester) async {
    await tasksCubit.addTask(
      title: 'Design review',
      estimatedMinutes: 30,
      scheduledDateKey: todayKey,
    );
    await tasksCubit.addTask(
      title: 'Deep coding',
      estimatedMinutes: 90,
      scheduledDateKey: todayKey,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('30m'), findsOneWidget);
    expect(find.text('1h 30m'), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsNWidgets(2));
  });

  testWidgets('tapping task opens TaskDetailSheet to update title, estimate, and save', (tester) async {
    await tasksCubit.addTask(title: 'Write docs', scheduledDateKey: todayKey);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Write docs'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Task'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Write docs'),
      'Write updated docs',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set estimated time'));
    await tester.pumpAndSettle();
    expect(find.text('Estimated Time'), findsOneWidget);
    await tester.tap(find.text('45m'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    final updated = tasksCubit.state.tasksForDay(todayKey).first;
    expect(updated.title, 'Write updated docs');
    expect(updated.estimatedMinutes, 45);
    expect(find.text('Write updated docs'), findsOneWidget);
    expect(find.text('45m'), findsOneWidget);
  });

  testWidgets('adding a task with preselected estimate persists it and resets draft', (tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.schedule_rounded), findsNothing);

    final addField = find.widgetWithText(TextField, 'Add a task…');
    await tester.tap(addField);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.schedule_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1h'));
    await tester.pumpAndSettle();

    expect(find.text('1h'), findsOneWidget);

    await tester.enterText(addField, 'Prepare demo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final items = tasksCubit.state.tasksForDay(todayKey);
    expect(items.length, 1);
    expect(items.first.title, 'Prepare demo');
    expect(items.first.estimatedMinutes, 60);
    expect(find.text('1h'), findsOneWidget);
  });

  testWidgets('swiping left deletes task and invokes onTaskDeleted', (tester) async {
    await tasksCubit.addTask(title: 'Swipe me', scheduledDateKey: todayKey);
    String? deletedText;

    await tester.pumpWidget(
      buildSubject(
        onTaskDeleted: (task) {
          deletedText = task.title;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Swipe me'), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(find.text('Swipe me'), findsNothing);
    expect(tasksCubit.state.tasksForDay(todayKey), isEmpty);
    expect(deletedText, 'Swipe me');
  });

  testWidgets('shows Move to Later action in TaskDetailSheet only for incomplete tasks', (tester) async {
    await tasksCubit.addTask(title: 'Incomplete task', scheduledDateKey: todayKey);
    final completed = await tasksCubit.addTask(
      title: 'Completed task',
      scheduledDateKey: todayKey,
    );
    await tasksCubit.toggleTask(completed!);

    String? sentText;

    await tester.pumpWidget(
      buildSubject(
        onSendTaskToTasks: (task) {
          sentText = task.title;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Expand Completed section and verify Move to Later is hidden for completed tasks
    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed task'));
    await tester.pumpAndSettle();
    expect(find.text('Move to Later'), findsNothing);
    Navigator.of(tester.element(find.text('Edit Task'))).pop();
    await tester.pumpAndSettle();

    // Open Incomplete task and trigger Move to Later
    await tester.tap(find.text('Incomplete task'));
    await tester.pumpAndSettle();
    expect(find.text('Move to Later'), findsOneWidget);

    await tester.tap(find.text('Move to Later'));
    await tester.pumpAndSettle();
    expect(sentText, 'Incomplete task');
  });

  testWidgets('shows Overdue pill and Reschedule action only for passed unchecked scheduled tasks', (tester) async {
    // Test clock `now` is 12:00 PM
    await tasksCubit.addTask(
      title: 'Missed standup',
      scheduledDateKey: todayKey,
      scheduledStartMinutes: 10 * 60,
      estimatedMinutes: 30,
    );
    await tasksCubit.addTask(
      title: 'Future call',
      scheduledDateKey: todayKey,
      scheduledStartMinutes: 15 * 60,
      estimatedMinutes: 30,
    );
    final doneEarly = await tasksCubit.addTask(
      title: 'Done early',
      scheduledDateKey: todayKey,
      scheduledStartMinutes: 9 * 60,
      estimatedMinutes: 30,
    );
    await tasksCubit.toggleTask(doneEarly!);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Overdue'), findsOneWidget);
    expect(find.byTooltip('Reschedule overdue task'), findsOneWidget);
  });
}
