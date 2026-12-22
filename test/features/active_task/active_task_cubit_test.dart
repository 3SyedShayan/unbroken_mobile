import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/core/lifecycle/sign_out_cleanup_registry.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/repositories/active_task_repo.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/audio/alarm_audio_service.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _FakeActiveTaskRepo extends ActiveTaskRepo {
  _FakeActiveTaskRepo() : super.test();

  Map<String, dynamic>? storedSession;
  Map<String, dynamic>? pendingCompletion;
  String deviceId = 'test_device';
  final remoteController = StreamController<Map<String, dynamic>?>.broadcast();
  final List<Map<String, dynamic>> upserts = [];
  int remoteDeletes = 0;
  Completer<void>? remoteWriteGate;

  @override
  Future<String> getDeviceId() async => deviceId;

  @override
  Stream<Map<String, dynamic>?> observeRemote(String uid) =>
      remoteController.stream;

  @override
  Future<void> upsertRemote(String uid, Map<String, dynamic> session) async {
    if (remoteWriteGate != null) {
      await remoteWriteGate!.future;
    }
    upserts.add(Map<String, dynamic>.from(session));
  }

  @override
  Future<void> deleteRemote(String uid) async {
    remoteDeletes++;
  }

  @override
  Future<Map<String, dynamic>?> loadSession() async =>
      storedSession == null ? null : Map<String, dynamic>.from(storedSession!);

  @override
  Future<void> saveSession(Map<String, dynamic> data) async {
    storedSession = Map<String, dynamic>.from(data);
  }

  @override
  Future<void> clearSession() async {
    storedSession = null;
  }

  @override
  Future<void> savePendingCompletion(Map<String, dynamic> data) async {
    pendingCompletion = Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>?> consumePendingCompletion() async {
    final value = pendingCompletion;
    pendingCompletion = null;
    return value;
  }

  @override
  Future<void> clearPendingCompletion() async {
    pendingCompletion = null;
  }
}

class _OngoingCall {
  final String taskTitle;
  final DateTime startedAt;
  final DateTime? targetEndAt;
  final bool isTimed;
  final bool isPaused;
  final String? pausedRemainingLabel;
  final bool hasCompleted;

  const _OngoingCall({
    required this.taskTitle,
    required this.startedAt,
    required this.targetEndAt,
    required this.isTimed,
    required this.isPaused,
    required this.pausedRemainingLabel,
    required this.hasCompleted,
  });
}

class _CompletionScheduleCall {
  final String taskId;
  final String taskTitle;
  final DateTime scheduledAt;
  final bool isAlarm;

  const _CompletionScheduleCall({
    required this.taskId,
    required this.taskTitle,
    required this.scheduledAt,
    required this.isAlarm,
  });
}

class _FakeNotificationService extends LocalNotificationService {
  _FakeNotificationService() : super.test();

  final _controller = StreamController<NotificationResponse>.broadcast();
  final List<_OngoingCall> ongoingCalls = [];
  final List<_CompletionScheduleCall> scheduleCalls = [];
  int cancelOngoingCount = 0;
  int cancelCompletionCount = 0;
  int immediateTriggerCount = 0;
  int permissionRequests = 0;
  int exactAlarmRequests = 0;
  NotificationResponse? launchResponse;

  @override
  Stream<NotificationResponse> get responses => _controller.stream;

  void emitResponse(NotificationResponse response) => _controller.add(response);

  @override
  Future<NotificationResponse?> getLaunchNotificationResponse() async =>
      launchResponse;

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
  Future<void> showActiveTaskOngoing({
    required String taskTitle,
    required DateTime startedAt,
    DateTime? targetEndAt,
    bool isTimed = false,
    bool isPaused = false,
    String? pausedRemainingLabel,
    bool hasCompleted = false,
  }) async {
    ongoingCalls.add(
      _OngoingCall(
        taskTitle: taskTitle,
        startedAt: startedAt,
        targetEndAt: targetEndAt,
        isTimed: isTimed,
        isPaused: isPaused,
        pausedRemainingLabel: pausedRemainingLabel,
        hasCompleted: hasCompleted,
      ),
    );
  }

  @override
  Future<void> cancelActiveTaskOngoing() async {
    cancelOngoingCount++;
  }

  @override
  Future<bool> scheduleActiveTaskCompletion({
    required String taskId,
    required String taskTitle,
    required DateTime scheduledAt,
    required bool isAlarm,
  }) async {
    scheduleCalls.add(
      _CompletionScheduleCall(
        taskId: taskId,
        taskTitle: taskTitle,
        scheduledAt: scheduledAt,
        isAlarm: isAlarm,
      ),
    );
    return true;
  }

  @override
  Future<void> cancelActiveTaskCompletion() async {
    cancelCompletionCount++;
  }

  @override
  Future<void> triggerActiveTaskCompletionNow({
    required String taskId,
    required String taskTitle,
    required bool isAlarm,
  }) async {
    immediateTriggerCount++;
  }

  Future<void> dispose() => _controller.close();
}

class _FakeAlarmAudioService extends AlarmAudioService {
  _FakeAlarmAudioService() : super.test();

  int startCount = 0;
  int stopCount = 0;
  bool playing = false;

  @override
  bool get isPlaying => playing;

  @override
  Future<void> startAlarmLoop() async {
    startCount++;
    playing = true;
  }

  @override
  Future<void> stopAlarmLoop() async {
    stopCount++;
    playing = false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ActiveTaskSession model & formatting', () {
    test('formats countdown durations cleanly with ceil seconds', () {
      expect(ActiveTaskSession.formatCountdown(Duration.zero), '00:00');
      expect(
        ActiveTaskSession.formatCountdown(const Duration(milliseconds: 200)),
        '00:01',
      );
      expect(
        ActiveTaskSession.formatCountdown(const Duration(minutes: 25)),
        '25:00',
      );
      expect(
        ActiveTaskSession.formatCountdown(
          const Duration(hours: 1, minutes: 5, seconds: 9),
        ),
        '1:05:09',
      );
    });

    test('formats elapsed durations concisely', () {
      expect(ActiveTaskSession.formatElapsed(Duration.zero), '0s');
      expect(
        ActiveTaskSession.formatElapsed(const Duration(seconds: 42)),
        '42s',
      );
      expect(
        ActiveTaskSession.formatElapsed(const Duration(minutes: 14)),
        '14m',
      );
      expect(ActiveTaskSession.formatElapsed(const Duration(hours: 2)), '2h');
      expect(
        ActiveTaskSession.formatElapsed(const Duration(hours: 1, minutes: 20)),
        '1h 20m',
      );
    });

    test('computes remaining, progress, and expiry accurately', () {
      final start = DateTime(2026, 12, 3, 10, 0, 0);
      final end = start.add(const Duration(minutes: 20));
      final session = ActiveTaskSession(
        taskId: 't1',
        taskTitle: 'Write tests',
        dayKey: '2026-12-03',
        startedAt: start,
        durationSeconds: 1200,
        targetEndAt: end,
      );

      final midway = start.add(const Duration(minutes: 10));
      expect(session.isTimed, isTrue);
      expect(session.remainingDuration(midway), const Duration(minutes: 10));
      expect(session.progress(midway), closeTo(0.5, 0.001));
      expect(session.isExpiredAt(midway), isFalse);
      expect(session.isExpiredAt(end), isTrue);
      expect(
        session.remainingDuration(end.add(const Duration(seconds: 5))),
        Duration.zero,
      );
    });
  });

  group('ActiveTaskCubit lifecycle & notifications', () {
    late _FakeActiveTaskRepo repo;
    late _FakeNotificationService notifications;
    late _FakeAlarmAudioService alarmAudio;
    late DateTime fakeNow;
    late ActiveTaskCubit cubit;

    setUp(() {
      repo = _FakeActiveTaskRepo();
      notifications = _FakeNotificationService();
      alarmAudio = _FakeAlarmAudioService();
      fakeNow = DateTime(2026, 12, 3, 14, 0, 0);
      cubit = ActiveTaskCubit(
        repo: repo,
        notifications: notifications,
        alarmAudio: alarmAudio,
        clock: () => fakeNow,
        enableTicker: false,
      );
    });

    tearDown(() async {
      await cubit.close();
      await notifications.dispose();
    });

    test(
      'starts untimed task with persistent notification and no completion schedule',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Deep work',
          dayKey: '2026-12-03',
        );

        expect(cubit.state.session?.taskId, 's0');
        expect(cubit.state.session?.isTimed, isFalse);
        expect(notifications.permissionRequests, 1);
        expect(notifications.exactAlarmRequests, 0);
        expect(notifications.ongoingCalls, hasLength(1));
        expect(notifications.ongoingCalls.single.isTimed, isFalse);
        expect(notifications.scheduleCalls, isEmpty);
        expect(repo.storedSession?['taskId'], 's0');
      },
    );

    test(
      'starts timed task with Notification vs Alarm mode and enforces single active task',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Draft spec',
          dayKey: '2026-12-03',
          durationMinutes: 25,
          completionAlert: TimerCompletionAlert.notification,
        );

        expect(notifications.scheduleCalls, hasLength(1));
        expect(notifications.scheduleCalls.last.isAlarm, isFalse);
        expect(notifications.exactAlarmRequests, 0);

        // Starting a second task replaces the first cleanly
        await cubit.startTask(
          taskId: 's1',
          taskTitle: 'Review PR',
          dayKey: '2026-12-03',
          durationMinutes: 15,
          completionAlert: TimerCompletionAlert.alarm,
        );

        expect(cubit.state.session?.taskId, 's1');
        expect(cubit.state.isTaskActive('s0'), isFalse);
        expect(cubit.state.isTaskActive('s1'), isTrue);
        expect(notifications.exactAlarmRequests, 1);
        expect(notifications.cancelOngoingCount, 2);
        expect(notifications.cancelCompletionCount, 2);
        expect(notifications.scheduleCalls.last.taskId, 's1');
        expect(notifications.scheduleCalls.last.isAlarm, isTrue);
      },
    );

    test(
      'pauseTimer and resumeTimer cancel and reschedule completion cleanly',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Study',
          dayKey: '2026-12-03',
          durationMinutes: 10,
          completionAlert: TimerCompletionAlert.alarm,
        );

        fakeNow = fakeNow.add(const Duration(minutes: 4));
        await cubit.pauseTimer();

        expect(cubit.state.session?.isPaused, isTrue);
        expect(cubit.state.session?.remainingSecondsWhenPaused, 360);
        expect(notifications.ongoingCalls.last.isPaused, isTrue);
        expect(notifications.ongoingCalls.last.pausedRemainingLabel, '06:00');
        expect(notifications.cancelCompletionCount, 2);

        fakeNow = fakeNow.add(const Duration(minutes: 10));
        await cubit.resumeTimer();

        expect(cubit.state.session?.isPaused, isFalse);
        expect(
          cubit.state.session?.targetEndAt,
          fakeNow.add(const Duration(seconds: 360)),
        );
        expect(notifications.scheduleCalls.last.isAlarm, isTrue);
        expect(
          notifications.scheduleCalls.last.scheduledAt,
          fakeNow.add(const Duration(seconds: 360)),
        );
      },
    );

    test(
      'extendTimer adds time while running and snoozes completed alarms',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Ship release',
          dayKey: '2026-12-03',
          durationMinutes: 10,
          completionAlert: TimerCompletionAlert.alarm,
        );

        await cubit.extendTimer(const Duration(minutes: 5));
        expect(cubit.state.session?.durationSeconds, 900);
        expect(
          cubit.state.session?.targetEndAt,
          fakeNow.add(const Duration(minutes: 15)),
        );

        // Simulate timer expired while backgrounded -> restoreSession triggers alarm screen
        fakeNow = fakeNow.add(const Duration(minutes: 16));
        await cubit.restoreSession(force: true);
        expect(cubit.state.session?.hasCompleted, isTrue);
        expect(cubit.state.shouldShowAlarmScreen, isTrue);

        // Snooze +5m clears alarm screen and reschedules alarm
        await cubit.extendTimer(const Duration(minutes: 5));
        expect(cubit.state.session?.hasCompleted, isFalse);
        expect(cubit.state.shouldShowAlarmScreen, isFalse);
        expect(
          cubit.state.session?.targetEndAt,
          fakeNow.add(const Duration(minutes: 5)),
        );
      },
    );

    test(
      'updateCompletionAlert switches Notification <-> Alarm live',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Refactor cubit',
          dayKey: '2026-12-03',
          durationMinutes: 30,
          completionAlert: TimerCompletionAlert.notification,
        );

        await cubit.updateCompletionAlert(TimerCompletionAlert.alarm);
        expect(
          cubit.state.session?.completionAlert,
          TimerCompletionAlert.alarm,
        );
        expect(notifications.scheduleCalls.last.isAlarm, isTrue);

        await cubit.updateCompletionAlert(TimerCompletionAlert.notification);
        expect(
          cubit.state.session?.completionAlert,
          TimerCompletionAlert.notification,
        );
        expect(notifications.scheduleCalls.last.isAlarm, isFalse);
      },
    );

    test(
      'syncWithTasks stops on completion/deletion and refreshes on rename',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Original title',
          dayKey: '2026-12-03',
          durationMinutes: 20,
        );

        // Rename updates session & persistent notification
        cubit.syncWithTasks(
          dayKey: '2026-12-03',
          tasks: const [
            UpcomingTask(id: 's0', title: 'Updated title', isCompleted: false),
          ],
        );
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.session?.taskTitle, 'Updated title');
        expect(notifications.ongoingCalls.last.taskTitle, 'Updated title');

        // Marking done stops active session & clears notifications
        cubit.syncWithTasks(
          dayKey: '2026-12-03',
          tasks: const [
            UpcomingTask(id: 's0', title: 'Updated title', isCompleted: true),
          ],
        );
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.session, isNull);
        expect(repo.storedSession, isNull);
      },
    );

    test('handles notification shade Mark Done and Stop actions', () async {
      await cubit.startTask(
        taskId: 's2',
        taskTitle: 'Call bank',
        dayKey: '2026-12-03',
        durationMinutes: 10,
      );

      notifications.emitResponse(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: LocalNotificationService.actionMarkDone,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.session, isNull);
      expect(cubit.state.pendingExternalCompletion?.taskId, 's2');
      expect(cubit.state.pendingExternalCompletion?.dayKey, '2026-12-03');
    });

    test(
      're-posts persistent ongoing notification if user swipes it away while active',
      () async {
        await cubit.startTask(
          taskId: 's3',
          taskTitle: 'Write docs',
          dayKey: '2026-12-03',
          durationMinutes: 20,
        );
        expect(notifications.ongoingCalls, hasLength(1));

        notifications.emitResponse(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.notificationDismissed,
            id: LocalNotificationService.activeTaskOngoingId,
            payload: LocalNotificationService.activeTaskOngoingPayload,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state.session?.taskId, 's3');
        expect(notifications.ongoingCalls, hasLength(2));
        expect(notifications.ongoingCalls.last.taskTitle, 'Write docs');
      },
    );

    test(
      'SignOutCleanupRegistry clears active session and cancels notifications',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Prep deck',
          dayKey: '2026-12-03',
          durationMinutes: 15,
        );

        await SignOutCleanupRegistry.ins.runPreSignOut();
        expect(cubit.state.session, isNull);
        expect(repo.storedSession, isNull);
      },
    );

    test(
      'foreground alarm expiry starts native alarm loop; stopAlarm and snooze stop it',
      () async {
        await cubit.startTask(
          taskId: 's9',
          taskTitle: 'Deep sprint',
          dayKey: '2026-12-03',
          durationMinutes: 5,
          completionAlert: TimerCompletionAlert.alarm,
        );

        fakeNow = fakeNow.add(const Duration(minutes: 6));
        await cubit.pauseTimer(); // hits expiry branch

        expect(cubit.state.session?.hasCompleted, isTrue);
        expect(cubit.state.shouldShowAlarmScreen, isTrue);
        expect(alarmAudio.startCount, 1);
        expect(alarmAudio.playing, isTrue);
        expect(notifications.immediateTriggerCount, 0);

        final stopBeforeSnooze = alarmAudio.stopCount;
        await cubit.extendTimer(const Duration(minutes: 5));
        expect(alarmAudio.stopCount, stopBeforeSnooze + 1);
        expect(alarmAudio.playing, isFalse);

        // Expire again, then stopAlarm()
        fakeNow = fakeNow.add(const Duration(minutes: 6));
        await cubit.pauseTimer();
        expect(alarmAudio.startCount, 2);
        expect(alarmAudio.playing, isTrue);

        final stopBeforeStopAlarm = alarmAudio.stopCount;
        await cubit.stopAlarm();
        expect(alarmAudio.stopCount, stopBeforeStopAlarm + 1);
        expect(alarmAudio.playing, isFalse);
        expect(cubit.state.session, isNull);
      },
    );
  });

  group('ActiveTaskCubit cross-device sync (only the origin device rings)', () {
    late _FakeActiveTaskRepo repo;
    late _FakeNotificationService notifications;
    late DateTime fakeNow;
    late ActiveTaskCubit cubit;

    ActiveTaskSession macSession({bool paused = false}) => ActiveTaskSession(
      taskId: 'm1',
      taskTitle: 'Plan roadmap',
      dayKey: '2026-12-03',
      startedAt: fakeNow,
      durationSeconds: 600,
      targetEndAt: paused ? null : fakeNow.add(const Duration(minutes: 10)),
      remainingSecondsWhenPaused: paused ? 300 : null,
      isPaused: paused,
      completionAlert: TimerCompletionAlert.alarm,
      startedOnDeviceId: 'mac_device',
      startedOnPlatform: 'macos',
    );

    setUp(() async {
      repo = _FakeActiveTaskRepo();
      notifications = _FakeNotificationService();
      fakeNow = DateTime(2026, 12, 3, 14, 0, 0);
      cubit = ActiveTaskCubit(
        repo: repo,
        notifications: notifications,
        clock: () => fakeNow,
        enableTicker: false,
      );
      await cubit.startObserving('u1');
    });

    tearDown(() async {
      await cubit.close();
      await notifications.dispose();
    });

    test(
      'startTask mirrors the session to the cloud with this device as origin',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Deep work',
          dayKey: '2026-12-03',
          durationMinutes: 25,
        );

        expect(repo.upserts, isNotEmpty);
        expect(repo.upserts.last['startedOnDeviceId'], 'test_device');
        expect(repo.upserts.last['startedOnPlatform'], isNotEmpty);
        expect(cubit.isOriginDevice, isTrue);
      },
    );

    test(
      'session started on another device is mirrored without notifications or alarms',
      () async {
        repo.remoteController.add(macSession().toJson());
        await pumpEventQueue();

        expect(cubit.state.session?.taskId, 'm1');
        expect(cubit.isOriginDevice, isFalse);
        expect(notifications.ongoingCalls, isEmpty);
        expect(notifications.scheduleCalls, isEmpty);
      },
    );

    test('non-origin device never rings when the timer finishes', () async {
      repo.remoteController.add(macSession().toJson());
      await pumpEventQueue();

      fakeNow = fakeNow.add(const Duration(minutes: 11));
      await cubit.pauseTimer(); // expired -> foreground expiry path

      expect(cubit.state.session?.hasCompleted, isTrue);
      expect(cubit.state.shouldShowAlarmScreen, isFalse);
      expect(notifications.immediateTriggerCount, 0);
      expect(notifications.ongoingCalls, isEmpty);
    });

    test(
      'controls on a non-origin device update the cloud but stay silent locally',
      () async {
        repo.remoteController.add(macSession().toJson());
        await pumpEventQueue();

        await cubit.pauseTimer();

        expect(repo.upserts.last['isPaused'], isTrue);
        expect(repo.upserts.last['startedOnDeviceId'], 'mac_device');
        expect(notifications.ongoingCalls, isEmpty);
        expect(notifications.scheduleCalls, isEmpty);
      },
    );

    test(
      'origin device reschedules when another device extends the timer',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Write report',
          dayKey: '2026-12-03',
          durationMinutes: 10,
          completionAlert: TimerCompletionAlert.alarm,
        );
        final local = cubit.state.session!;
        final newEnd = fakeNow.add(const Duration(minutes: 20));

        repo.remoteController.add(
          local.copyWith(durationSeconds: 1200, targetEndAt: newEnd).toJson(),
        );
        await pumpEventQueue();

        expect(cubit.state.session?.targetEndAt, newEnd);
        expect(notifications.scheduleCalls.last.scheduledAt, newEnd);
        expect(notifications.scheduleCalls.last.isAlarm, isTrue);
      },
    );

    test('starting a task on another device silences this device', () async {
      await cubit.startTask(
        taskId: 's0',
        taskTitle: 'Mobile task',
        dayKey: '2026-12-03',
        durationMinutes: 10,
      );
      final ongoingBefore = notifications.ongoingCalls.length;
      final cancelBefore = notifications.cancelOngoingCount;

      repo.remoteController.add(macSession().toJson());
      await pumpEventQueue();

      expect(cubit.state.session?.taskId, 'm1');
      expect(cubit.isOriginDevice, isFalse);
      expect(notifications.ongoingCalls.length, ongoingBefore);
      expect(notifications.cancelOngoingCount, cancelBefore + 1);
    });

    test('clearing the cloud session stops it on this device', () async {
      repo.remoteController.add(macSession().toJson());
      await pumpEventQueue();
      expect(cubit.state.session, isNotNull);

      repo.remoteController.add(null);
      await pumpEventQueue();

      expect(cubit.state.session, isNull);
      expect(repo.storedSession, isNull);
    });

    test(
      'stale cloud session started here but already ended locally is deleted',
      () async {
        repo.remoteController.add(
          macSession().copyWith(startedOnDeviceId: 'test_device').toJson(),
        );
        await pumpEventQueue();

        expect(cubit.state.session, isNull);
        expect(repo.remoteDeletes, 1);
      },
    );

    test('stopSession deletes the cloud copy', () async {
      await cubit.startTask(
        taskId: 's0',
        taskTitle: 'Temp',
        dayKey: '2026-12-03',
      );
      await cubit.stopSession();

      expect(repo.remoteDeletes, 1);
      expect(cubit.state.session, isNull);
    });
  });

  group('syncNotificationPreferences', () {
    late _FakeActiveTaskRepo repo;
    late _FakeNotificationService notifications;
    late DateTime fakeNow;
    late ActiveTaskCubit cubit;

    setUp(() {
      repo = _FakeActiveTaskRepo();
      notifications = _FakeNotificationService();
      fakeNow = DateTime(2026, 12, 3, 14, 0, 0);
      cubit = ActiveTaskCubit(
        repo: repo,
        notifications: notifications,
        clock: () => fakeNow,
        enableTicker: false,
      );
    });

    tearDown(() async {
      await cubit.close();
      await notifications.dispose();
    });

    test(
      'disabling activeTaskOngoingEnabled cancels banner and skips posting; re-enabling restores it',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Deep work',
          dayKey: '2026-12-03',
          durationMinutes: 15,
        );
        final ongoingCount = notifications.ongoingCalls.length;
        final cancelCount = notifications.cancelOngoingCount;

        await cubit.syncNotificationPreferences(
          const DaySettings(activeTaskOngoingEnabled: false),
        );
        expect(notifications.cancelOngoingCount, cancelCount + 1);
        expect(notifications.ongoingCalls.length, ongoingCount);

        await cubit.syncNotificationPreferences(
          const DaySettings(activeTaskOngoingEnabled: true),
        );
        expect(notifications.ongoingCalls.length, ongoingCount + 1);
      },
    );

    test(
      'disabling activeTaskTimerAlertsEnabled cancels scheduled completion and skips alarm on expiry',
      () async {
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Timed sprint',
          dayKey: '2026-12-03',
          durationMinutes: 10,
          completionAlert: TimerCompletionAlert.alarm,
        );
        final cancelCompCount = notifications.cancelCompletionCount;

        await cubit.syncNotificationPreferences(
          const DaySettings(activeTaskTimerAlertsEnabled: false),
        );
        expect(notifications.cancelCompletionCount, cancelCompCount + 1);

        // Advance clock past targetEndAt and verify no immediate alarm fires
        fakeNow = fakeNow.add(const Duration(minutes: 11));
        await cubit.pauseTimer(); // triggers expiry branch since remaining <= 0
        expect(notifications.immediateTriggerCount, 0);
        expect(cubit.state.shouldShowAlarmScreen, isFalse);
        expect(cubit.state.session?.hasCompleted, isTrue);
      },
    );

    test(
      'disabling master notificationsEnabled suppresses both ongoing banner and completion alerts',
      () async {
        await cubit.syncNotificationPreferences(
          const DaySettings(notificationsEnabled: false),
        );
        await cubit.startTask(
          taskId: 's0',
          taskTitle: 'Silent focus',
          dayKey: '2026-12-03',
          durationMinutes: 10,
          completionAlert: TimerCompletionAlert.alarm,
        );

        expect(notifications.ongoingCalls, isEmpty);
        expect(notifications.scheduleCalls, isEmpty);
        expect(notifications.permissionRequests, 0);
      },
    );
  });

  group('emit-first +5m stability & stale remote echo protection', () {
    late _FakeActiveTaskRepo repo;
    late _FakeNotificationService notifications;
    late DateTime fakeNow;
    late ActiveTaskCubit cubit;

    setUp(() async {
      repo = _FakeActiveTaskRepo();
      notifications = _FakeNotificationService();
      fakeNow = DateTime(2026, 12, 23, 10, 0, 0, 500, 789);
      cubit = ActiveTaskCubit(
        repo: repo,
        notifications: notifications,
        clock: () => fakeNow,
        enableTicker: false,
      );
      await cubit.startObserving('u1');
    });

    tearDown(() async {
      await cubit.close();
      await notifications.dispose();
    });

    test(
      'rapid back-to-back extendTimer calls emit immediately and stack +10m total',
      () async {
        await cubit.startTask(
          taskId: 't1',
          taskTitle: 'Write spec',
          dayKey: '2026-12-23',
          durationMinutes: 10,
        );
        final initialEnd = cubit.state.session!.targetEndAt!;
        expect(cubit.state.session!.durationSeconds, 600);

        // Fire two rapid +5m calls back-to-back without awaiting the first
        final f1 = cubit.extendTimer(const Duration(minutes: 5));
        expect(cubit.state.session!.durationSeconds, 900);
        expect(
          cubit.state.session!.targetEndAt,
          initialEnd.add(const Duration(minutes: 5)),
        );

        final f2 = cubit.extendTimer(const Duration(minutes: 5));
        expect(cubit.state.session!.durationSeconds, 1200);
        expect(
          cubit.state.session!.targetEndAt,
          initialEnd.add(const Duration(minutes: 10)),
        );

        await Future.wait([f1, f2]);
        expect(cubit.state.session!.durationSeconds, 1200);
        expect(
          notifications.scheduleCalls.last.scheduledAt,
          initialEnd.add(const Duration(minutes: 10)),
        );
      },
    );

    test(
      'ignores stale Firestore snapshot arriving while local extendTimer write is in flight',
      () async {
        await cubit.startTask(
          taskId: 't1',
          taskTitle: 'Deep work',
          dayKey: '2026-12-23',
          durationMinutes: 10,
        );
        final staleSnapshot = cubit.state.session!.toJson();
        final initialEnd = cubit.state.session!.targetEndAt!;
        final ongoingCountBefore = notifications.ongoingCalls.length;

        // Hold remote write open so stale echo arrives mid-flight
        repo.remoteWriteGate = Completer<void>();
        final extendFuture = cubit.extendTimer(const Duration(minutes: 5));
        await pumpEventQueue();

        final expectedEnd = initialEnd.add(const Duration(minutes: 5));
        expect(cubit.state.session!.targetEndAt, expectedEnd);
        final ongoingAfterExtend = notifications.ongoingCalls.length;
        expect(ongoingAfterExtend, ongoingCountBefore + 1);

        // Emit stale snapshot from server carrying old 10m targetEndAt
        repo.remoteController.add(staleSnapshot);
        await pumpEventQueue();

        // Must NOT revert UI state or ongoing notification
        expect(cubit.state.session!.targetEndAt, expectedEnd);
        expect(cubit.state.session!.durationSeconds, 900);
        expect(notifications.ongoingCalls.length, ongoingAfterExtend);

        repo.remoteWriteGate!.complete();
        repo.remoteWriteGate = null;
        await extendFuture;
        await pumpEventQueue();
        expect(cubit.state.session!.targetEndAt, expectedEnd);
      },
    );

    test(
      'microsecond-drifted Firestore echo does not re-post notifications',
      () async {
        await cubit.startTask(
          taskId: 't1',
          taskTitle: 'Focus sprint',
          dayKey: '2026-12-23',
          durationMinutes: 15,
        );
        final session = cubit.state.session!;
        final ongoingBefore = notifications.ongoingCalls.length;
        final schedulesBefore = notifications.scheduleCalls.length;

        // Simulate sub-millisecond drift from Firestore Timestamp conversion
        final drifted = session.copyWith(
          startedAt: session.startedAt.add(const Duration(microseconds: 456)),
          targetEndAt: session.targetEndAt!.add(
            const Duration(microseconds: 123),
          ),
        );
        repo.remoteController.add(drifted.toJson());
        await pumpEventQueue();

        expect(notifications.ongoingCalls.length, ongoingBefore);
        expect(notifications.scheduleCalls.length, schedulesBefore);
      },
    );
  });
}
