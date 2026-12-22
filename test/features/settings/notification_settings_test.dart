import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:unbroken_mobile/features/core/active_task/repositories/active_task_repo.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/views/settings/settings.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo() : super.test();

  Map<String, dynamic> localStore = {
    'notificationsEnabled': true,
    'scheduledTaskNotificationsEnabled': true,
    'taskRemindersEnabled': true,
    'morningReminderEnabled': false,
    'morningReminderTime': '09:00',
    'nightReminderEnabled': false,
    'nightReminderTime': '21:00',
    'activeTaskOngoingEnabled': true,
    'activeTaskTimerAlertsEnabled': true,
  };

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async =>
      Map.from(localStore);

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {
    localStore.addAll(prefs);
  }

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) =>
      const Stream.empty();

  @override
  Future<void> updateSettings(
    String uid,
    Map<String, dynamic> settingsData,
  ) async {}

  @override
  Future<void> clearLocalPreferences() async {
    localStore.clear();
  }
}

class _FakeAuthRepo extends AuthRepo {
  _FakeAuthRepo() : super.test();

  @override
  Map<String, dynamic>? get currentUser => null;

  @override
  Stream<Map<String, dynamic>?> authStateChanges() => const Stream.empty();
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) =>
      Stream.value(const []);
}

class _FakeActiveTaskRepo extends ActiveTaskRepo {
  _FakeActiveTaskRepo() : super.test();

  @override
  Future<String> getDeviceId() async => 'test_device';

  @override
  Future<Map<String, dynamic>?> loadSession() async => null;

  @override
  Future<Map<String, dynamic>?> consumePendingCompletion() async => null;

  @override
  Stream<Map<String, dynamic>?> observeRemote(String uid) =>
      const Stream.empty();
}

class _FakeNotificationService extends LocalNotificationService {
  _FakeNotificationService() : super.test();

  final List<({int id, bool enabled})> dailySyncCalls = [];
  final List<int> cancelledDailyIds = [];
  final List<String> scheduledTaskIds = [];
  final List<String> cancelledTaskIds = [];
  int permissionRequests = 0;
  int exactAlarmRequests = 0;

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<bool> requestExactAlarmPermissionIfNeeded() async {
    exactAlarmRequests++;
    return true;
  }

  @override
  Future<void> rescheduleDailyReminders({
    required bool morningEnabled,
    required String morningTime,
    required bool nightEnabled,
    required String nightTime,
  }) async {
    dailySyncCalls.add((id: LocalNotificationService.morningReminderId, enabled: morningEnabled));
    dailySyncCalls.add((id: LocalNotificationService.nightReminderId, enabled: nightEnabled));
    if (!morningEnabled) {
      cancelledDailyIds.add(LocalNotificationService.morningReminderId);
    }
    if (!nightEnabled) {
      cancelledDailyIds.add(LocalNotificationService.nightReminderId);
    }
  }

  @override
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime scheduledAt,
    String? notes,
    String? customBody,
  }) async {
    scheduledTaskIds.add(taskId);
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    cancelledTaskIds.add(taskId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));
  });

  group('DaySettings Notification Fields', () {
    test('defaults to enabled master & task/active notifications and disabled daily reminders', () {
      const settings = DaySettings();
      expect(settings.notificationsEnabled, isTrue);
      expect(settings.scheduledTaskNotificationsEnabled, isTrue);
      expect(settings.taskRemindersEnabled, isTrue);
      expect(settings.habitRemindersEnabled, isTrue);
      expect(settings.morningReminderEnabled, isFalse);
      expect(settings.morningReminderTime, equals('09:00'));
      expect(settings.nightReminderEnabled, isFalse);
      expect(settings.nightReminderTime, equals('21:00'));
      expect(settings.activeTaskOngoingEnabled, isTrue);
      expect(settings.activeTaskTimerAlertsEnabled, isTrue);
      expect(settings.enabledNotificationCategoryCount, equals(5));
    });

    test('effective getters respect master notificationsEnabled switch', () {
      const active = DaySettings(
        notificationsEnabled: true,
        scheduledTaskNotificationsEnabled: true,
        taskRemindersEnabled: false,
        habitRemindersEnabled: true,
        morningReminderEnabled: true,
        nightReminderEnabled: true,
        activeTaskOngoingEnabled: true,
        activeTaskTimerAlertsEnabled: false,
      );
      expect(active.effectiveScheduledTaskNotificationsEnabled, isTrue);
      expect(active.effectiveTaskRemindersEnabled, isFalse);
      expect(active.effectiveHabitRemindersEnabled, isTrue);
      expect(active.effectiveMorningReminderEnabled, isTrue);
      expect(active.effectiveNightReminderEnabled, isTrue);
      expect(active.effectiveActiveTaskOngoingEnabled, isTrue);
      expect(active.effectiveActiveTaskTimerAlertsEnabled, isFalse);
      expect(active.enabledNotificationCategoryCount, equals(5));

      final paused = active.copyWith(notificationsEnabled: false);
      expect(paused.effectiveScheduledTaskNotificationsEnabled, isFalse);
      expect(paused.effectiveTaskRemindersEnabled, isFalse);
      expect(paused.effectiveHabitRemindersEnabled, isFalse);
      expect(paused.effectiveMorningReminderEnabled, isFalse);
      expect(paused.effectiveNightReminderEnabled, isFalse);
      expect(paused.effectiveActiveTaskOngoingEnabled, isFalse);
      expect(paused.effectiveActiveTaskTimerAlertsEnabled, isFalse);
      expect(paused.enabledNotificationCategoryCount, equals(5));
    });

    test('serializes and deserializes notification settings correctly', () {
      const original = DaySettings(
        notificationsEnabled: false,
        scheduledTaskNotificationsEnabled: false,
        taskRemindersEnabled: true,
        morningReminderEnabled: true,
        morningReminderTime: '08:30',
        nightReminderEnabled: true,
        nightReminderTime: '22:15',
        activeTaskOngoingEnabled: false,
        activeTaskTimerAlertsEnabled: false,
      );

      final json = original.toJson();
      final recovered = DaySettings.fromJson(json);

      expect(recovered.notificationsEnabled, isFalse);
      expect(recovered.scheduledTaskNotificationsEnabled, isFalse);
      expect(recovered.taskRemindersEnabled, isTrue);
      expect(recovered.morningReminderEnabled, isTrue);
      expect(recovered.morningReminderTime, equals('08:30'));
      expect(recovered.nightReminderEnabled, isTrue);
      expect(recovered.nightReminderTime, equals('22:15'));
      expect(recovered.activeTaskOngoingEnabled, isFalse);
      expect(recovered.activeTaskTimerAlertsEnabled, isFalse);
    });
  });

  group('SettingsCubit Notification Operations', () {
    late _FakeSettingsRepo repo;
    late _FakeNotificationService notifications;
    late LocalNotificationService originalNotifications;
    late SettingsCubit cubit;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      originalNotifications = LocalNotificationService.ins;
      notifications = _FakeNotificationService();
      LocalNotificationService.ins = notifications;
      repo = _FakeSettingsRepo();
      cubit = SettingsCubit(repo: repo);
    });

    tearDown(() async {
      await cubit.close();
      LocalNotificationService.ins = originalNotifications;
    });

    test('toggleMorningReminder updates state and persistence', () async {
      await cubit.toggleMorningReminder(true);
      expect(cubit.state.settings.morningReminderEnabled, isTrue);
      expect(repo.localStore['morningReminderEnabled'], isTrue);

      await cubit.toggleMorningReminder(false);
      expect(cubit.state.settings.morningReminderEnabled, isFalse);
      expect(repo.localStore['morningReminderEnabled'], isFalse);
    });

    test('setMorningReminderTime updates time in state and persistence', () async {
      await cubit.setMorningReminderTime('07:45');
      expect(cubit.state.settings.morningReminderTime, equals('07:45'));
      expect(repo.localStore['morningReminderTime'], equals('07:45'));
    });

    test('toggleNightReminder updates state and persistence', () async {
      await cubit.toggleNightReminder(true);
      expect(cubit.state.settings.nightReminderEnabled, isTrue);
      expect(repo.localStore['nightReminderEnabled'], isTrue);

      await cubit.toggleNightReminder(false);
      expect(cubit.state.settings.nightReminderEnabled, isFalse);
      expect(repo.localStore['nightReminderEnabled'], isFalse);
    });

    test('setNightReminderTime updates time in state and persistence', () async {
      await cubit.setNightReminderTime('20:30');
      expect(cubit.state.settings.nightReminderTime, equals('20:30'));
      expect(repo.localStore['nightReminderTime'], equals('20:30'));
    });

    test('category toggles update state and local persistence', () async {
      await cubit.toggleScheduledTaskNotifications(false);
      expect(cubit.state.settings.scheduledTaskNotificationsEnabled, isFalse);
      expect(repo.localStore['scheduledTaskNotificationsEnabled'], isFalse);

      await cubit.toggleTaskReminders(false);
      expect(cubit.state.settings.taskRemindersEnabled, isFalse);
      expect(repo.localStore['taskRemindersEnabled'], isFalse);

      await cubit.toggleActiveTaskOngoingNotifications(false);
      expect(cubit.state.settings.activeTaskOngoingEnabled, isFalse);
      expect(repo.localStore['activeTaskOngoingEnabled'], isFalse);

      await cubit.toggleActiveTaskTimerAlerts(false);
      expect(cubit.state.settings.activeTaskTimerAlertsEnabled, isFalse);
      expect(repo.localStore['activeTaskTimerAlertsEnabled'], isFalse);
    });

    test('master switch disables daily reminders without losing sub-toggle state and restores on re-enable', () async {
      await cubit.toggleMorningReminder(true);
      await cubit.toggleNightReminder(true);
      notifications.dailySyncCalls.clear();
      notifications.cancelledDailyIds.clear();

      await cubit.toggleNotificationsEnabled(false);
      expect(cubit.state.settings.notificationsEnabled, isFalse);
      expect(cubit.state.settings.morningReminderEnabled, isTrue);
      expect(cubit.state.settings.nightReminderEnabled, isTrue);
      expect(
        notifications.cancelledDailyIds,
        containsAll([
          LocalNotificationService.morningReminderId,
          LocalNotificationService.nightReminderId,
        ]),
      );

      notifications.dailySyncCalls.clear();
      await cubit.toggleNotificationsEnabled(true);
      expect(cubit.state.settings.notificationsEnabled, isTrue);
      expect(
        notifications.dailySyncCalls,
        containsAll([
          (id: LocalNotificationService.morningReminderId, enabled: true),
          (id: LocalNotificationService.nightReminderId, enabled: true),
        ]),
      );
    });
  });

  group('SettingsScreen Notifications UI', () {
    late _FakeSettingsRepo settingsRepo;
    late _FakeAuthRepo authRepo;
    late _FakeTasksRepo tasksRepo;
    late _FakeActiveTaskRepo activeTaskRepo;
    late _FakeNotificationService notifications;
    late LocalNotificationService originalNotifications;
    late SettingsCubit settingsCubit;
    late AuthCubit authCubit;
    late TasksCubit tasksCubit;
    late ActiveTaskCubit activeTaskCubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      originalNotifications = LocalNotificationService.ins;
      notifications = _FakeNotificationService();
      LocalNotificationService.ins = notifications;

      settingsRepo = _FakeSettingsRepo();
      authRepo = _FakeAuthRepo();
      tasksRepo = _FakeTasksRepo();
      activeTaskRepo = _FakeActiveTaskRepo();

      settingsCubit = SettingsCubit(repo: settingsRepo);
      authCubit = AuthCubit(repo: authRepo);
      tasksCubit = TasksCubit(repo: tasksRepo, notifications: notifications);
      activeTaskCubit = ActiveTaskCubit(
        repo: activeTaskRepo,
        notifications: notifications,
        enableTicker: false,
      );
      await settingsCubit.loadLocal();
    });

    tearDown(() async {
      await activeTaskCubit.close();
      await tasksCubit.close();
      await authCubit.close();
      await settingsCubit.close();
      LocalNotificationService.ins = originalNotifications;
    });

    Widget buildSubject() {
      return MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<TasksCubit>.value(value: tasksCubit),
          BlocProvider<ActiveTaskCubit>.value(value: activeTaskCubit),
        ],
        child: MaterialApp(
          home: const SettingsScreen(),
        ),
      );
    }

    testWidgets('renders all notification controls and toggles categories + master switch cleanly', (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Focus timer completion alerts'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('NOTIFICATIONS'), findsOneWidget);
      expect(find.text('5 of 7 on'), findsOneWidget);
      expect(find.text('Allow notifications'), findsOneWidget);
      expect(find.text('Scheduled task alerts'), findsOneWidget);
      expect(find.text('Custom task reminders'), findsOneWidget);
      expect(find.text('Scheduled habit reminders'), findsOneWidget);
      expect(find.text('Morning task reminder'), findsOneWidget);
      expect(find.text('Night goal reminder'), findsOneWidget);
      expect(find.text('Live "Currently Doing" banner'), findsOneWidget);
      expect(find.text('Focus timer completion alerts'), findsOneWidget);

      // Toggle off Scheduled task alerts
      final scheduledSwitch = find.byKey(
        const ValueKey('notif_switch_scheduled_tasks'),
      );
      await tester.ensureVisible(scheduledSwitch);
      await tester.pumpAndSettle();
      await tester.tap(scheduledSwitch);
      await tester.pumpAndSettle();

      expect(
        settingsCubit.state.settings.scheduledTaskNotificationsEnabled,
        isFalse,
      );
      expect(
        settingsRepo.localStore['scheduledTaskNotificationsEnabled'],
        isFalse,
      );
      expect(find.text('4 of 7 on'), findsOneWidget);

      // Toggle off Custom task reminders, Habit reminders, Live banner, Focus timer alerts
      for (final key in const [
        'notif_switch_task_reminders',
        'notif_switch_habit_reminders',
        'notif_switch_active_ongoing',
        'notif_switch_active_timer',
      ]) {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      expect(find.text('All off'), findsOneWidget);

      // Turn Morning reminder on -> count updates to 1 of 7 on and time picker appears
      final morningSwitch = find.byKey(const ValueKey('notif_switch_morning'));
      await tester.ensureVisible(morningSwitch);
      await tester.pumpAndSettle();
      await tester.tap(morningSwitch);
      await tester.pumpAndSettle();
      expect(settingsCubit.state.settings.morningReminderEnabled, isTrue);
      expect(find.text('1 of 7 on'), findsOneWidget);
      expect(find.text('9:00 AM'), findsOneWidget);

      // Toggle master switch OFF -> status shows Paused, category toggle stays preserved
      final masterSwitch = find.byKey(const ValueKey('notif_switch_master'));
      await tester.ensureVisible(masterSwitch);
      await tester.pumpAndSettle();
      await tester.tap(masterSwitch);
      await tester.pumpAndSettle();

      expect(settingsCubit.state.settings.notificationsEnabled, isFalse);
      expect(settingsCubit.state.settings.morningReminderEnabled, isTrue);
      expect(find.text('Paused'), findsOneWidget);
      expect(
        find.text('All reminders and alerts are currently paused'),
        findsOneWidget,
      );

      // Sub-switches are ignored while master is paused
      await tester.ensureVisible(scheduledSwitch);
      await tester.pumpAndSettle();
      await tester.tap(scheduledSwitch, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        settingsCubit.state.settings.scheduledTaskNotificationsEnabled,
        isFalse,
      );

      // Re-enable master -> restores previous status pill
      await tester.ensureVisible(masterSwitch);
      await tester.pumpAndSettle();
      await tester.tap(masterSwitch);
      await tester.pumpAndSettle();
      expect(settingsCubit.state.settings.notificationsEnabled, isTrue);
      expect(find.text('1 of 7 on'), findsOneWidget);
    });

    testWidgets('renders cleanly at narrow 360px width without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Focus timer completion alerts'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Allow notifications'), findsOneWidget);
      expect(find.text('Focus timer completion alerts'), findsOneWidget);
    });
  });
}
