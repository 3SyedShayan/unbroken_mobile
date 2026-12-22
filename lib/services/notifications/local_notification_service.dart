import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/repositories/active_task_repo.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';

/// Top-level background notification action handler required by
/// `flutter_local_notifications` for actions with `showsUserInterface: false`.
@pragma('vm:entry-point')
Future<void> onDidReceiveBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  try {
    await LocalNotificationService.ins.init();
    final repo = ActiveTaskRepo.ins;
    final raw = await repo.loadSession();
    final session = raw != null ? ActiveTaskSession.fromJson(raw) : null;
    final now = DateTime.now();

    var allowOngoing = true;
    var allowTimerAlerts = true;
    try {
      final sp = await SharedPreferences.getInstance();
      final masterEnabled = sp.getBool('notificationsEnabled') ?? true;
      allowOngoing =
          masterEnabled && (sp.getBool('activeTaskOngoingEnabled') ?? true);
      allowTimerAlerts =
          masterEnabled && (sp.getBool('activeTaskTimerAlertsEnabled') ?? true);
    } catch (_) {}

    // If the user swiped away the persistent ongoing notification (e.g. Android
    // 14+ unlocked swipe or iOS clear) while the task is still active, re-post
    // it immediately so it cannot be removed until Done or Stop is tapped.
    if (response.notificationResponseType ==
        NotificationResponseType.notificationDismissed) {
      final isOngoing =
          response.id == LocalNotificationService.activeTaskOngoingId ||
          response.payload == LocalNotificationService.activeTaskOngoingPayload;
      if (isOngoing && session != null && allowOngoing) {
        final pausedLabel = session.isPaused
            ? ActiveTaskSession.formatCountdown(
                Duration(seconds: session.remainingSecondsWhenPaused ?? 0),
              )
            : null;
        await LocalNotificationService.ins.showActiveTaskOngoing(
          taskTitle: session.taskTitle,
          startedAt: session.startedAt,
          targetEndAt: session.targetEndAt,
          isTimed: session.isTimed,
          isPaused: session.isPaused,
          pausedRemainingLabel: pausedLabel,
          hasCompleted: session.hasCompleted || session.isExpiredAt(now),
        );
      }
      return;
    }

    final actionId = response.actionId;
    if (actionId == null || actionId.isEmpty) return;

    switch (actionId) {
      case LocalNotificationService.actionMarkDone:
        await LocalNotificationService.ins.cancelActiveTaskOngoing();
        await LocalNotificationService.ins.cancelActiveTaskCompletion();
        if (session != null) {
          await repo.savePendingCompletion({
            'taskId': session.taskId,
            'dayKey': session.dayKey,
          });
        }
        await repo.clearSession();

      case LocalNotificationService.actionStop:
        await LocalNotificationService.ins.cancelActiveTaskOngoing();
        await LocalNotificationService.ins.cancelActiveTaskCompletion();
        await repo.clearSession();

      case LocalNotificationService.actionSnooze5m:
        if (session == null) return;
        const snooze = Duration(minutes: 5);
        final DateTime nextEnd;
        final int nextTotalSecs;
        if (session.hasCompleted ||
            !session.isTimed ||
            session.targetEndAt == null) {
          nextEnd = now.add(snooze);
          nextTotalSecs = snooze.inSeconds;
        } else {
          final baseEnd = session.targetEndAt!.isAfter(now)
              ? session.targetEndAt!
              : now;
          nextEnd = baseEnd.add(snooze);
          nextTotalSecs = (session.durationSeconds ?? 0) + snooze.inSeconds;
        }
        final updated = session.copyWith(
          durationSeconds: nextTotalSecs,
          targetEndAt: nextEnd,
          remainingSecondsWhenPaused: null,
          isPaused: false,
          hasCompleted: false,
        );
        await repo.saveSession(updated.toJson());
        await LocalNotificationService.ins.cancelActiveTaskCompletion();
        if (allowOngoing) {
          await LocalNotificationService.ins.showActiveTaskOngoing(
            taskTitle: updated.taskTitle,
            startedAt: updated.startedAt,
            targetEndAt: nextEnd,
            isTimed: true,
          );
        }
        if (allowTimerAlerts) {
          await LocalNotificationService.ins.scheduleActiveTaskCompletion(
            taskId: updated.taskId,
            taskTitle: updated.taskTitle,
            scheduledAt: nextEnd,
            isAlarm: updated.completionAlert == TimerCompletionAlert.alarm,
          );
        }

      case LocalNotificationService.actionTogglePause:
        if (session == null || !session.isTimed || session.hasCompleted) return;
        if (session.isPaused) {
          final remSecs = (session.remainingSecondsWhenPaused ?? 0);
          if (remSecs <= 0) return;
          final nextEnd = now.add(Duration(seconds: remSecs));
          final resumed = session.copyWith(
            isPaused: false,
            targetEndAt: nextEnd,
            remainingSecondsWhenPaused: null,
          );
          await repo.saveSession(resumed.toJson());
          if (allowOngoing) {
            await LocalNotificationService.ins.showActiveTaskOngoing(
              taskTitle: resumed.taskTitle,
              startedAt: resumed.startedAt,
              targetEndAt: nextEnd,
              isTimed: true,
            );
          }
          if (allowTimerAlerts) {
            await LocalNotificationService.ins.scheduleActiveTaskCompletion(
              taskId: resumed.taskId,
              taskTitle: resumed.taskTitle,
              scheduledAt: nextEnd,
              isAlarm: resumed.completionAlert == TimerCompletionAlert.alarm,
            );
          }
        } else {
          final rem = session.remainingDuration(now);
          final remSecs = (rem.inMilliseconds + 999) ~/ 1000;
          final paused = session.copyWith(
            isPaused: true,
            targetEndAt: null,
            remainingSecondsWhenPaused: remSecs,
          );
          await repo.saveSession(paused.toJson());
          await LocalNotificationService.ins.cancelActiveTaskCompletion();
          if (allowOngoing) {
            await LocalNotificationService.ins.showActiveTaskOngoing(
              taskTitle: paused.taskTitle,
              startedAt: paused.startedAt,
              isTimed: true,
              isPaused: true,
              pausedRemainingLabel: ActiveTaskSession.formatCountdown(
                Duration(seconds: remSecs),
              ),
            );
          }
        }
    }
  } catch (e) {
    'Background notification action failed (${response.actionId ?? response.notificationResponseType.name}): $e'
        .appLog(
      tag: 'NOTIFICATIONS',
      level: AppLogLevel.error,
    );
  }
}

/// Centralized Local Notification Service for scheduling daily reminders,
/// upcoming task reminders, and "Currently Doing" persistent notifications /
/// timer completion alerts & alarms.
///
/// Features:
/// - Strictly local (zero Firebase/network dependency).
/// - Exact zoned scheduling with graceful fallback to inexact alarms.
/// - Ongoing persistent chronometer notification for the active daily task.
/// - Dedicated Notification vs Alarm completion channels (Android alarm stream
///   + insistent looping + full-screen intent; iOS timeSensitive + bundled sound).
class LocalNotificationService {
  static LocalNotificationService _instance = LocalNotificationService._();
  LocalNotificationService._();
  factory LocalNotificationService() => _instance;

  @visibleForTesting
  LocalNotificationService.test();

  static LocalNotificationService get ins => _instance;

  @visibleForTesting
  static set ins(LocalNotificationService svc) => _instance = svc;

  FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  @visibleForTesting
  void setPluginForTesting(FlutterLocalNotificationsPlugin plugin) {
    _plugin = plugin;
  }

  static const int morningReminderId = 1001;
  static const int nightReminderId = 1002;
  static const int activeTaskOngoingId = 1010;
  static const int activeTaskCompleteId = 1011;

  static const String channelId = 'unbroken_daily_reminders';
  static const String channelName = 'Daily Reminders';
  static const String channelDescription =
      'Scheduled notifications for planning tasks and completing daily goals';

  static const String taskChannelId = 'unbroken_task_reminders';
  static const String taskChannelName = 'Task Reminders';
  static const String taskChannelDescription =
      'One-time reminders for scheduled upcoming tasks';

  static const String activeTaskChannelId = 'unbroken_active_task_live';
  static const String activeTaskChannelName = 'Currently Doing Task';
  static const String activeTaskChannelDescription =
      'Persistent status-bar notification showing your active task and live countdown';

  static const String taskTimerDoneChannelId = 'unbroken_task_timer_done';
  static const String taskTimerDoneChannelName = 'Task Timer Notifications';
  static const String taskTimerDoneChannelDescription =
      'Notification when an active task timer completes';

  static const String taskTimerAlarmChannelId = 'unbroken_task_timer_alarm_v2';
  static const String _legacyTaskTimerAlarmChannelId =
      'unbroken_task_timer_alarm';
  static const String taskTimerAlarmChannelName = 'Task Timer Alarms';
  static const String taskTimerAlarmChannelDescription =
      'Looping alarm alert when an active task timer completes';

  static const String habitChannelId = 'unbroken_habit_reminders';
  static const String habitChannelName = 'Habit Reminders';
  static const String habitChannelDescription =
      'Daily reminders for scheduled habits';

  static const String activeTaskOngoingCategoryId =
      'unbroken_active_task_ongoing';
  static const String activeTaskAlarmCategoryId = 'unbroken_active_task_alarm';

  static const String actionMarkDone = 'active_task_mark_done';
  static const String actionTogglePause = 'active_task_toggle_pause';
  static const String actionStop = 'active_task_stop';
  static const String actionSnooze5m = 'active_task_snooze_5m';

  static const String morningPayload = 'open_focus_tasks';
  static const String nightPayload = 'open_habits_goals';
  static const String taskPayloadPrefix = 'open_upcoming_task:';
  static const String habitPayloadPrefix = 'open_habit:';
  static const String activeTaskOngoingPayload = 'active_task_ongoing';
  static const String activeTaskDonePayloadPrefix = 'active_task_done:';
  static const String activeTaskAlarmPayloadPrefix = 'active_task_alarm:';

  /// Android `Notification.FLAG_INSISTENT` (`0x00000004`) — repeats alarm sound
  /// continuously until the user dismisses or acts on the notification.
  static const int androidFlagInsistent = 4;

  /// Android `Notification.FLAG_NO_CLEAR` (`0x00000020`) — prevents the
  /// notification from being cleared via "Clear all" or normal dismissal.
  static const int androidFlagNoClear = 32;

  final StreamController<NotificationResponse> _responseController =
      StreamController<NotificationResponse>.broadcast();

  Stream<NotificationResponse> get responses => _responseController.stream;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Initializes the local notification plugin and sets up timezone locations.
  Future<void> init({
    void Function(NotificationResponse)? onNotificationTapped,
  }) async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();
      final timeZone = await FlutterTimezone.getLocalTimezone();
      try {
        tz.setLocalLocation(tz.getLocation(timeZone.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('UTC'));
      }
    } catch (e) {
      'Failed to initialize timezone for notifications: $e'.appLog();
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: <DarwinNotificationCategory>[
        DarwinNotificationCategory(
          activeTaskOngoingCategoryId,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(actionMarkDone, 'Mark Done'),
            DarwinNotificationAction.plain(actionStop, 'Stop'),
          ],
          options: const <DarwinNotificationCategoryOption>{
            DarwinNotificationCategoryOption.customDismissAction,
          },
        ),
        DarwinNotificationCategory(
          activeTaskAlarmCategoryId,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              actionMarkDone,
              'Mark Done',
              options: const {DarwinNotificationActionOption.foreground},
            ),
            DarwinNotificationAction.plain(actionSnooze5m, 'Snooze 5m'),
            DarwinNotificationAction.plain(actionStop, 'Stop'),
          ],
        ),
      ],
    );

    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        onNotificationTapped?.call(response);
        if (!_responseController.isClosed) {
          _responseController.add(response);
        }
      },
      onDidReceiveBackgroundNotificationResponse:
          onDidReceiveBackgroundNotificationResponse,
    );

    await _ensureAndroidAlarmChannel();
    _isInitialized = true;
  }

  /// Replaces the legacy cached alarm channel with a freshly created
  /// `USAGE_ALARM` channel referencing `unbroken_alarm` so Android plays the
  /// updated louder looping alarm sound.
  Future<void> _ensureAndroidAlarmChannel() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return;

    try {
      await androidPlugin.deleteNotificationChannel(
        channelId: _legacyTaskTimerAlarmChannelId,
      );
    } catch (_) {
      // Ignore if legacy channel did not exist.
    }

    try {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          taskTimerAlarmChannelId,
          taskTimerAlarmChannelName,
          description: taskTimerAlarmChannelDescription,
          importance: Importance.max,
          sound: const RawResourceAndroidNotificationSound('unbroken_alarm'),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 600, 300, 600, 300, 600]),
        ),
      );
    } catch (e) {
      'Failed to create Android alarm channel: $e'.appLog(
        tag: 'NOTIFICATIONS',
        level: AppLogLevel.error,
      );
    }
  }

  /// Returns the notification response that cold-launched the app, if any.
  Future<NotificationResponse?> getLaunchNotificationResponse() async {
    if (!_isInitialized) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp == true) {
        return details?.notificationResponse;
      }
    } catch (e) {
      'Failed to read notification launch details: $e'.appLog();
    }
    return null;
  }

  /// Requests notification permissions on iOS and Android (API 33+).
  Future<bool> requestPermissions() async {
    if (!_isInitialized) return false;
    bool? granted = false;

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      granted = await androidPlugin.requestNotificationsPermission();
    }

    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosPlugin != null) {
      granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    return granted ?? false;
  }

  /// Requests exact alarm permission on Android 12+ when scheduling alarms.
  Future<bool> requestExactAlarmPermissionIfNeeded() async {
    if (!_isInitialized) return false;
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return true;
    try {
      final canSchedule = await androidPlugin.canScheduleExactNotifications();
      if (canSchedule == true) return true;
      final granted = await androidPlugin.requestExactAlarmsPermission();
      return granted ?? true;
    } catch (e) {
      'Exact alarm permission request notice: $e'.appLog();
      return false;
    }
  }

  /// Shows or updates the persistent "Currently Doing" notification.
  ///
  /// On Android, uses an ongoing silent notification with a native OS
  /// chronometer (counting down to [targetEndAt] when timed, or counting up
  /// from [startedAt] when untimed) so the countdown updates live with zero
  /// background battery drain.
  Future<void> showActiveTaskOngoing({
    required String taskTitle,
    required DateTime startedAt,
    DateTime? targetEndAt,
    bool isTimed = false,
    bool isPaused = false,
    String? pausedRemainingLabel,
    bool hasCompleted = false,
  }) async {
    if (!_isInitialized) return;

    final useCountdownChronometer =
        isTimed && !isPaused && !hasCompleted && targetEndAt != null;
    final useCountUpChronometer = !isTimed && !hasCompleted;

    final String body;
    if (hasCompleted) {
      body = 'Timer finished · Tap to mark done or extend';
    } else if (isTimed && isPaused) {
      final rem = pausedRemainingLabel ?? '00:00';
      body = 'Paused · $rem remaining';
    } else if (useCountdownChronometer) {
      final endLabel = DateFormat('h:mm a').format(targetEndAt);
      body = 'Ends at $endLabel · Tap for controls';
    } else {
      body = 'In progress · Tap for controls';
    }

    final actions = <AndroidNotificationAction>[
      const AndroidNotificationAction(
        actionMarkDone,
        'Done',
        showsUserInterface: false,
        cancelNotification: true,
      ),
      if (isTimed && !hasCompleted)
        AndroidNotificationAction(
          actionTogglePause,
          isPaused ? 'Resume' : 'Pause',
          showsUserInterface: false,
          cancelNotification: false,
        ),
      const AndroidNotificationAction(
        actionStop,
        'Stop',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ];

    final androidDetails = AndroidNotificationDetails(
      activeTaskChannelId,
      activeTaskChannelName,
      channelDescription: activeTaskChannelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      silent: true,
      playSound: false,
      enableVibration: false,
      additionalFlags: Int32List.fromList([androidFlagNoClear]),
      dismissIsolate: NotificationDismissedIsolate.background,
      requestPromotedOngoing: true,
      shortCriticalText: hasCompleted
          ? 'Done?'
          : (isPaused ? 'Paused' : 'Doing'),
      subText: 'Currently doing',
      category: AndroidNotificationCategory.progress,
      usesChronometer: useCountdownChronometer || useCountUpChronometer,
      chronometerCountDown: useCountdownChronometer,
      showWhen: useCountdownChronometer || useCountUpChronometer,
      when: useCountdownChronometer
          ? targetEndAt.millisecondsSinceEpoch
          : (useCountUpChronometer ? startedAt.millisecondsSinceEpoch : null),
      actions: actions,
    );

    const iosDetails = DarwinNotificationDetails(
      subtitle: 'Currently doing',
      presentAlert: false,
      presentBanner: false,
      presentList: true,
      presentSound: false,
      presentBadge: false,
      interruptionLevel: InterruptionLevel.passive,
      categoryIdentifier: activeTaskOngoingCategoryId,
      dismissIsolate: NotificationDismissedIsolate.background,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        try {
          await androidPlugin.startForegroundService(
            id: activeTaskOngoingId,
            title: taskTitle,
            body: body,
            notificationDetails: androidDetails,
            payload: activeTaskOngoingPayload,
            startType: AndroidServiceStartType.startSticky,
            foregroundServiceTypes: const {
              AndroidServiceForegroundType.foregroundServiceTypeSpecialUse,
            },
          );
          return;
        } catch (fgsError) {
          'Foreground service start notice, falling back to ongoing notification: $fgsError'
              .appLog(tag: 'NOTIFICATIONS');
        }
      }

      await _plugin.show(
        id: activeTaskOngoingId,
        title: taskTitle,
        body: body,
        notificationDetails: details,
        payload: activeTaskOngoingPayload,
      );
    } catch (e) {
      'Failed to show ongoing active task notification: $e'.appLog(
        tag: 'NOTIFICATIONS',
        level: AppLogLevel.error,
      );
    }
  }

  /// Dismisses the persistent "Currently Doing" notification and stops the
  /// Android foreground service.
  Future<void> cancelActiveTaskOngoing() async {
    if (!_isInitialized) return;
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        try {
          await androidPlugin.stopForegroundService();
        } catch (e) {
          'Failed to stop active task foreground service: $e'.appLog();
        }
      }
      await _plugin.cancel(id: activeTaskOngoingId);
    } catch (e) {
      'Failed to cancel ongoing active task notification: $e'.appLog();
    }
  }

  /// Schedules the timer completion Notification or Alarm at [scheduledAt].
  /// Returns `true` if exact scheduling succeeded, `false` if inexact fallback
  /// or failure occurred.
  Future<bool> scheduleActiveTaskCompletion({
    required String taskId,
    required String taskTitle,
    required DateTime scheduledAt,
    required bool isAlarm,
  }) async {
    if (!_isInitialized) return false;
    final now = DateTime.now();
    if (!scheduledAt.isAfter(now)) {
      await cancelActiveTaskCompletion();
      return false;
    }

    final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);
    final details = _buildCompletionDetails(isAlarm: isAlarm);
    final title = isAlarm ? 'Time\'s up! ⏰' : 'Task timer finished';
    final body = isAlarm
        ? '$taskTitle — tap to mark done or snooze.'
        : 'Did you finish "$taskTitle"?';
    final payload = isAlarm
        ? '$activeTaskAlarmPayloadPrefix$taskId'
        : '$activeTaskDonePayloadPrefix$taskId';

    try {
      await _plugin.zonedSchedule(
        id: activeTaskCompleteId,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: isAlarm
            ? AndroidScheduleMode.alarmClock
            : AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
      return true;
    } catch (e) {
      'Exact task timer schedule not permitted, falling back to inexact: $e'
          .appLog();
      try {
        await _plugin.zonedSchedule(
          id: activeTaskCompleteId,
          title: title,
          body: body,
          scheduledDate: tzDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      } catch (fallbackError) {
        'Failed to schedule task completion alert: $fallbackError'.appLog(
          tag: 'NOTIFICATIONS',
          level: AppLogLevel.error,
        );
      }
      return false;
    }
  }

  /// Fires the completion notification/alarm immediately (e.g. when the timer
  /// reaches zero while the app is open in the foreground).
  Future<void> triggerActiveTaskCompletionNow({
    required String taskId,
    required String taskTitle,
    required bool isAlarm,
  }) async {
    if (!_isInitialized) return;
    final details = _buildCompletionDetails(isAlarm: isAlarm);
    final title = isAlarm ? 'Time\'s up! ⏰' : 'Task timer finished';
    final body = isAlarm
        ? '$taskTitle — tap to mark done or snooze.'
        : 'Did you finish "$taskTitle"?';
    final payload = isAlarm
        ? '$activeTaskAlarmPayloadPrefix$taskId'
        : '$activeTaskDonePayloadPrefix$taskId';
    try {
      await _plugin.show(
        id: activeTaskCompleteId,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      'Failed to trigger immediate task completion alert: $e'.appLog();
    }
  }

  /// Cancels any scheduled or ringing active-task completion alert.
  Future<void> cancelActiveTaskCompletion() async {
    if (!_isInitialized) return;
    try {
      await _plugin.cancel(id: activeTaskCompleteId);
    } catch (e) {
      'Failed to cancel active task completion alert: $e'.appLog();
    }
  }

  NotificationDetails _buildCompletionDetails({required bool isAlarm}) {
    if (isAlarm) {
      final androidDetails = AndroidNotificationDetails(
        taskTimerAlarmChannelId,
        taskTimerAlarmChannelName,
        channelDescription: taskTimerAlarmChannelDescription,
        importance: Importance.max,
        priority: Priority.max,
        icon: '@mipmap/ic_launcher',
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        sound: const RawResourceAndroidNotificationSound('unbroken_alarm'),
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 600, 300, 600, 300, 600]),
        fullScreenIntent: true,
        ongoing: true,
        autoCancel: false,
        additionalFlags: Int32List.fromList([androidFlagInsistent]),
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(
            actionMarkDone,
            'Mark Done',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            actionSnooze5m,
            'Snooze 5m',
            showsUserInterface: false,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            actionStop,
            'Stop Alarm',
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentBadge: true,
        presentSound: true,
        sound: 'unbroken_alarm.caf',
        interruptionLevel: InterruptionLevel.timeSensitive,
        categoryIdentifier: activeTaskAlarmCategoryId,
      );

      return NotificationDetails(android: androidDetails, iOS: iosDetails);
    }

    const androidDetails = AndroidNotificationDetails(
      taskTimerDoneChannelId,
      taskTimerDoneChannelName,
      channelDescription: taskTimerDoneChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          actionMarkDone,
          'Mark Done',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          actionSnooze5m,
          '+5 min',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
      categoryIdentifier: activeTaskAlarmCategoryId,
    );

    return const NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  /// Calculates the next occurrence of a given [hour] and [minute] in the local timezone.
  tz.TZDateTime nextInstanceOfTime(
    int hour,
    int minute, [
    tz.Location? location,
  ]) {
    final loc = location ?? tz.local;
    final now = tz.TZDateTime.now(loc);
    var scheduledDate = tz.TZDateTime(
      loc,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  /// Parses a 24-hr format string "HH:mm" into a record of (hour, minute).
  (int, int) parseTimeString(
    String timeString, {
    int defaultHour = 9,
    int defaultMinute = 0,
  }) {
    final parts = timeString.split(':');
    if (parts.length == 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59) {
        return (h, m);
      }
    }
    return (defaultHour, defaultMinute);
  }

  /// Schedules a recurring daily notification at [hour]:[minute].
  Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    if (!_isInitialized) return;
    final scheduledDate = nextInstanceOfTime(hour, minute);

    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    } catch (e) {
      // Fallback to inexact alarm if system restricts exact alarms
      'Exact alarm not permitted, falling back to inexact: $e'.appLog();
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    }
  }

  /// Cancels a notification by its ID.
  Future<void> cancel(int id) async {
    if (!_isInitialized) return;
    await _plugin.cancel(id: id);
  }

  /// Cancels all scheduled notifications.
  Future<void> cancelAll() async {
    if (!_isInitialized) return;
    await _plugin.cancelAll();
  }

  /// Deterministic notification ID for an upcoming task, safely outside daily
  /// reminder IDs (`1001`, `1002`) and active-task IDs (`1010`, `1011`).
  int taskNotificationId(String taskId) {
    var hash = 0;
    for (final unit in taskId.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    return 2000 + (hash % 100000);
  }

  /// Schedules a one-shot local notification for an upcoming task.
  /// No-ops gracefully if [scheduledAt] is in the past or notifications are not initialized.
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime scheduledAt,
    String? notes,
    String? customBody,
  }) async {
    if (!_isInitialized) return;
    final now = DateTime.now();
    if (!scheduledAt.isAfter(now)) {
      await cancelTaskReminder(taskId);
      return;
    }

    final id = taskNotificationId(taskId);
    final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);
    final trimmedCustom = customBody?.trim();
    final trimmedNotes = notes?.trim();
    final body = (trimmedCustom != null && trimmedCustom.isNotEmpty)
        ? trimmedCustom
        : (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : 'Scheduled upcoming task — tap to review or add to Today.';

    const androidDetails = AndroidNotificationDetails(
      taskChannelId,
      taskChannelName,
      channelDescription: taskChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: '$taskPayloadPrefix$taskId',
      );
    } catch (e) {
      'Exact task alarm not permitted, falling back to inexact: $e'.appLog();
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tzDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '$taskPayloadPrefix$taskId',
        );
      } catch (fallbackError) {
        'Failed to schedule task reminder ($taskId): $fallbackError'.appLog();
      }
    }
  }

  /// Cancels any scheduled reminder for [taskId].
  Future<void> cancelTaskReminder(String taskId) async {
    if (!_isInitialized) return;
    try {
      await _plugin.cancel(id: taskNotificationId(taskId));
    } catch (e) {
      'Failed to cancel task reminder ($taskId): $e'.appLog();
    }
  }

  /// Deterministic notification ID for a scheduled habit, safely outside daily
  /// (`1001`, `1002`), active-task (`1010`, `1011`), and upcoming-task
  /// (`2000..101999`) ID ranges.
  int habitNotificationId(String habitId) {
    var hash = 0;
    for (final unit in habitId.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    return 120000 + (hash % 100000);
  }

  /// Schedules a daily recurring local reminder for a habit at [startMinutes]
  /// (minutes since midnight).
  Future<void> scheduleHabitReminder({
    required String habitId,
    required String habitName,
    String emoji = '',
    required int startMinutes,
  }) async {
    if (!_isInitialized) return;
    if (startMinutes < 0 || startMinutes > 1439) {
      await cancelHabitReminder(habitId);
      return;
    }

    final id = habitNotificationId(habitId);
    final scheduledDate = nextInstanceOfTime(
      startMinutes ~/ 60,
      startMinutes % 60,
    );
    final trimmedEmoji = emoji.trim();
    final trimmedName = habitName.trim().isEmpty ? 'Habit' : habitName.trim();
    final title = trimmedEmoji.isNotEmpty
        ? '$trimmedEmoji $trimmedName'
        : trimmedName;

    const androidDetails = AndroidNotificationDetails(
      habitChannelId,
      habitChannelName,
      channelDescription: habitChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: 'Time for your daily habit — keep your streak unbroken.',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: '$habitPayloadPrefix$habitId',
      );
    } catch (e) {
      'Exact habit alarm not permitted, falling back to inexact: $e'.appLog();
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: 'Time for your daily habit — keep your streak unbroken.',
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: '$habitPayloadPrefix$habitId',
        );
      } catch (fallbackError) {
        'Failed to schedule habit reminder ($habitId): $fallbackError'.appLog();
      }
    }
  }

  /// Cancels any scheduled recurring reminder for [habitId].
  Future<void> cancelHabitReminder(String habitId) async {
    if (!_isInitialized) return;
    try {
      await _plugin.cancel(id: habitNotificationId(habitId));
    } catch (e) {
      'Failed to cancel habit reminder ($habitId): $e'.appLog();
    }
  }

  /// Syncs and reschedules all reminders according to user preferences.
  Future<void> rescheduleDailyReminders({
    required bool morningEnabled,
    required String morningTime,
    required bool nightEnabled,
    required String nightTime,
  }) async {
    if (!_isInitialized) return;
    if (morningEnabled) {
      final (mHour, mMinute) = parseTimeString(
        morningTime,
        defaultHour: 9,
        defaultMinute: 0,
      );
      await scheduleDailyNotification(
        id: morningReminderId,
        title: 'Plan Your Day ☀️',
        body:
            'What are your 3 core focus tasks for today? Take a minute to add them.',
        hour: mHour,
        minute: mMinute,
        payload: morningPayload,
      );
    } else {
      await cancel(morningReminderId);
    }

    if (nightEnabled) {
      final (nHour, nMinute) = parseTimeString(
        nightTime,
        defaultHour: 21,
        defaultMinute: 0,
      );
      await scheduleDailyNotification(
        id: nightReminderId,
        title: 'Complete Your Daily Goals 🌙',
        body:
            'Check in on your daily habits and wrap up today\'s focus before the day ends.',
        hour: nHour,
        minute: nMinute,
        payload: nightPayload,
      );
    } else {
      await cancel(nightReminderId);
    }
  }
}
