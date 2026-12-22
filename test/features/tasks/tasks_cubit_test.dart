import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/core/lifecycle/sign_out_cleanup_registry.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/domain/unfinished_tasks_action.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/cache/cache_service.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();

  final List<Map<String, dynamic>> docs = [];
  List<String> savedCategoriesStore = [];
  final _ctrl = StreamController<List<Map<String, dynamic>>>.broadcast();
  bool shouldThrowOnUpsert = false;

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) {
    scheduleMicrotask(() => _ctrl.add(List<Map<String, dynamic>>.from(docs)));
    return _ctrl.stream;
  }

  void emitRaw(List<Map<String, dynamic>> raw) {
    docs
      ..clear()
      ..addAll(raw.map((e) => Map<String, dynamic>.from(e)));
    _ctrl.add(List<Map<String, dynamic>>.from(docs));
  }

  @override
  Future<void> upsertTask(
    String uid,
    Map<String, dynamic> taskData, {
    bool isUpdate = false,
  }) async {
    if (shouldThrowOnUpsert) {
      throw Exception('Simulated network error');
    }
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

  @override
  Future<void> deleteTasks(String uid, List<String> taskIds) async {
    final set = taskIds.toSet();
    docs.removeWhere((d) => set.contains(d['id']));
    _ctrl.add(List<Map<String, dynamic>>.from(docs));
  }

  @override
  Future<List<String>> loadSavedCategories() async =>
      List<String>.from(savedCategoriesStore);

  @override
  Future<void> saveCategories(List<String> categories) async {
    savedCategoriesStore = List<String>.from(categories);
  }

  @override
  Future<void> clearSavedCategories() async {
    savedCategoriesStore.clear();
  }

  void dispose() => _ctrl.close();
}

class _FakeNotificationService extends LocalNotificationService {
  _FakeNotificationService() : super.test();

  final List<String> scheduledIds = [];
  final List<String?> scheduledBodies = [];
  final List<String> cancelledIds = [];

  @override
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime scheduledAt,
    String? notes,
    String? customBody,
  }) async {
    scheduledIds.add(taskId);
    scheduledBodies.add(customBody);
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    cancelledIds.add(taskId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeTasksRepo repo;
  late _FakeNotificationService notifications;
  late TasksCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = _FakeTasksRepo();
    notifications = _FakeNotificationService();
    cubit = TasksCubit(
      repo: repo,
      notifications: notifications,
      cacheService: CacheService.ins,
      textDebounceDuration: const Duration(milliseconds: 20),
    );
    cubit.startObserving('user@example.com');
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() async {
    await cubit.close();
    repo.dispose();
  });

  test('addTask persists optimistically with unique ID and schedules future reminder', () async {
    final futureTime = DateTime.now().add(const Duration(days: 2));
    await cubit.addTask(
      title: 'Renew passport',
      notes: 'Bring old passport',
      scheduledDateKey: '2026-12-10',
      reminderAt: futureTime,
    );

    expect(cubit.state.tasks.length, 1);
    final task = cubit.state.tasks.single;
    expect(task.id, startsWith('t_'));
    expect(task.title, 'Renew passport');
    expect(task.notes, 'Bring old passport');
    expect(task.scheduledDateKey, '2026-12-10');
    expect(repo.docs.length, 1);
    expect(notifications.scheduledIds, contains(task.id));
  });

  test('addTask rolls back state when repository throws', () async {
    repo.shouldThrowOnUpsert = true;

    await cubit.addTask(title: 'Will fail');

    expect(cubit.state.tasks, isEmpty);
    expect(cubit.state.action.isFailed, isTrue);
  });

  test('toggleTask marks completed and cancels pending reminder', () async {
    final futureTime = DateTime.now().add(const Duration(days: 1));
    await cubit.addTask(
      title: 'Send invoice',
      scheduledDateKey: '2026-12-05',
      reminderAt: futureTime,
    );
    final task = cubit.state.tasks.single;

    await cubit.toggleTask(task);

    expect(cubit.state.tasks.single.isCompleted, isTrue);
    expect(cubit.state.tasks.single.completedAt, isNotNull);
    expect(notifications.cancelledIds, contains(task.id));
  });

  test('tasksForDay puts completed tasks at bottom and completedTasksExcludingDay excludes today', () async {
    final t1 = await cubit.addTask(title: 'First', scheduledDateKey: '2026-12-14');
    await cubit.addTask(title: 'Second', scheduledDateKey: '2026-12-14');
    final tOther = await cubit.addTask(title: 'Old done', scheduledDateKey: '2026-12-10');

    await cubit.toggleTask(t1!);
    await cubit.toggleTask(tOther!);

    final todayList = cubit.state.tasksForDay('2026-12-14');
    expect(todayList.map((t) => t.title).toList(), ['Second', 'First']);

    final outsideCompleted = cubit.state.completedTasksExcludingDay('2026-12-14');
    expect(outsideCompleted.map((t) => t.id).toList(), [tOther.id]);

    // clearCompleted with excludeDayKey keeps today's completed task intact
    await cubit.clearCompleted(excludeDayKey: '2026-12-14');
    expect(cubit.state.tasks.any((t) => t.id == tOther.id), isFalse);
    expect(cubit.state.tasks.any((t) => t.id == t1.id), isTrue);
  });

  test('moveToDay and unscheduleFromToday move task in-place without duplication', () async {
    final task = await cubit.addTask(
      title: 'Call plumber',
      scheduledDateKey: '2026-12-15',
      estimatedMinutes: 30,
    );

    await cubit.moveToDay(task!, '2026-12-14');
    expect(cubit.state.tasks.length, 1);
    expect(cubit.state.tasks.single.id, task.id);
    expect(cubit.state.tasks.single.scheduledDateKey, '2026-12-14');

    await cubit.unscheduleFromToday(cubit.state.tasks.single);
    expect(cubit.state.tasks.length, 1);
    expect(cubit.state.tasks.single.id, task.id);
    expect(cubit.state.tasks.single.scheduledDateKey, isNull);
    expect(cubit.state.tasks.single.estimatedMinutes, 30);
  });

  test('observeTasks deduplicates duplicate IDs from stream', () async {
    repo.emitRaw([
      {'id': 'dup_1', 'title': 'First version', 'isCompleted': false},
      {'id': 'dup_1', 'title': 'Latest version', 'isCompleted': false},
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.tasks.length, 1);
    expect(cubit.state.tasks.single.title, 'Latest version');
  });

  test('deleteTask and restoreTask support undo cleanly', () async {
    await cubit.addTask(title: 'Book flights');
    final task = cubit.state.tasks.single;

    await cubit.deleteTask(task.id);
    expect(cubit.state.tasks, isEmpty);

    await cubit.restoreTask(task);
    expect(cubit.state.tasks.length, 1);
    expect(cubit.state.tasks.single.title, 'Book flights');
  });

  test('sign-out cleanup resets state and cancels scheduled reminders', () async {
    final futureTime = DateTime.now().add(const Duration(days: 1));
    await cubit.addTask(
      title: 'Reminder task',
      reminderAt: futureTime,
    );
    final taskId = cubit.state.tasks.single.id;

    await SignOutCleanupRegistry.ins.runAll();

    expect(cubit.state.tasks, isEmpty);
    expect(notifications.cancelledIds, contains(taskId));
  });

  test('rememberCategory and addTask persist user-created categories without presets', () async {
    expect(cubit.state.availableCategories, isEmpty);

    await cubit.addTask(title: 'Draft report', category: 'Client');
    expect(cubit.state.tasks.single.category, 'Client');
    expect(cubit.state.availableCategories, ['Client']);
    expect(repo.savedCategoriesStore, ['Client']);

    await cubit.rememberCategory('  Design  ');
    expect(cubit.state.availableCategories, ['Client', 'Design']);
  });

  test('applyDailyRollover snapshots yesterday before moving unfinished tasks in-place', () async {
    const settings = DaySettings(
      dayEndHour: 3,
      unfinishedTasksAction: UnfinishedTasksAction.sendToTasks,
    );
    final tDone = await cubit.addTask(title: 'Done yesterday', scheduledDateKey: '2026-12-13');
    await cubit.toggleTask(tDone!);
    final tTodo = await cubit.addTask(
      title: 'Carry to old',
      scheduledDateKey: '2026-12-13',
      estimatedMinutes: 25,
    );
    final tTomorrow = await cubit.addTask(
      title: 'Already for today',
      scheduledDateKey: '2026-12-14',
    );

    String? snapDayKey;
    List<UpcomingTask>? snapTasks;

    await cubit.applyDailyRollover(
      asOf: DateTime(2026, 12, 14, 12, 0),
      settings: settings,
      onSnapshotDayBeforeRollover: (fromDayKey, dayTasks) async {
        snapDayKey = fromDayKey;
        snapTasks = dayTasks;
      },
    );

    expect(snapDayKey, '2026-12-13');
    expect(snapTasks?.length, 2);
    expect(cubit.state.tasks.length, 3);

    final rolledOld = cubit.state.tasks.firstWhere((t) => t.id == tTodo!.id);
    expect(rolledOld.scheduledDateKey, isNull);
    expect(rolledOld.rolledFromDayKey, '2026-12-13');
    expect(rolledOld.estimatedMinutes, 25);

    final todayTask = cubit.state.tasks.firstWhere((t) => t.id == tTomorrow!.id);
    expect(todayTask.scheduledDateKey, '2026-12-14');
  });

  test('migrateLegacyFocusTasks imports unlinked legacy focus items idempotently', () async {
    final linked = await cubit.addTask(title: 'Existing linked');
    final legacyPushed = await cubit.addTask(title: 'Legacy pushed');
    // Simulate legacy pushedToDayKey stored in Firestore
    await repo.upsertTask(
      'user@example.com',
      legacyPushed!.copyWith(pushedToDayKey: '2026-12-14').toJson(),
      isUpdate: true,
    );
    await Future<void>.delayed(Duration.zero);

    final focusList = [
      DailyFocus(
        logicalDayKey: '2026-12-14',
        slots: {
          '0': FocusItem(
            id: 's0',
            text: 'Existing linked',
            done: true,
            sourceTaskId: linked!.id,
          ),
          '1': const FocusItem(
            id: 's1',
            text: 'Legacy adhoc task',
            done: false,
            estimatedMinutes: 15,
          ),
        },
      ),
    ];

    await cubit.migrateLegacyFocusTasks(
      focusList: focusList,
      targetDayKeys: const ['2026-12-14'],
    );
    // Run again to prove idempotency
    await cubit.migrateLegacyFocusTasks(
      focusList: focusList,
      targetDayKeys: const ['2026-12-14'],
    );

    expect(cubit.state.tasks.length, 3);
    final migratedLinked = cubit.state.tasks.firstWhere((t) => t.id == linked.id);
    expect(migratedLinked.scheduledDateKey, '2026-12-14');
    expect(migratedLinked.isCompleted, isTrue);

    final migratedPushed = cubit.state.tasks.firstWhere((t) => t.id == legacyPushed.id);
    expect(migratedPushed.scheduledDateKey, '2026-12-14');
    expect(migratedPushed.pushedToDayKey, isNull);

    final migratedAdhoc = cubit.state.tasks.firstWhere((t) => t.title == 'Legacy adhoc task');
    expect(migratedAdhoc.id, 'legacy_2026-12-14_s1');
    expect(migratedAdhoc.scheduledDateKey, '2026-12-14');
    expect(migratedAdhoc.estimatedMinutes, 15);
  });

  test('scheduleTaskBlock sets start time + optional notification and clearTaskSchedule resets it', () async {
    final futureDay = DateTime.now().add(const Duration(days: 2));
    final futureKey = DaySettings.dayKey(futureDay);

    final task = await cubit.addTask(
      title: 'Deep work',
      scheduledDateKey: futureKey,
      estimatedMinutes: 45,
    );

    await cubit.scheduleTaskBlock(
      task!,
      dayKey: futureKey,
      startMinutes: 14 * 60,
      estimatedMinutes: 45,
      notifyAtStart: true,
      dayEndHour: 3,
    );

    var updated = cubit.state.tasks.firstWhere((t) => t.id == task.id);
    expect(updated.scheduledStartMinutes, 14 * 60);
    expect(updated.reminderAt, DateTime(futureDay.year, futureDay.month, futureDay.day, 14, 0));
    expect(notifications.scheduledIds, contains(task.id));
    expect(notifications.scheduledBodies.last, 'Time to start · 45m block — tap to begin.');

    // Saving with notifyAtStart: false cancels the reminder while keeping start time
    await cubit.scheduleTaskBlock(
      updated,
      dayKey: futureKey,
      startMinutes: 15 * 60,
      estimatedMinutes: 45,
      notifyAtStart: false,
      dayEndHour: 3,
    );
    updated = cubit.state.tasks.firstWhere((t) => t.id == task.id);
    expect(updated.scheduledStartMinutes, 15 * 60);
    expect(updated.reminderAt, isNull);
    expect(notifications.cancelledIds, contains(task.id));

    await cubit.clearTaskSchedule(updated);
    updated = cubit.state.tasks.firstWhere((t) => t.id == task.id);
    expect(updated.scheduledStartMinutes, isNull);
    expect(updated.reminderAt, isNull);
  });

  test('tasksForDay sorts scheduled tasks chronologically before unscheduled tasks and clears schedule on unschedule', () async {
    const dayKey = '2026-12-17';
    final unscheduled = await cubit.addTask(
      title: 'Unscheduled',
      scheduledDateKey: dayKey,
    );
    final lateNight = await cubit.addTask(
      title: 'Late night wrap',
      scheduledDateKey: dayKey,
      scheduledStartMinutes: 30, // 12:30 AM -> logical offset 21h 30m
    );
    final afternoon = await cubit.addTask(
      title: 'Afternoon block',
      scheduledDateKey: dayKey,
      scheduledStartMinutes: 14 * 60,
    );
    final morning = await cubit.addTask(
      title: 'Morning block',
      scheduledDateKey: dayKey,
      scheduledStartMinutes: 9 * 60,
    );

    final ordered = cubit.state.tasksForDay(dayKey, dayEndHour: 3);
    expect(
      ordered.map((t) => t.id).toList(),
      [morning!.id, afternoon!.id, lateNight!.id, unscheduled!.id],
    );

    await cubit.unscheduleFromToday(afternoon);
    final updatedAfternoon =
        cubit.state.tasks.firstWhere((t) => t.id == afternoon.id);
    expect(updatedAfternoon.scheduledDateKey, isNull);
    expect(updatedAfternoon.scheduledStartMinutes, isNull);
  });

  test('syncNotificationPreferences independently gates scheduled task alerts, custom reminders, and master toggle', () async {
    final futureDay = DateTime.now().add(const Duration(days: 3));
    final futureKey = DaySettings.dayKey(futureDay);
    final scheduledStart = DateTime(futureDay.year, futureDay.month, futureDay.day, 10, 0);
    final customReminder = DateTime(futureDay.year, futureDay.month, futureDay.day, 16, 30);

    final scheduledTask = await cubit.addTask(
      title: 'Time-blocked task',
      scheduledDateKey: futureKey,
      scheduledStartMinutes: 10 * 60,
      reminderAt: scheduledStart,
    );
    final customTask = await cubit.addTask(
      title: 'Custom reminder task',
      scheduledDateKey: futureKey,
      reminderAt: customReminder,
    );

    notifications.scheduledIds.clear();
    notifications.cancelledIds.clear();

    // Disable scheduled task alerts only -> cancels scheduledTask, keeps customTask
    await cubit.syncNotificationPreferences(
      const DaySettings(
        notificationsEnabled: true,
        scheduledTaskNotificationsEnabled: false,
        taskRemindersEnabled: true,
      ),
    );
    expect(notifications.cancelledIds, contains(scheduledTask!.id));
    expect(notifications.cancelledIds, isNot(contains(customTask!.id)));
    expect(notifications.scheduledIds, [customTask.id]);

    // Disable custom reminders too -> cancels customTask
    notifications.scheduledIds.clear();
    notifications.cancelledIds.clear();
    await cubit.syncNotificationPreferences(
      const DaySettings(
        notificationsEnabled: true,
        scheduledTaskNotificationsEnabled: false,
        taskRemindersEnabled: false,
      ),
    );
    expect(notifications.cancelledIds, contains(customTask.id));
    expect(notifications.scheduledIds, isEmpty);

    // Re-enable scheduled task alerts -> reschedules scheduledTask only
    notifications.scheduledIds.clear();
    await cubit.syncNotificationPreferences(
      const DaySettings(
        notificationsEnabled: true,
        scheduledTaskNotificationsEnabled: true,
        taskRemindersEnabled: false,
      ),
    );
    expect(notifications.scheduledIds, [scheduledTask.id]);

    // Enable both, then pause via master switch -> cancels both, then restores both
    await cubit.syncNotificationPreferences(const DaySettings());
    notifications.scheduledIds.clear();
    notifications.cancelledIds.clear();

    await cubit.syncNotificationPreferences(
      const DaySettings(notificationsEnabled: false),
    );
    expect(
      notifications.cancelledIds,
      containsAll([scheduledTask.id, customTask.id]),
    );

    notifications.scheduledIds.clear();
    await cubit.syncNotificationPreferences(
      const DaySettings(notificationsEnabled: true),
    );
    expect(
      notifications.scheduledIds,
      containsAll([scheduledTask.id, customTask.id]),
    );
  });

  test('autoFillDaySchedule sets exact start reminder when enabled and omits when disabled', () async {
    final futureDay = DateTime.now().add(const Duration(days: 2));
    final futureKey = DaySettings.dayKey(futureDay);

    final t1 = await cubit.addTask(
      title: 'Auto task one',
      scheduledDateKey: futureKey,
      estimatedMinutes: 30,
    );
    await cubit.autoFillDaySchedule(
      dayKey: futureKey,
      now: DateTime(futureDay.year, futureDay.month, futureDay.day, 8, 0),
      settings: const DaySettings(scheduledTaskNotificationsEnabled: true),
      isPlanningTomorrow: true,
    );
    final updated1 = cubit.state.tasks.firstWhere((t) => t.id == t1!.id);
    expect(updated1.scheduledStartMinutes, 7 * 60);
    expect(
      updated1.reminderAt,
      DateTime(futureDay.year, futureDay.month, futureDay.day, 7, 0),
    );
    expect(notifications.scheduledIds, contains(t1!.id));

    notifications.scheduledIds.clear();
    final t2 = await cubit.addTask(
      title: 'Auto task two',
      scheduledDateKey: futureKey,
      estimatedMinutes: 30,
    );
    await cubit.autoFillDaySchedule(
      dayKey: futureKey,
      now: DateTime(futureDay.year, futureDay.month, futureDay.day, 8, 0),
      settings: const DaySettings(scheduledTaskNotificationsEnabled: false),
      isPlanningTomorrow: true,
    );
    final updated2 = cubit.state.tasks.firstWhere((t) => t.id == t2!.id);
    expect(updated2.scheduledStartMinutes, 7 * 60 + 30);
    expect(updated2.reminderAt, isNull);
    expect(notifications.scheduledIds, isNot(contains(t2!.id)));
  });
}
