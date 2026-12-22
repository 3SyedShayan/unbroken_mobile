import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/core/lifecycle/sign_out_cleanup_registry.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/support/settings/domain/unfinished_tasks_action.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/cache/cache_service.dart';
import 'package:unbroken_mobile/services/firebase/sync_status_tracker.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

part 'state.dart';

class TasksCubit extends Cubit<TasksState> {
  static TasksCubit c(BuildContext context, [bool listen = false]) =>
      BlocProvider.of<TasksCubit>(context, listen: listen);

  static TasksCubit? maybeOf(BuildContext context, [bool listen = false]) {
    try {
      return BlocProvider.of<TasksCubit>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  final TasksRepo _repo;
  final LocalNotificationService _notifications;
  final CacheService _cacheService;
  final Duration _textDebounceDuration;
  final DateTime Function() _clock;

  StreamSubscription<List<Map<String, dynamic>>>? _tasksSub;
  String? _currentUid;
  String? get currentUid => _currentUid;
  final Set<String> _scheduledReminderTaskIds = {};

  bool _hasInitialSnapshot = false;
  bool get hasInitialSnapshot => _hasInitialSnapshot;

  Timer? _textDebounceTimer;
  ({String taskId, String title, UpcomingTask baseTask})? _pendingTitleCommit;
  String? _lastRolloverDayKey;
  bool _isMigratingLegacy = false;
  DaySettings _notificationSettings = const DaySettings();
  bool _hasSyncedNotificationSettings = false;

  TasksCubit({
    TasksRepo? repo,
    LocalNotificationService? notifications,
    CacheService? cacheService,
    Duration textDebounceDuration = const Duration(milliseconds: 750),
    DateTime Function()? clock,
  })  : _repo = repo ?? TasksRepo.ins,
        _notifications = notifications ?? LocalNotificationService.ins,
        _cacheService = cacheService ?? CacheService.ins,
        _textDebounceDuration = textDebounceDuration,
        _clock = clock ?? DateTime.now,
        super(TasksState.def()) {
    SignOutCleanupRegistry.ins.register(_clearOnSignOut);
  }

  Future<void> _clearOnSignOut() async {
    await flushPendingCommits();
    _textDebounceTimer?.cancel();
    _textDebounceTimer = null;
    _pendingTitleCommit = null;
    await _tasksSub?.cancel();
    _tasksSub = null;
    _currentUid = null;
    _hasInitialSnapshot = false;
    _lastRolloverDayKey = null;
    _isMigratingLegacy = false;
    _notificationSettings = const DaySettings();
    _hasSyncedNotificationSettings = false;
    final idsToCancel = Set<String>.from(_scheduledReminderTaskIds);
    _scheduledReminderTaskIds.clear();
    for (final id in idsToCancel) {
      await _notifications.cancelTaskReminder(id);
    }
    await _repo.clearSavedCategories();
    if (!isClosed) {
      emit(TasksState.def());
    }
  }

  void onAppResumed() {
    if (_currentUid != null) {
      startObserving(_currentUid!);
    }
  }

  void startObserving(String uid) {
    if (_currentUid == uid && _tasksSub != null) return;
    _currentUid = uid;
    _hasInitialSnapshot = false;
    _lastRolloverDayKey = null;
    _isMigratingLegacy = false;
    _notificationSettings = const DaySettings();
    _hasSyncedNotificationSettings = false;
    unawaited(_loadSavedCategories());

    unawaited(_tasksSub?.cancel());
    if (state.tasks.isEmpty && state.fetch.isDefault) {
      emit(state.copyWith(fetch: state.fetch.toLoading()));
    }

    _tasksSub = _repo.observeTasks(uid).listen(
      (rawList) {
        final byId = <String, UpcomingTask>{};
        for (final m in rawList) {
          try {
            final parsed = UpcomingTask.fromJson(m);
            byId[parsed.id] = parsed;
          } catch (e, s) {
            'Failed to parse upcoming task (${m['id']}): $e'.appLog(
              tag: 'TASKS',
              level: AppLogLevel.error,
              error: e,
              stackTrace: s,
            );
          }
        }
        final pending = _pendingTitleCommit;
        if (pending != null && byId.containsKey(pending.taskId)) {
          byId[pending.taskId] =
              byId[pending.taskId]!.copyWith(title: pending.title);
        }
        final tasks = byId.values.toList(growable: false);
        _hasInitialSnapshot = true;
        if (!isClosed) {
          emit(state.copyWith(
            tasks: tasks,
            fetch: state.fetch.toSuccess(data: tasks),
          ));
        }
        unawaited(_syncAllReminders(tasks));
      },
      onError: (Object e, StackTrace s) {
        'Error in observeTasks: $e'.appLog(
          tag: 'TASKS',
          level: AppLogLevel.error,
          error: e,
          stackTrace: s,
        );
        SyncStatusTracker.ins.reportError();
        if (!isClosed) {
          emit(state.copyWith(
            fetch: state.fetch.toFailed(
              fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
            ),
          ));
        }
      },
    );
  }

  Future<void> _loadSavedCategories() async {
    final loaded = await _repo.loadSavedCategories();
    if (loaded.isEmpty || isClosed) return;
    final merged = TaskCategory.mergeAvailable(
      [...state.savedCategories, ...loaded],
      state.tasks,
    );
    emit(state.copyWith(savedCategories: merged));
  }

  Future<void> rememberCategory(String raw) async {
    final clean = TaskCategory.sanitize(raw);
    if (clean == null) return;
    final key = TaskCategory.normalizeKey(clean);
    if (state.savedCategories.any((c) => TaskCategory.normalizeKey(c) == key)) {
      return;
    }
    final next = TaskCategory.mergeAvailable(
      [...state.savedCategories, clean],
      const [],
    );
    if (!isClosed) {
      emit(state.copyWith(savedCategories: next));
    }
    await _repo.saveCategories(next);
  }

  Future<UpcomingTask?> addTask({
    String? id,
    required String title,
    String? notes,
    String? scheduledDateKey,
    int? scheduledStartMinutes,
    DateTime? reminderAt,
    int? estimatedMinutes,
    String? category,
    String? rolledFromDayKey,
    String? sourceGoalId,
    bool isCompleted = false,
    DateTime? completedAt,
  }) async {
    final uid = _currentUid;
    if (uid == null) return null;
    await flushPendingCommits();

    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;

    final now = DateTime.now();
    final rawId = id?.trim();
    final taskId = (rawId != null && rawId.isNotEmpty)
        ? (rawId.length > 64 ? rawId.substring(0, 64) : rawId)
        : UpcomingTaskGrouper.generateTaskId();

    if (state.tasks.any((t) => t.id == taskId)) {
      return null;
    }

    final safeTitle = trimmed.length > 300 ? trimmed.substring(0, 300) : trimmed;
    final trimmedNotes = notes?.trim();
    final safeNotes = (trimmedNotes == null || trimmedNotes.isEmpty)
        ? null
        : (trimmedNotes.length > 1000
            ? trimmedNotes.substring(0, 1000)
            : trimmedNotes);
    final safeEstimate = TaskEstimate.sanitize(estimatedMinutes);
    final safeStartMinutes = DaySchedulePlanner.sanitizeStartMinutes(
      scheduledStartMinutes,
    );
    final safeCategory = TaskCategory.sanitize(category);
    final trimmedGoalId = sourceGoalId?.trim();
    final safeSourceGoalId = (trimmedGoalId == null || trimmedGoalId.isEmpty)
        ? null
        : (trimmedGoalId.length > 64
            ? trimmedGoalId.substring(0, 64)
            : trimmedGoalId);

    var nextSortOrder = 0;
    for (final existing in state.tasks) {
      if (existing.scheduledDateKey == scheduledDateKey &&
          existing.sortOrder >= nextSortOrder) {
        nextSortOrder = existing.sortOrder + 1;
      }
    }

    final task = UpcomingTask(
      id: taskId,
      title: safeTitle,
      notes: safeNotes,
      scheduledDateKey: scheduledDateKey,
      scheduledStartMinutes: safeStartMinutes,
      reminderAt: reminderAt,
      estimatedMinutes: safeEstimate,
      category: safeCategory,
      rolledFromDayKey: rolledFromDayKey,
      sourceGoalId: safeSourceGoalId,
      isCompleted: isCompleted,
      completedAt: isCompleted ? (completedAt ?? now) : null,
      sortOrder: nextSortOrder.clamp(0, 10000),
      createdAt: now,
      updatedAt: now,
    );

    final prevTasks = state.tasks;
    emit(state.copyWith(tasks: [...prevTasks, task]));
    if (safeCategory != null) {
      unawaited(rememberCategory(safeCategory));
    }

    try {
      await _repo.upsertTask(uid, task.toJson(), isUpdate: false);
      await _syncSingleReminder(task);
      return task;
    } catch (e, s) {
      'Failed to add task: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          tasks: prevTasks,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
      return null;
    }
  }

  Future<void> updateTask(
    UpcomingTask task, {
    String? title,
    String? notes,
    String? scheduledDateKey,
    int? scheduledStartMinutes,
    DateTime? reminderAt,
    int? estimatedMinutes,
    String? category,
    String? rolledFromDayKey,
    String? sourceGoalId,
    bool clearNotes = false,
    bool clearScheduledDate = false,
    bool clearScheduledStartMinutes = false,
    bool clearReminder = false,
    bool clearEstimatedMinutes = false,
    bool clearCategory = false,
    bool clearRolledFromDayKey = false,
    bool clearPushedToDay = false,
    bool clearSourceGoalId = false,
  }) async {
    final uid = _currentUid;
    if (uid == null) return;
    await flushPendingCommits();

    final latest = state.tasks.cast<UpcomingTask?>().firstWhere(
          (t) => t?.id == task.id,
          orElse: () => task,
        )!;

    final rawTitle = title ?? latest.title;
    final trimmedTitle = rawTitle.trim();
    if (trimmedTitle.isEmpty) return;
    final safeTitle =
        trimmedTitle.length > 300 ? trimmedTitle.substring(0, 300) : trimmedTitle;

    String? nextNotes;
    if (clearNotes) {
      nextNotes = null;
    } else if (notes != null) {
      final t = notes.trim();
      nextNotes = t.isEmpty ? null : (t.length > 1000 ? t.substring(0, 1000) : t);
    } else {
      nextNotes = latest.notes;
    }

    final nextDateKey =
        clearScheduledDate ? null : (scheduledDateKey ?? latest.scheduledDateKey);
    final nextStartMinutes = clearScheduledStartMinutes
        ? null
        : (scheduledStartMinutes != null
            ? DaySchedulePlanner.sanitizeStartMinutes(scheduledStartMinutes)
            : latest.scheduledStartMinutes);
    final nextReminderAt =
        clearReminder ? null : (reminderAt ?? latest.reminderAt);
    final nextEstimatedMinutes = clearEstimatedMinutes
        ? null
        : (estimatedMinutes != null
            ? TaskEstimate.sanitize(estimatedMinutes)
            : latest.estimatedMinutes);
    final nextCategory = clearCategory
        ? null
        : (category != null ? TaskCategory.sanitize(category) : latest.category);
    final nextRolledFromDayKey = clearRolledFromDayKey
        ? null
        : (rolledFromDayKey ?? latest.rolledFromDayKey);
    final nextPushedToDayKey =
        clearPushedToDay ? null : latest.pushedToDayKey;
    final String? nextSourceGoalId;
    if (clearSourceGoalId) {
      nextSourceGoalId = null;
    } else if (sourceGoalId != null) {
      final t = sourceGoalId.trim();
      nextSourceGoalId =
          t.isEmpty ? null : (t.length > 64 ? t.substring(0, 64) : t);
    } else {
      nextSourceGoalId = latest.sourceGoalId;
    }

    final updated = latest.copyWith(
      title: safeTitle,
      notes: nextNotes,
      scheduledDateKey: nextDateKey,
      scheduledStartMinutes: nextStartMinutes,
      reminderAt: nextReminderAt,
      estimatedMinutes: nextEstimatedMinutes,
      category: nextCategory,
      rolledFromDayKey: nextRolledFromDayKey,
      pushedToDayKey: nextPushedToDayKey,
      sourceGoalId: nextSourceGoalId,
      updatedAt: DateTime.now(),
    );

    final prevTasks = state.tasks;
    emit(state.copyWith(
      tasks: [
        for (final t in prevTasks)
          if (t.id == updated.id) updated else t,
      ],
    ));
    if (nextCategory != null) {
      unawaited(rememberCategory(nextCategory));
    }

    try {
      await _repo.upsertTask(uid, updated.toJson(), isUpdate: true);
      await _syncSingleReminder(updated);
    } catch (e, s) {
      'Failed to update task: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          tasks: prevTasks,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
    }
  }

  Future<void> updateTaskTitleDebounced({
    required UpcomingTask task,
    required String title,
    bool pruneEmpty = true,
  }) async {
    if (_currentUid == null) return;
    if (_pendingTitleCommit != null &&
        _pendingTitleCommit!.taskId != task.id) {
      await flushPendingCommits();
    }

    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      if (!pruneEmpty) return;
      _textDebounceTimer?.cancel();
      _textDebounceTimer = null;
      _pendingTitleCommit = null;
      await deleteTask(task.id);
      return;
    }

    final rawText = pruneEmpty ? trimmed : title;
    final safeText =
        rawText.length > 300 ? rawText.substring(0, 300) : rawText;

    final current = state.tasks.cast<UpcomingTask?>().firstWhere(
          (t) => t?.id == task.id,
          orElse: () => task,
        )!;
    final optimistic = current.copyWith(
      title: safeText,
      updatedAt: DateTime.now(),
    );

    if (!isClosed) {
      emit(state.copyWith(
        tasks: [
          for (final t in state.tasks)
            if (t.id == task.id) optimistic else t,
        ],
      ));
    }

    _pendingTitleCommit = (
      taskId: task.id,
      title: safeText,
      baseTask: optimistic,
    );
    _textDebounceTimer?.cancel();
    _textDebounceTimer = Timer(_textDebounceDuration, () {
      unawaited(flushPendingCommits());
    });
  }

  Future<void> flushPendingCommits() async {
    _textDebounceTimer?.cancel();
    _textDebounceTimer = null;
    final pending = _pendingTitleCommit;
    _pendingTitleCommit = null;
    final uid = _currentUid;
    if (pending == null || uid == null) return;

    final trimmed = pending.title.trim();
    if (trimmed.isEmpty) {
      await deleteTask(pending.taskId);
      return;
    }
    final safeTitle =
        trimmed.length > 300 ? trimmed.substring(0, 300) : trimmed;

    final latest = state.tasks.cast<UpcomingTask?>().firstWhere(
          (t) => t?.id == pending.taskId,
          orElse: () => pending.baseTask,
        )!;
    final updated = latest.copyWith(
      title: safeTitle,
      updatedAt: DateTime.now(),
    );
    if (!isClosed) {
      emit(state.copyWith(
        tasks: [
          for (final t in state.tasks)
            if (t.id == updated.id) updated else t,
        ],
      ));
    }

    try {
      await _repo.upsertTask(uid, updated.toJson(), isUpdate: true);
      await _syncSingleReminder(updated);
    } catch (e, s) {
      'Failed to flush debounced task title: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<UpcomingTask?> toggleTask(
    UpcomingTask task, {
    DaySettings? settings,
    String? activeDayKey,
  }) async {
    final uid = _currentUid;
    if (uid == null) return null;
    await flushPendingCommits();

    final latest = state.tasks.cast<UpcomingTask?>().firstWhere(
          (t) => t?.id == task.id,
          orElse: () => task,
        )!;
    final nextDone = !latest.isCompleted;
    final now = DateTime.now();
    final updated = latest.copyWith(
      isCompleted: nextDone,
      completedAt: nextDone ? now : null,
      updatedAt: now,
    );

    if (settings != null &&
        settings.streakSounds &&
        activeDayKey != null &&
        latest.scheduledDateKey == activeDayKey) {
      final dayTasks = state.tasksForDay(activeDayKey);
      final wasCleared =
          dayTasks.isNotEmpty && dayTasks.every((t) => t.isCompleted);
      final willBeCleared = nextDone &&
          dayTasks.isNotEmpty &&
          dayTasks.every((t) => t.id == latest.id ? true : t.isCompleted);
      if (willBeCleared && !wasCleared) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      } else {
        SystemSound.play(SystemSoundType.click);
        HapticFeedback.lightImpact();
      }
    }

    final prevTasks = state.tasks;
    emit(state.copyWith(
      tasks: [
        for (final t in prevTasks)
          if (t.id == updated.id) updated else t,
      ],
    ));

    try {
      await _repo.upsertTask(uid, updated.toJson(), isUpdate: true);
      await _syncSingleReminder(updated);
      return nextDone ? updated : null;
    } catch (e, s) {
      'Failed to toggle task: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(tasks: prevTasks));
      }
      return null;
    }
  }

  /// Marks a task done by its canonical [taskId]. Safe to call from the
  /// active-task banner, alarm screen, or background notification sync.
  Future<UpcomingTask?> completeTaskById({
    required String taskId,
    DaySettings? settings,
    String? activeDayKey,
  }) async {
    await flushPendingCommits();
    UpcomingTask? target;
    for (final t in state.tasks) {
      if (t.id == taskId) {
        target = t;
        break;
      }
    }
    if (target == null || target.isCompleted) return null;
    return toggleTask(
      target,
      settings: settings,
      activeDayKey: activeDayKey ?? target.scheduledDateKey,
    );
  }

  /// Schedules [task] onto [dayKey] at [startMinutes], optionally updating its
  /// duration estimate and scheduling or clearing a start-time notification.
  Future<void> scheduleTaskBlock(
    UpcomingTask task, {
    required String dayKey,
    required int startMinutes,
    int? estimatedMinutes,
    bool clearEstimatedMinutes = false,
    required bool notifyAtStart,
    required int dayEndHour,
  }) async {
    final safeStart = DaySchedulePlanner.sanitizeStartMinutes(startMinutes);
    if (safeStart == null) return;
    final reminderAt = notifyAtStart
        ? DaySchedulePlanner.resolveStartDateTime(
            scheduledDateKey: dayKey,
            startMinutes: safeStart,
            dayEndHour: dayEndHour,
          )
        : null;
    await updateTask(
      task,
      scheduledDateKey: dayKey,
      scheduledStartMinutes: safeStart,
      estimatedMinutes: estimatedMinutes,
      clearEstimatedMinutes: clearEstimatedMinutes,
      reminderAt: reminderAt,
      clearReminder: !notifyAtStart,
      clearRolledFromDayKey: true,
      clearPushedToDay: true,
    );
  }

  /// Schedules [task] at [startMinutes] and applies [shifts] to subsequent
  /// tasks in sequence so no blocks overlap, preserving their notification flags.
  Future<void> scheduleTaskBlockWithShift({
    required UpcomingTask task,
    required String dayKey,
    required int startMinutes,
    int? estimatedMinutes,
    bool clearEstimatedMinutes = false,
    required bool notifyAtStart,
    required int dayEndHour,
    required List<AutoFillAssignment> shifts,
  }) async {
    await scheduleTaskBlock(
      task,
      dayKey: dayKey,
      startMinutes: startMinutes,
      estimatedMinutes: estimatedMinutes,
      clearEstimatedMinutes: clearEstimatedMinutes,
      notifyAtStart: notifyAtStart,
      dayEndHour: dayEndHour,
    );
    for (final item in shifts) {
      await scheduleTaskBlock(
        item.task,
        dayKey: dayKey,
        startMinutes: item.startMinutes,
        notifyAtStart: item.task.reminderAt != null,
        dayEndHour: dayEndHour,
      );
    }
  }

  /// Clears a task's time-block start time (and optionally its reminder).
  Future<void> clearTaskSchedule(
    UpcomingTask task, {
    bool clearReminder = true,
  }) async {
    await updateTask(
      task,
      clearScheduledStartMinutes: true,
      clearReminder: clearReminder,
    );
  }

  /// Places unscheduled incomplete tasks for [dayKey] sequentially into open
  /// gaps without forcing notifications. Returns the number of tasks scheduled.
  Future<int> autoFillDaySchedule({
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
  }) async {
    final dayTasks = state.tasksForDay(
      dayKey,
      dayEndHour: settings.dayEndHour,
    );
    final assignments = DaySchedulePlanner.computeAutoFill(
      dayTasks: dayTasks,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
    );
    for (final item in assignments) {
      final wasPassed = DaySchedulePlanner.isBlockPassed(
        task: item.task,
        now: now,
        settings: settings,
        isPlanningTomorrow: isPlanningTomorrow,
      );
      final shouldAutoNotify =
          settings.effectiveScheduledTaskNotificationsEnabled &&
          (item.task.reminderAt == null || wasPassed);
      final reminderAt = shouldAutoNotify
          ? DaySchedulePlanner.resolveStartDateTime(
              scheduledDateKey: dayKey,
              startMinutes: item.startMinutes,
              dayEndHour: settings.dayEndHour,
            )
          : null;
      await updateTask(
        item.task,
        scheduledStartMinutes: item.startMinutes,
        reminderAt: reminderAt,
      );
    }
    return assignments.length;
  }

  /// Moves [task] in-place onto [dayKey] (Today or Tomorrow) without duplicating it.
  Future<void> moveToDay(UpcomingTask task, String dayKey) async {
    final isMovingDay = task.scheduledDateKey != dayKey;
    await updateTask(
      task,
      scheduledDateKey: dayKey,
      clearScheduledStartMinutes: isMovingDay,
      clearReminder: isMovingDay && task.scheduledStartMinutes != null,
      clearRolledFromDayKey: true,
      clearPushedToDay: true,
    );
  }

  /// Moves all incomplete tasks in [tasks] that are not already on [dayKey]
  /// onto [dayKey] in place.
  Future<int> moveTasksToDay(List<UpcomingTask> tasks, String dayKey) async {
    var moved = 0;
    for (final task in tasks) {
      if (task.isCompleted || task.scheduledDateKey == dayKey) continue;
      await moveToDay(task, dayKey);
      moved += 1;
    }
    return moved;
  }

  /// Moves a Daily Task out of Today/Tomorrow into Tasks (Someday) in-place.
  Future<void> unscheduleFromToday(UpcomingTask task) async {
    await updateTask(
      task,
      clearScheduledDate: true,
      clearScheduledStartMinutes: true,
      clearReminder: task.scheduledStartMinutes != null,
      clearPushedToDay: true,
    );
  }

  Future<void> deleteTask(String taskId) async {
    final uid = _currentUid;
    if (uid == null) return;
    if (_pendingTitleCommit?.taskId == taskId) {
      _textDebounceTimer?.cancel();
      _textDebounceTimer = null;
      _pendingTitleCommit = null;
    } else {
      await flushPendingCommits();
    }

    final prevTasks = state.tasks;
    emit(state.copyWith(
      tasks: prevTasks.where((t) => t.id != taskId).toList(),
    ));

    try {
      await _repo.deleteTask(uid, taskId);
      await _notifications.cancelTaskReminder(taskId);
      _scheduledReminderTaskIds.remove(taskId);
    } catch (e, s) {
      'Failed to delete task: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(tasks: prevTasks));
      }
    }
  }

  Future<void> restoreTask(UpcomingTask task) async {
    final uid = _currentUid;
    if (uid == null) return;
    await flushPendingCommits();

    final prevTasks = state.tasks;
    if (!prevTasks.any((t) => t.id == task.id)) {
      emit(state.copyWith(tasks: [...prevTasks, task]));
    }

    try {
      await _repo.upsertTask(uid, task.toJson(), isUpdate: false);
      await _syncSingleReminder(task);
    } catch (e, s) {
      'Failed to restore task: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(tasks: prevTasks));
      }
    }
  }

  Future<void> clearCompleted({String? excludeDayKey}) async {
    final uid = _currentUid;
    if (uid == null) return;
    await flushPendingCommits();

    final completed = state.completedTasks
        .where((t) => excludeDayKey == null || t.scheduledDateKey != excludeDayKey)
        .toList(growable: false);
    if (completed.isEmpty) return;

    final completedIds = completed.map((t) => t.id).toList(growable: false);
    final completedSet = completedIds.toSet();
    final prevTasks = state.tasks;

    emit(state.copyWith(
      tasks: prevTasks.where((t) => !completedSet.contains(t.id)).toList(),
    ));

    try {
      await _repo.deleteTasks(uid, completedIds);
      for (final id in completedIds) {
        await _notifications.cancelTaskReminder(id);
        _scheduledReminderTaskIds.remove(id);
      }
    } catch (e, s) {
      'Failed to clear completed tasks: $e'.appLog(
        tag: 'TASKS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(tasks: prevTasks));
      }
    }
  }

  Future<void> markDayRolledOver(String dayKey) async {
    _lastRolloverDayKey = dayKey;
    final uid = _currentUid;
    if (uid != null) {
      unawaited(_cacheService.setLastDailyRolloverDayKey(uid, dayKey));
    }
  }

  /// Processes yesterday's unfinished tasks in-place on day rollover according to
  /// [settings.unfinishedTasksAction], snapshotting yesterday's completion state
  /// first via [onSnapshotDayBeforeRollover] so Progress & streaks remain exact.
  Future<void> applyDailyRollover({
    required DateTime asOf,
    required DaySettings settings,
    Future<void> Function(String fromDayKey, List<UpcomingTask> dayTasks)?
        onSnapshotDayBeforeRollover,
  }) async {
    final uid = _currentUid;
    final action = settings.unfinishedTasksAction;
    if (action == UnfinishedTasksAction.off ||
        uid == null ||
        settings.isDayEndedEarly(asOf) ||
        !_hasInitialSnapshot) {
      return;
    }

    final todayKey = settings.logicalDayKey(asOf);
    if (_lastRolloverDayKey == todayKey) return;
    final persistedDayKey = await _cacheService.getLastDailyRolloverDayKey(uid);
    if (persistedDayKey == todayKey) {
      _lastRolloverDayKey = todayKey;
      return;
    }

    await flushPendingCommits();

    final todayLogical = settings.logicalDay(asOf);
    final yesterday = DateTime(
      todayLogical.year,
      todayLogical.month,
      todayLogical.day - 1,
    );
    final yesterdayKey = DaySettings.dayKey(yesterday);

    final allYesterday = state.tasksForDay(yesterdayKey);
    final unfinished =
        allYesterday.where((t) => !t.isCompleted).toList(growable: false);

    if (unfinished.isEmpty) {
      await markDayRolledOver(todayKey);
      return;
    }

    if (onSnapshotDayBeforeRollover != null) {
      await onSnapshotDayBeforeRollover(yesterdayKey, allYesterday);
    }

    await markDayRolledOver(todayKey);

    for (final task in unfinished) {
      if (action == UnfinishedTasksAction.sendToTasks) {
        await updateTask(
          task,
          clearScheduledDate: true,
          clearScheduledStartMinutes: true,
          clearReminder: task.scheduledStartMinutes != null,
          rolledFromDayKey: yesterdayKey,
          clearPushedToDay: true,
        );
      } else if (action == UnfinishedTasksAction.rolloverToToday) {
        await updateTask(
          task,
          scheduledDateKey: todayKey,
          clearScheduledStartMinutes: true,
          clearReminder: task.scheduledStartMinutes != null,
          clearRolledFromDayKey: true,
          clearPushedToDay: true,
        );
      }
    }
  }

  /// Moves unfinished tasks on [fromDayKey] in-place when ending the day early.
  Future<void> carryOverUnfinishedTasks({
    required String fromDayKey,
    required String toDayKey,
    required UnfinishedTasksAction action,
  }) async {
    if (_currentUid == null ||
        fromDayKey == toDayKey ||
        action == UnfinishedTasksAction.off) {
      return;
    }
    await flushPendingCommits();

    final unfinished = state
        .tasksForDay(fromDayKey)
        .where((t) => !t.isCompleted)
        .toList(growable: false);
    if (unfinished.isEmpty) return;

    for (final task in unfinished) {
      if (action == UnfinishedTasksAction.sendToTasks) {
        await updateTask(
          task,
          clearScheduledDate: true,
          clearScheduledStartMinutes: true,
          clearReminder: task.scheduledStartMinutes != null,
          rolledFromDayKey: fromDayKey,
          clearPushedToDay: true,
        );
      } else if (action == UnfinishedTasksAction.rolloverToToday) {
        await updateTask(
          task,
          scheduledDateKey: toDayKey,
          clearScheduledStartMinutes: true,
          clearReminder: task.scheduledStartMinutes != null,
          clearRolledFromDayKey: true,
          clearPushedToDay: true,
        );
      }
    }
  }

  /// One-time idempotent migration importing unlinked legacy `focus` items into
  /// `upcoming_tasks` for [targetDayKeys] and promoting legacy `pushedToDayKey` tasks.
  Future<void> migrateLegacyFocusTasks({
    required List<DailyFocus> focusList,
    required List<String> targetDayKeys,
  }) async {
    final uid = _currentUid;
    if (uid == null || !_hasInitialSnapshot || _isMigratingLegacy) return;

    _isMigratingLegacy = true;
    try {
      final alreadyMigrated =
          await _cacheService.hasMigratedLegacyDailyTasks(uid);
      if (alreadyMigrated) return;

      final targetSet = targetDayKeys.toSet();
      final legacyPushed = state.tasks
          .where(
            (t) =>
                !t.isCompleted &&
                t.pushedToDayKey != null &&
                targetSet.contains(t.pushedToDayKey) &&
                t.scheduledDateKey != t.pushedToDayKey,
          )
          .toList(growable: false);
      for (final task in legacyPushed) {
        await moveToDay(task, task.pushedToDayKey!);
      }

      final now = DateTime.now();
      for (final dayKey in targetDayKeys) {
        DailyFocus? focus;
        for (final f in focusList) {
          if (f.logicalDayKey == dayKey) {
            focus = f;
            break;
          }
        }
        if (focus == null) continue;

        for (final item in focus.itemsList) {
          final trimmed = item.text.trim();
          if (trimmed.isEmpty) continue;

          UpcomingTask? matched;
          final sourceId = item.sourceTaskId?.trim();
          if (sourceId != null && sourceId.isNotEmpty) {
            for (final t in state.tasks) {
              if (t.id == sourceId) {
                matched = t;
                break;
              }
            }
          }
          if (matched == null) {
            for (final t in state.tasks) {
              if (t.id == item.id) {
                matched = t;
                break;
              }
            }
          }
          if (matched == null) {
            final lower = trimmed.toLowerCase();
            for (final t in state.tasks) {
              if (t.scheduledDateKey == dayKey &&
                  t.title.trim().toLowerCase() == lower) {
                matched = t;
                break;
              }
            }
          }

          if (matched != null) {
            if (matched.scheduledDateKey != dayKey) {
              await moveToDay(matched, dayKey);
            }
            if (item.done && !matched.isCompleted) {
              await completeTaskById(taskId: matched.id, activeDayKey: dayKey);
            }
            continue;
          }

          final rawDetId = 'legacy_${dayKey}_${item.id}';
          final deterministicId =
              rawDetId.length > 64 ? rawDetId.substring(0, 64) : rawDetId;
          if (state.tasks.any((t) => t.id == deterministicId)) continue;

          await addTask(
            id: deterministicId,
            title: trimmed,
            scheduledDateKey: dayKey,
            estimatedMinutes: item.estimatedMinutes,
            isCompleted: item.done,
            completedAt: item.done ? now : null,
          );
        }
      }

      await _cacheService.setMigratedLegacyDailyTasks(uid);
    } finally {
      _isMigratingLegacy = false;
    }
  }

  Future<void> syncNotificationPreferences(DaySettings settings) async {
    if (_hasSyncedNotificationSettings &&
        _notificationSettings.notificationsEnabled ==
            settings.notificationsEnabled &&
        _notificationSettings.scheduledTaskNotificationsEnabled ==
            settings.scheduledTaskNotificationsEnabled &&
        _notificationSettings.taskRemindersEnabled ==
            settings.taskRemindersEnabled &&
        _notificationSettings.dayEndHour == settings.dayEndHour) {
      return;
    }
    _notificationSettings = settings;
    _hasSyncedNotificationSettings = true;
    await _syncAllReminders(state.tasks);
  }

  DateTime? _effectiveReminderAt(UpcomingTask task) {
    final rem = task.reminderAt;
    if (task.isCompleted || rem == null) return null;

    final startMins = DaySchedulePlanner.sanitizeStartMinutes(
      task.scheduledStartMinutes,
    );
    final resolvedStart = (startMins != null && task.scheduledDateKey != null)
        ? DaySchedulePlanner.resolveStartDateTime(
            scheduledDateKey: task.scheduledDateKey,
            startMinutes: startMins,
            dayEndHour: _notificationSettings.dayEndHour,
          )
        : null;
    final isScheduledStartAlert =
        resolvedStart != null && rem.isAtSameMomentAs(resolvedStart);
    if (isScheduledStartAlert) {
      return _notificationSettings.effectiveScheduledTaskNotificationsEnabled
          ? rem
          : null;
    }
    return _notificationSettings.effectiveTaskRemindersEnabled ? rem : null;
  }

  String? _reminderCustomBody(UpcomingTask task) {
    final startMinutes = DaySchedulePlanner.sanitizeStartMinutes(
      task.scheduledStartMinutes,
    );
    if (startMinutes == null) return null;
    final hasNotes = (task.notes ?? '').trim().isNotEmpty;
    if (hasNotes) return null;
    final est = TaskEstimate.sanitize(task.estimatedMinutes);
    if (est != null) {
      return 'Time to start · ${TaskEstimate.format(est)} block — tap to begin.';
    }
    return 'Scheduled for ${DaySchedulePlanner.formatTimeOfDay(startMinutes)} — tap to begin.';
  }

  Future<void> _syncSingleReminder(UpcomingTask task) async {
    final reminderAt = _effectiveReminderAt(task);
    if (reminderAt != null && reminderAt.isAfter(_clock())) {
      await _notifications.scheduleTaskReminder(
        taskId: task.id,
        title: task.title,
        scheduledAt: reminderAt,
        notes: task.notes,
        customBody: _reminderCustomBody(task),
      );
      _scheduledReminderTaskIds.add(task.id);
    } else {
      await _notifications.cancelTaskReminder(task.id);
      _scheduledReminderTaskIds.remove(task.id);
    }
  }

  Future<void> _syncAllReminders(List<UpcomingTask> tasks) async {
    final now = _clock();
    final nextIds = <String>{};

    for (final task in tasks) {
      final rem = _effectiveReminderAt(task);
      if (rem != null && rem.isAfter(now)) {
        nextIds.add(task.id);
        await _notifications.scheduleTaskReminder(
          taskId: task.id,
          title: task.title,
          scheduledAt: rem,
          notes: task.notes,
          customBody: _reminderCustomBody(task),
        );
      }
    }

    final staleIds = _scheduledReminderTaskIds.difference(nextIds);
    for (final id in staleIds) {
      await _notifications.cancelTaskReminder(id);
    }

    _scheduledReminderTaskIds
      ..clear()
      ..addAll(nextIds);
  }

  @override
  Future<void> close() {
    _textDebounceTimer?.cancel();
    _textDebounceTimer = null;
    unawaited(flushPendingCommits());
    unawaited(_tasksSub?.cancel());
    return super.close();
  }
}
