import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/core/lifecycle/sign_out_cleanup_registry.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/repositories/active_task_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/audio/alarm_audio_service.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

part 'state.dart';

/// Manages the single "Currently Doing" daily task session, its countdown or
/// elapsed timer, and cross-device sync.
///
/// The session is mirrored through Firestore (`users/{uid}/active_task/current`)
/// so every device shows the live countdown and can control it. Only the
/// **origin device** (the one that started the task) posts the persistent
/// notification and rings the Notification/Alarm completion alert.
class ActiveTaskCubit extends Cubit<ActiveTaskState> {
  static ActiveTaskCubit c(BuildContext context, [bool listen = false]) =>
      BlocProvider.of<ActiveTaskCubit>(context, listen: listen);

  static ActiveTaskCubit? maybeOf(BuildContext context, [bool listen = false]) {
    try {
      return BlocProvider.of<ActiveTaskCubit>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  final ActiveTaskRepo _repo;
  final LocalNotificationService _notifications;
  final AlarmAudioService _alarmAudio;
  final DateTime Function() _clock;
  final bool _enableTicker;

  Timer? _ticker;
  StreamSubscription<NotificationResponse>? _notificationSub;
  StreamSubscription<Map<String, dynamic>?>? _remoteSub;
  Future<void>? _restoreFuture;
  String _deviceId = '';
  String? _uid;
  bool _remoteSeen = false;
  bool _allowOngoingNotification = true;
  bool _allowTimerAlerts = true;
  bool _hasSyncedNotificationSettings = false;
  int _mutationSeq = 0;
  int _inFlightLocalWrites = 0;
  Future<void> _remoteWriteQueue = Future<void>.value();

  DateTime _normalizedNow() {
    final raw = _clock();
    return DateTime.fromMillisecondsSinceEpoch(raw.millisecondsSinceEpoch);
  }

  bool _sessionsEquivalent(ActiveTaskSession? a, ActiveTaskSession? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    return a.taskId == b.taskId &&
        a.taskTitle == b.taskTitle &&
        a.dayKey == b.dayKey &&
        a.startedAt.millisecondsSinceEpoch ==
            b.startedAt.millisecondsSinceEpoch &&
        a.durationSeconds == b.durationSeconds &&
        a.targetEndAt?.millisecondsSinceEpoch ==
            b.targetEndAt?.millisecondsSinceEpoch &&
        a.remainingSecondsWhenPaused == b.remainingSecondsWhenPaused &&
        a.isPaused == b.isPaused &&
        a.completionAlert == b.completionAlert &&
        a.hasCompleted == b.hasCompleted &&
        a.startedOnDeviceId == b.startedOnDeviceId &&
        a.startedOnPlatform == b.startedOnPlatform;
  }

  Future<void> _enqueueRemoteWrite(Future<void> Function() op) {
    _inFlightLocalWrites++;
    final next = _remoteWriteQueue.then((_) async {
      try {
        await op();
      } catch (e, s) {
        'Queued active task remote write error: $e'.appLog(
          tag: 'ACTIVE_TASK',
          level: AppLogLevel.error,
          error: e,
          stackTrace: s,
        );
      } finally {
        _inFlightLocalWrites--;
      }
    });
    _remoteWriteQueue = next;
    return next;
  }

  ActiveTaskCubit({
    ActiveTaskRepo? repo,
    LocalNotificationService? notifications,
    AlarmAudioService? alarmAudio,
    DateTime Function()? clock,
    bool enableTicker = true,
  }) : _repo = repo ?? ActiveTaskRepo.ins,
       _notifications = notifications ?? LocalNotificationService.ins,
       _alarmAudio = alarmAudio ?? AlarmAudioService.ins,
       _clock = clock ?? DateTime.now,
       _enableTicker = enableTicker,
       super(ActiveTaskState.def()) {
    SignOutCleanupRegistry.ins.register(_clearOnSignOut);
    _notificationSub = _notifications.responses.listen(
      (response) => unawaited(handleNotificationResponse(response)),
    );
  }

  String get _platformName => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    TargetPlatform.macOS => 'macos',
    _ => 'web',
  };

  Future<void> _ensureDeviceId() async {
    if (_deviceId.isEmpty) _deviceId = await _repo.getDeviceId();
  }

  /// True when this device started [session] and therefore owns notifications.
  bool _isOrigin(ActiveTaskSession session) =>
      session.isOriginDevice(_deviceId);

  /// Whether the current session was started on this device.
  bool get isOriginDevice {
    final s = state.session;
    return s != null && _isOrigin(s);
  }

  Future<void> _clearOnSignOut() async {
    _mutationSeq++;
    _stopTicker();
    await _remoteSub?.cancel();
    _remoteSub = null;
    final session = state.session;
    final uid = _uid;
    if (uid != null && session != null && _isOrigin(session)) {
      await _enqueueRemoteWrite(() => _safeDeleteRemote(uid));
    }
    _uid = null;
    _remoteSeen = false;
    _restoreFuture = null;
    _allowOngoingNotification = true;
    _allowTimerAlerts = true;
    _hasSyncedNotificationSettings = false;
    await _alarmAudio.stopAlarmLoop();
    await _notifications.cancelActiveTaskOngoing();
    await _notifications.cancelActiveTaskCompletion();
    await _repo.clearSession();
    await _repo.clearPendingCompletion();
    if (!isClosed) {
      emit(ActiveTaskState.def());
    }
  }

  // ── Cross-device sync ─────────────────────────────────────────────────

  /// Starts mirroring the cloud session for [uid].
  Future<void> startObserving(String uid) async {
    if (_uid == uid && _remoteSub != null) return;
    _uid = uid;
    await _ensureDeviceId();
    await restoreSession();
    await _remoteSub?.cancel();
    if (isClosed) return;
    _remoteSub = _repo
        .observeRemote(uid)
        .listen(
          (raw) => unawaited(_onRemote(raw)),
          onError: (Object e, StackTrace s) {
            'Error observing active task: $e'.appLog(
              tag: 'ACTIVE_TASK',
              level: AppLogLevel.error,
              error: e,
              stackTrace: s,
            );
          },
        );
  }

  Future<void> _onRemote(Map<String, dynamic>? raw) async {
    if (isClosed) return;
    if (_inFlightLocalWrites > 0) return;
    final local = state.session;

    if (raw == null) {
      if (local == null) {
        _remoteSeen = false;
        return;
      }
      if (_isOrigin(local) && !_remoteSeen) {
        // Started offline and not uploaded yet.
        unawaited(_enqueueRemoteWrite(() => _pushRemote(local)));
        return;
      }
      await _adoptRemoteCleared();
      return;
    }

    final ActiveTaskSession remote;
    try {
      remote = ActiveTaskSession.fromJson(raw);
    } catch (e, s) {
      'Ignoring malformed remote active task: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      return;
    }
    _remoteSeen = true;

    if (local == null && _isOrigin(remote)) {
      // This device already ended it (e.g. from a notification action while
      // the app was closed); clean the stale cloud copy.
      final uid = _uid;
      if (uid != null) {
        unawaited(_enqueueRemoteWrite(() => _safeDeleteRemote(uid)));
      }
      return;
    }
    if (_sessionsEquivalent(local, remote)) return;
    await _adoptRemote(remote);
  }

  Future<void> _adoptRemote(ActiveTaskSession remote) async {
    await _repo.saveSession(remote.toJson());
    final now = _normalizedNow();
    if (!isClosed) {
      emit(
        state.copyWith(
          session: remote,
          tickNow: now,
          shouldShowAlarmScreen: false,
        ),
      );
    }
    await _applyDeviceEffects(remote);
    if (!remote.isPaused && !remote.hasCompleted) {
      _startTicker();
    } else {
      _stopTicker();
    }
  }

  Future<void> _adoptRemoteCleared() async {
    _stopTicker();
    await _alarmAudio.stopAlarmLoop();
    await _notifications.cancelActiveTaskOngoing();
    await _notifications.cancelActiveTaskCompletion();
    await _repo.clearSession();
    _remoteSeen = false;
    if (!isClosed) {
      emit(
        state.copyWith(
          clearSession: true,
          clearTickNow: true,
          shouldShowAlarmScreen: false,
        ),
      );
    }
  }

  Future<void> syncNotificationPreferences(DaySettings settings) async {
    final nextOngoing = settings.effectiveActiveTaskOngoingEnabled;
    final nextTimerAlerts = settings.effectiveActiveTaskTimerAlertsEnabled;
    if (_hasSyncedNotificationSettings &&
        nextOngoing == _allowOngoingNotification &&
        nextTimerAlerts == _allowTimerAlerts) {
      return;
    }
    _allowOngoingNotification = nextOngoing;
    _allowTimerAlerts = nextTimerAlerts;
    _hasSyncedNotificationSettings = true;

    final current = state.session;
    if (current != null) {
      await _applyDeviceEffects(current);
      return;
    }
    if (!nextOngoing) {
      await _notifications.cancelActiveTaskOngoing();
    }
    if (!nextTimerAlerts) {
      await _notifications.cancelActiveTaskCompletion();
    }
  }

  /// Aligns local notifications with [session]: the origin device posts the
  /// persistent notification and schedules the alert; others stay silent.
  Future<void> _applyDeviceEffects(ActiveTaskSession session) async {
    if (!_isOrigin(session)) {
      await _notifications.cancelActiveTaskOngoing();
      await _notifications.cancelActiveTaskCompletion();
      return;
    }
    await _syncOngoingNotification(session);
    if (session.isTimed &&
        !session.isPaused &&
        !session.hasCompleted &&
        session.targetEndAt != null) {
      await _scheduleCompletionAlert(session);
    } else {
      await _notifications.cancelActiveTaskCompletion();
    }
  }

  Future<void> _scheduleCompletionAlert(ActiveTaskSession session) {
    if (!_allowTimerAlerts || session.targetEndAt == null) {
      return _notifications.cancelActiveTaskCompletion();
    }
    return _notifications.scheduleActiveTaskCompletion(
      taskId: session.taskId,
      taskTitle: session.taskTitle,
      scheduledAt: session.targetEndAt!,
      isAlarm: session.completionAlert == TimerCompletionAlert.alarm,
    );
  }

  /// Saves [session] locally and mirrors it to the cloud.
  Future<void> _persist(ActiveTaskSession session) async {
    await _repo.saveSession(session.toJson());
    await _enqueueRemoteWrite(() => _pushRemote(session));
  }

  Future<void> _pushRemote(ActiveTaskSession session) async {
    final uid = _uid;
    if (uid == null || session.startedOnDeviceId.isEmpty) return;
    try {
      _remoteSeen = true;
      await _repo.upsertRemote(uid, session.toJson());
    } catch (e, s) {
      'Failed to sync active task: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> _safeDeleteRemote(String uid) async {
    try {
      await _repo.deleteRemote(uid);
    } catch (e) {
      'Failed to clear cloud active task: $e'.appLog(tag: 'ACTIVE_TASK');
    }
  }

  // ── Restore ───────────────────────────────────────────────────────────

  /// Restores any persisted session on launch/resume and reconciles actions
  /// performed from the notification shade while backgrounded.
  Future<void> restoreSession({bool force = false}) {
    if (!force && _restoreFuture != null) return _restoreFuture!;
    return _restoreFuture = _doRestore();
  }

  Future<void> _doRestore() async {
    await _ensureDeviceId();

    final pendingDone = await _repo.consumePendingCompletion();
    ({String taskId, String dayKey})? pendingCompletion;
    if (pendingDone != null) {
      final taskId = pendingDone['taskId'] as String?;
      final dayKey = pendingDone['dayKey'] as String?;
      if (taskId != null && dayKey != null) {
        pendingCompletion = (taskId: taskId, dayKey: dayKey);
      }
    }

    final raw = await _repo.loadSession();
    final launchResponse = await _notifications.getLaunchNotificationResponse();
    final launchedFromAlarm =
        launchResponse?.payload?.startsWith(
          LocalNotificationService.activeTaskAlarmPayloadPrefix,
        ) ??
        false;

    if (raw == null) {
      _stopTicker();
      if (!isClosed) {
        emit(
          state.copyWith(
            clearSession: true,
            clearTickNow: true,
            shouldShowAlarmScreen: false,
            pendingExternalCompletion: pendingCompletion,
          ),
        );
      }
      return;
    }

    ActiveTaskSession session;
    try {
      session = ActiveTaskSession.fromJson(raw);
    } catch (e, s) {
      'Corrupt active task session cleared: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      await _repo.clearSession();
      return;
    }

    if (session.startedOnDeviceId.isEmpty) {
      session = session.copyWith(
        startedOnDeviceId: _deviceId,
        startedOnPlatform: _platformName,
      );
      await _repo.saveSession(session.toJson());
    }

    final now = _clock();
    final origin = _isOrigin(session);
    var showAlarm = origin && launchedFromAlarm;

    if (origin && launchedFromAlarm) {
      await _notifications.cancelActiveTaskCompletion();
    }

    if (origin && session.isExpiredAt(now)) {
      session = session.copyWith(hasCompleted: true);
      await _persist(session);
      if (session.completionAlert == TimerCompletionAlert.alarm) {
        showAlarm = true;
      }
    } else if (origin &&
        session.hasCompleted &&
        session.completionAlert == TimerCompletionAlert.alarm) {
      showAlarm = showAlarm || state.shouldShowAlarmScreen;
    }

    if (!isClosed) {
      emit(
        state.copyWith(
          session: session,
          tickNow: now,
          shouldShowAlarmScreen: showAlarm,
          pendingExternalCompletion: pendingCompletion,
        ),
      );
    }

    if (origin) {
      await _syncOngoingNotification(session);
    } else {
      await _notifications.cancelActiveTaskOngoing();
    }
    if (!session.isPaused && !session.hasCompleted) {
      _startTicker();
    } else {
      _stopTicker();
    }
  }

  // ── Commands (callable from any device) ───────────────────────────────

  /// Starts doing [taskTitle] on this device (replacing any previously active
  /// task so only one is ever active at a time).
  Future<void> startTask({
    required String taskId,
    required String taskTitle,
    required String dayKey,
    int? durationMinutes,
    TimerCompletionAlert completionAlert = TimerCompletionAlert.notification,
  }) async {
    final trimmed = taskTitle.trim();
    if (trimmed.isEmpty) return;

    await _ensureDeviceId();
    if (_allowOngoingNotification || _allowTimerAlerts) {
      await _notifications.requestPermissions();
    }

    final hasTimer = durationMinutes != null && durationMinutes > 0;
    if (_allowTimerAlerts &&
        hasTimer &&
        completionAlert == TimerCompletionAlert.alarm) {
      await _notifications.requestExactAlarmPermissionIfNeeded();
    }

    // Enforce single active task: stop prior ticker & commit optimistic state
    // synchronously before awaiting notification/persistence calls.
    _stopTicker();
    final seq = ++_mutationSeq;
    final now = _normalizedNow();
    final durationSecs = hasTimer ? durationMinutes * 60 : null;
    final targetEnd = durationSecs != null
        ? now.add(Duration(seconds: durationSecs))
        : null;

    final session = ActiveTaskSession(
      taskId: taskId,
      taskTitle: trimmed,
      dayKey: dayKey,
      startedAt: now,
      durationSeconds: durationSecs,
      targetEndAt: targetEnd,
      remainingSecondsWhenPaused: null,
      isPaused: false,
      completionAlert: completionAlert,
      hasCompleted: false,
      startedOnDeviceId: _deviceId,
      startedOnPlatform: _platformName,
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          session: session,
          tickNow: now,
          shouldShowAlarmScreen: false,
          action: state.action.toSuccess(data: session),
        ),
      );
    }
    _startTicker();

    await _alarmAudio.stopAlarmLoop();
    await _notifications.cancelActiveTaskCompletion();
    await _notifications.cancelActiveTaskOngoing();
    if (seq != _mutationSeq || isClosed) return;

    await _repo.saveSession(session.toJson());
    await _syncOngoingNotification(session);
    if (seq != _mutationSeq || isClosed) return;

    if (targetEnd != null) {
      await _scheduleCompletionAlert(session);
    }
    if (seq != _mutationSeq || isClosed) return;

    await _enqueueRemoteWrite(() => _pushRemote(session));
  }

  /// Pauses a running timed session and cancels its scheduled completion alert.
  Future<void> pauseTimer() async {
    final current = state.session;
    if (current == null ||
        !current.isTimed ||
        current.isPaused ||
        current.hasCompleted) {
      return;
    }

    final now = _normalizedNow();
    final rem = current.remainingDuration(now);
    final remSecs = (rem.inMilliseconds + 999) ~/ 1000;
    if (remSecs <= 0) {
      await _handleForegroundTimerExpired(current, now);
      return;
    }

    _stopTicker();
    final seq = ++_mutationSeq;
    final paused = current.copyWith(
      isPaused: true,
      targetEndAt: null,
      remainingSecondsWhenPaused: remSecs,
    );

    if (!isClosed) {
      emit(state.copyWith(session: paused, tickNow: now));
    }

    if (_isOrigin(paused)) {
      await _notifications.cancelActiveTaskCompletion();
      if (seq != _mutationSeq || isClosed) return;
      await _syncOngoingNotification(paused);
    }
    if (seq != _mutationSeq || isClosed) return;
    await _persist(paused);
  }

  /// Resumes a paused timed session and reschedules its completion alert.
  Future<void> resumeTimer() async {
    final current = state.session;
    if (current == null ||
        !current.isTimed ||
        !current.isPaused ||
        current.hasCompleted) {
      return;
    }

    final remSecs = current.remainingSecondsWhenPaused ?? 0;
    if (remSecs <= 0) return;

    final seq = ++_mutationSeq;
    final now = _normalizedNow();
    final nextEnd = now.add(Duration(seconds: remSecs));
    final resumed = current.copyWith(
      isPaused: false,
      targetEndAt: nextEnd,
      remainingSecondsWhenPaused: null,
    );

    if (!isClosed) {
      emit(state.copyWith(session: resumed, tickNow: now));
    }
    _startTicker();

    if (_isOrigin(resumed)) {
      await _syncOngoingNotification(resumed);
      if (seq != _mutationSeq || isClosed) return;
      await _scheduleCompletionAlert(resumed);
    }
    if (seq != _mutationSeq || isClosed) return;
    await _persist(resumed);
  }

  /// Extends the active timer by [extra] (also acts as Snooze when the timer
  /// has already completed).
  Future<void> extendTimer(Duration extra) async {
    final current = state.session;
    if (current == null || extra <= Duration.zero) return;

    final seq = ++_mutationSeq;
    final now = _normalizedNow();
    final extraSecs = extra.inSeconds;

    if (current.isPaused && current.isTimed && !current.hasCompleted) {
      final remSecs = (current.remainingSecondsWhenPaused ?? 0) + extraSecs;
      final totalSecs = (current.durationSeconds ?? 0) + extraSecs;
      final updated = current.copyWith(
        durationSeconds: totalSecs,
        remainingSecondsWhenPaused: remSecs,
      );
      if (!isClosed) {
        emit(state.copyWith(session: updated, tickNow: now));
      }
      if (_isOrigin(updated)) {
        await _syncOngoingNotification(updated);
      }
      if (seq != _mutationSeq || isClosed) return;
      await _persist(updated);
      return;
    }

    final DateTime nextEnd;
    final int nextTotalSecs;
    if (current.hasCompleted || !current.isTimed || current.targetEndAt == null) {
      nextEnd = now.add(extra);
      nextTotalSecs = extraSecs;
    } else {
      final baseEnd = current.targetEndAt!.isAfter(now)
          ? current.targetEndAt!
          : now;
      nextEnd = baseEnd.add(extra);
      nextTotalSecs = (current.durationSeconds ?? 0) + extraSecs;
    }

    final updated = current.copyWith(
      durationSeconds: nextTotalSecs,
      targetEndAt: nextEnd,
      remainingSecondsWhenPaused: null,
      isPaused: false,
      hasCompleted: false,
    );

    _stopTicker();
    if (!isClosed) {
      emit(
        state.copyWith(
          session: updated,
          tickNow: now,
          shouldShowAlarmScreen: false,
        ),
      );
    }
    _startTicker();

    if (_isOrigin(updated)) {
      await _alarmAudio.stopAlarmLoop();
      if (seq != _mutationSeq || isClosed) return;
      await _notifications.cancelActiveTaskCompletion();
      if (seq != _mutationSeq || isClosed) return;
      await _syncOngoingNotification(updated);
      if (seq != _mutationSeq || isClosed) return;
      await _scheduleCompletionAlert(updated);
    }
    if (seq != _mutationSeq || isClosed) return;
    await _persist(updated);
  }

  /// Switches the completion alert mode (`Notification` vs `Alarm`) live
  /// while a timed task is active.
  Future<void> updateCompletionAlert(TimerCompletionAlert nextAlert) async {
    final current = state.session;
    if (current == null || current.completionAlert == nextAlert) return;

    final seq = ++_mutationSeq;
    final updated = current.copyWith(completionAlert: nextAlert);

    if (!isClosed) {
      emit(state.copyWith(session: updated));
    }

    if (_isOrigin(updated) && updated.isTimed) {
      if (_allowTimerAlerts && nextAlert == TimerCompletionAlert.alarm) {
        await _notifications.requestExactAlarmPermissionIfNeeded();
        if (seq != _mutationSeq || isClosed) return;
      }
      if (!updated.isPaused &&
          !updated.hasCompleted &&
          updated.targetEndAt != null) {
        await _notifications.cancelActiveTaskCompletion();
        if (seq != _mutationSeq || isClosed) return;
        await _scheduleCompletionAlert(updated);
      }
    }
    if (seq != _mutationSeq || isClosed) return;
    await _persist(updated);
  }

  /// Stops the active session everywhere (this device, cloud, other devices).
  Future<void> stopSession() async {
    _mutationSeq++;
    _stopTicker();
    final uid = _uid;
    _remoteSeen = false;
    if (!isClosed) {
      emit(
        state.copyWith(
          clearSession: true,
          clearTickNow: true,
          shouldShowAlarmScreen: false,
        ),
      );
    }
    await _alarmAudio.stopAlarmLoop();
    await _notifications.cancelActiveTaskOngoing();
    await _notifications.cancelActiveTaskCompletion();
    await _repo.clearSession();
    if (uid != null) {
      await _enqueueRemoteWrite(() => _safeDeleteRemote(uid));
    }
  }

  /// Silences a ringing alarm and clears the active session.
  Future<void> stopAlarm() => stopSession();

  /// Starts the continuous native alarm loop when the current session is a
  /// completed Alarm-mode timer owned by this device. Also cancels the OS
  /// alarm notification so both sounds do not overlap.
  Future<void> startAlarmAudioIfRinging() async {
    final session = state.session;
    if (session == null ||
        !_isOrigin(session) ||
        session.completionAlert != TimerCompletionAlert.alarm ||
        !session.hasCompleted ||
        !_allowTimerAlerts) {
      return;
    }
    await _notifications.cancelActiveTaskCompletion();
    await _alarmAudio.startAlarmLoop();
  }

  /// Dismisses the alarm screen flag without stopping the session (used when
  /// closing the screen after snoozing or switching).
  void clearAlarmScreenFlag() {
    if (!isClosed && state.shouldShowAlarmScreen) {
      emit(state.copyWith(shouldShowAlarmScreen: false));
    }
  }

  void clearPendingExternalCompletion() {
    if (!isClosed && state.pendingExternalCompletion != null) {
      emit(state.copyWith(clearPendingExternalCompletion: true));
    }
  }

  /// Keeps the active session synchronized with Today's [UpcomingTask] list:
  /// - If the active task was checked off, unscheduled, or deleted, stops the session.
  /// - If its title was edited, updates the session & persistent notification.
  void syncWithTasks({
    required String dayKey,
    required List<UpcomingTask> tasks,
  }) {
    final current = state.session;
    if (current == null || current.dayKey != dayKey) return;

    UpcomingTask? match;
    for (final task in tasks) {
      if (task.id == current.taskId) {
        match = task;
        break;
      }
    }

    if (match == null || match.isCompleted || match.title.trim().isEmpty) {
      unawaited(stopSession());
      return;
    }

    final trimmedTitle = match.title.trim();
    if (trimmedTitle != current.taskTitle) {
      final renamed = current.copyWith(taskTitle: trimmedTitle);
      unawaited(_persistAndRefreshRenamed(renamed));
    }
  }

  Future<void> _persistAndRefreshRenamed(ActiveTaskSession renamed) async {
    final seq = ++_mutationSeq;
    if (!isClosed && state.session?.taskId == renamed.taskId) {
      emit(state.copyWith(session: renamed));
    }
    if (_isOrigin(renamed)) {
      await _syncOngoingNotification(renamed);
      if (seq != _mutationSeq || isClosed) return;
      if (renamed.isTimed &&
          !renamed.isPaused &&
          !renamed.hasCompleted &&
          renamed.targetEndAt != null) {
        await _scheduleCompletionAlert(renamed);
      }
    }
    if (seq != _mutationSeq || isClosed) return;
    await _persist(renamed);
  }

  /// Handles taps, dismissals, & action buttons from notifications. These only
  /// fire on the origin device because only it posts notifications.
  Future<void> handleNotificationResponse(NotificationResponse response) async {
    final actionId = response.actionId;
    final payload = response.payload ?? '';
    final current = state.session;

    if (response.notificationResponseType ==
        NotificationResponseType.notificationDismissed) {
      final isOngoing =
          response.id == LocalNotificationService.activeTaskOngoingId ||
          payload == LocalNotificationService.activeTaskOngoingPayload;
      if (isOngoing && current != null && _isOrigin(current)) {
        await _syncOngoingNotification(current);
      }
      return;
    }

    if (actionId == LocalNotificationService.actionMarkDone) {
      if (current != null) {
        final target = (taskId: current.taskId, dayKey: current.dayKey);
        await stopSession();
        if (!isClosed) {
          emit(state.copyWith(pendingExternalCompletion: target));
        }
      }
      return;
    }

    if (actionId == LocalNotificationService.actionStop) {
      await stopSession();
      return;
    }

    if (actionId == LocalNotificationService.actionSnooze5m) {
      await extendTimer(const Duration(minutes: 5));
      return;
    }

    if (actionId == LocalNotificationService.actionTogglePause) {
      if (current != null && current.isTimed) {
        if (current.isPaused) {
          await resumeTimer();
        } else {
          await pauseTimer();
        }
      }
      return;
    }

    // Tapped the alarm notification body directly -> open alarm screen
    if (payload.startsWith(
          LocalNotificationService.activeTaskAlarmPayloadPrefix,
        ) &&
        current != null &&
        _isOrigin(current)) {
      await _notifications.cancelActiveTaskCompletion();
      if (!isClosed) {
        emit(state.copyWith(shouldShowAlarmScreen: true));
      }
    }
  }

  void onAppPaused() {
    _stopTicker();
  }

  Future<void> onAppResumed() async {
    await restoreSession(force: true);
  }

  // ── Ticker ────────────────────────────────────────────────────────────

  void _startTicker() {
    if (!_enableTicker) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(_onTick());
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _onTick() async {
    if (isClosed) {
      _stopTicker();
      return;
    }
    final current = state.session;
    if (current == null || current.isPaused || current.hasCompleted) {
      _stopTicker();
      return;
    }

    final now = _normalizedNow();
    if (current.isExpiredAt(now)) {
      await _handleForegroundTimerExpired(current, now);
      return;
    }

    emit(state.copyWith(tickNow: now));
  }

  Future<void> _handleForegroundTimerExpired(
    ActiveTaskSession current,
    DateTime now,
  ) async {
    _stopTicker();
    final seq = ++_mutationSeq;
    final completed = current.copyWith(hasCompleted: true);

    // Non-origin devices only mirror the finished state; they never ring.
    if (!_isOrigin(completed)) {
      if (!isClosed) {
        emit(state.copyWith(session: completed, tickNow: now));
      }
      return;
    }

    final isAlarm = completed.completionAlert == TimerCompletionAlert.alarm;
    final shouldAlertAlarm = isAlarm && _allowTimerAlerts;
    if (!isClosed) {
      emit(
        state.copyWith(
          session: completed,
          tickNow: now,
          shouldShowAlarmScreen: shouldAlertAlarm,
        ),
      );
    }

    await _syncOngoingNotification(completed);
    if (seq != _mutationSeq || isClosed) return;

    if (shouldAlertAlarm) {
      HapticFeedback.heavyImpact();
      await _notifications.cancelActiveTaskCompletion();
      if (seq != _mutationSeq || isClosed) return;
      await _alarmAudio.startAlarmLoop();
    } else {
      HapticFeedback.mediumImpact();
    }
    if (seq != _mutationSeq || isClosed) return;

    await _persist(completed);
  }

  Future<void> _syncOngoingNotification(ActiveTaskSession session) {
    if (!_allowOngoingNotification) {
      return _notifications.cancelActiveTaskOngoing();
    }
    final pausedLabel = session.isPaused
        ? ActiveTaskSession.formatCountdown(
            Duration(seconds: session.remainingSecondsWhenPaused ?? 0),
          )
        : null;
    return _notifications.showActiveTaskOngoing(
      taskTitle: session.taskTitle,
      startedAt: session.startedAt,
      targetEndAt: session.targetEndAt,
      isTimed: session.isTimed,
      isPaused: session.isPaused,
      pausedRemainingLabel: pausedLabel,
      hasCompleted: session.hasCompleted,
    );
  }

  @override
  Future<void> close() {
    _stopTicker();
    unawaited(_alarmAudio.stopAlarmLoop());
    unawaited(_notificationSub?.cancel());
    unawaited(_remoteSub?.cancel());
    return super.close();
  }
}
