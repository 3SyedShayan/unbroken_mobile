part of 'day_plan.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final DateTime Function()? nowBuilder;
  final ScrollController timelineController = ScrollController();

  Timer? _clockTimer;
  String? _selectedTaskId;
  String? _selectedHabitId;
  bool _showEarlierHours = false;
  bool _didInitialScroll = false;
  bool _scrollScheduled = false;
  bool _isOpeningStartDoingSheet = false;

  _ScreenState({this.nowBuilder}) {
    if (nowBuilder == null) {
      _clockTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => notifyListeners(),
      );
    }
  }

  String? get selectedTaskId => _selectedTaskId;
  String? get selectedHabitId => _selectedHabitId;
  bool get showEarlierHours => _showEarlierHours;

  void selectTask(String? id) {
    if (_selectedTaskId == id && _selectedHabitId == null) return;
    _selectedTaskId = id;
    if (id != null) _selectedHabitId = null;
    notifyListeners();
  }

  void selectHabit(String? id) {
    if (_selectedHabitId == id && _selectedTaskId == null) return;
    _selectedHabitId = id;
    if (id != null) _selectedTaskId = null;
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedTaskId == null && _selectedHabitId == null) return;
    _selectedTaskId = null;
    _selectedHabitId = null;
    notifyListeners();
  }

  void toggleEarlierHours() {
    _showEarlierHours = !_showEarlierHours;
    notifyListeners();
  }

  void scheduleInitialScroll({
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    required List<UpcomingTask> dayTasks,
    List<Habit> scheduledHabits = const [],
  }) {
    if (_didInitialScroll || _scrollScheduled) return;
    _scrollScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_didInitialScroll || !timelineController.hasClients) return;
      _didInitialScroll = true;

      if (!isPlanningTomorrow && !_showEarlierHours) {
        return;
      }

      int anchorOffsetMinutes;
      if (isPlanningTomorrow) {
        final taskStarts = dayTasks
            .map(
              (t) => DaySchedulePlanner.sanitizeStartMinutes(
                t.scheduledStartMinutes,
              ),
            )
            .whereType<int>();
        final habitStarts = scheduledHabits
            .map(
              (h) => DaySchedulePlanner.sanitizeStartMinutes(
                h.scheduledStartMinutes,
              ),
            )
            .whereType<int>();
        final firstScheduled = [
          ...taskStarts,
          ...habitStarts,
        ]
            .map(
              (m) => DaySchedulePlanner.logicalOffsetMinutes(
                m,
                dayEndHour: settings.dayEndHour,
              ),
            )
            .fold<int?>(
              null,
              (minVal, v) => minVal == null || v < minVal ? v : minVal,
            );
        anchorOffsetMinutes =
            firstScheduled ??
            DaySchedulePlanner.logicalOffsetMinutes(
              settings.sleepTimeMinutes == settings.wakeTimeMinutes
                  ? 9 * 60
                  : settings.wakeTimeMinutes,
              dayEndHour: settings.dayEndHour,
            );
      } else {
        final nowMinutes = now.hour * 60 + now.minute;
        anchorOffsetMinutes = DaySchedulePlanner.logicalOffsetMinutes(
          nowMinutes,
          dayEndHour: settings.dayEndHour,
        );
      }

      final anchorHour = (anchorOffsetMinutes / 60.0).floor();
      final targetHour = (anchorHour - 1).clamp(0, 18);
      final targetOffset = (targetHour * _TimelineGrid.hourHeight).clamp(
        0.0,
        timelineController.position.maxScrollExtent,
      );
      timelineController.jumpTo(targetOffset);
    });
  }

  Future<void> placeSelectedHabitAt(
    BuildContext context, {
    required Habit habit,
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required int hourWallMinutes,
    required int preferredOffsetInHour,
    required DateTime now,
    required DaySettings settings,
  }) async {
    final dur = DaySchedulePlanner.effectiveHabitDurationMinutes(habit);
    final resolved =
        DaySchedulePlanner.resolveFreeStartInHour(
          dayTasks: dayTasks,
          scheduledHabits: scheduledHabits,
          completedHabitIds: completedHabitIds,
          excludeHabitId: habit.id,
          hourWallMinutes: hourWallMinutes,
          preferredOffsetInHour: preferredOffsetInHour,
          durationMinutes: dur,
          now: now,
          settings: settings,
          isPlanningTomorrow: true,
        ) ??
        ((hourWallMinutes + preferredOffsetInHour) % 1440);

    _selectedHabitId = null;
    notifyListeners();
    final shouldRemind = settings.effectiveHabitRemindersEnabled;
    if (shouldRemind) {
      unawaited(LocalNotificationService.ins.requestPermissions());
      unawaited(
        LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
      );
    }
    await HabitsCubit.c(context).scheduleHabit(
      habit,
      startMinutes: resolved,
      reminderEnabled: shouldRemind,
    );
  }

  Future<void> placeSelectedTaskAt(
    BuildContext context, {
    required UpcomingTask task,
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required String dayKey,
    required int hourWallMinutes,
    required int preferredOffsetInHour,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
  }) async {
    final dur = DaySchedulePlanner.effectiveDurationMinutes(task);
    final resolved = DaySchedulePlanner.resolveFreeStartInHour(
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      hourWallMinutes: hourWallMinutes,
      preferredOffsetInHour: preferredOffsetInHour,
      durationMinutes: dur,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      excludeTaskId: task.id,
    );

    if (resolved == null) {
      final hourEndOffset =
          DaySchedulePlanner.logicalOffsetMinutes(
            hourWallMinutes,
            dayEndHour: settings.dayEndHour,
          ) +
          60;
      final nowOffset = DaySchedulePlanner.logicalOffsetMinutes(
        now.hour * 60 + now.minute,
        dayEndHour: settings.dayEndHour,
      );
      if (!isPlanningTomorrow && hourEndOffset <= nowOffset) {
        SnackbarService.instance.showInfo(
          'That time has already passed',
          context: context,
        );
        return;
      }

      final nextFree = DaySchedulePlanner.findNextFreeSlot(
        dayTasks: dayTasks,
        scheduledHabits: scheduledHabits,
        completedHabitIds: completedHabitIds,
        fromWallMinutes: hourWallMinutes,
        durationMinutes: dur,
        now: now,
        settings: settings,
        isPlanningTomorrow: isPlanningTomorrow,
        excludeTaskId: task.id,
      );
      if (nextFree == null) {
        SnackbarService.instance.showInfo(
          'No open time slots left today',
          context: context,
        );
        return;
      }
      final nextLabel = DaySchedulePlanner.formatTimeOfDay(nextFree);
      SnackbarService.instance.showInfo(
        'That hour is busy · Next free slot: $nextLabel',
        context: context,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Place at $nextLabel',
          textColor: Colors.white,
          onPressed: () => _placeWithSleepCheck(
            context,
            task: task,
            dayKey: dayKey,
            startMinutes: nextFree,
            durationMinutes: dur,
            now: now,
            settings: settings,
            isPlanningTomorrow: isPlanningTomorrow,
          ),
        ),
      );
      return;
    }

    await _placeWithSleepCheck(
      context,
      task: task,
      dayKey: dayKey,
      startMinutes: resolved,
      durationMinutes: dur,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
    );
  }

  Future<void> _placeWithSleepCheck(
    BuildContext context, {
    required UpcomingTask task,
    required String dayKey,
    required int startMinutes,
    required int durationMinutes,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
  }) async {
    if (DaySchedulePlanner.overlapsSleepTime(
      startMinutes: startMinutes,
      durationMinutes: durationMinutes,
      settings: settings,
    )) {
      final confirmed = await _showSleepOverrideSheet(
        context,
        startMinutes: startMinutes,
        sleepWindowLabel: DaySchedulePlanner.formatSleepWindow(settings),
      );
      if (!confirmed || !context.mounted) return;
    }

    _selectedTaskId = null;
    notifyListeners();
    final isAlreadyScheduled =
        DaySchedulePlanner.sanitizeStartMinutes(task.scheduledStartMinutes) !=
        null;
    final wasPassed = DaySchedulePlanner.isBlockPassed(
      task: task,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
    );
    final shouldNotify =
        settings.effectiveScheduledTaskNotificationsEnabled &&
        (!isAlreadyScheduled || wasPassed || task.reminderAt != null);
    if (shouldNotify) {
      unawaited(LocalNotificationService.ins.requestPermissions());
      unawaited(
        LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
      );
    }
    await TasksCubit.c(context).scheduleTaskBlock(
      task,
      dayKey: dayKey,
      startMinutes: startMinutes,
      notifyAtStart: shouldNotify,
      dayEndHour: settings.dayEndHour,
    );
  }

  Future<bool> _showSleepOverrideSheet(
    BuildContext context, {
    required int startMinutes,
    required String sleepWindowLabel,
  }) async {
    final result = await showAppModalSheet<bool>(
      context,
      builder: (_) => _SleepOverrideSheet(
        startMinutes: startMinutes,
        sleepWindowLabel: sleepWindowLabel,
      ),
    );
    return result == true;
  }

  void openScheduleSheet(
    BuildContext context, {
    required UpcomingTask task,
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    int? initialStartMinutes,
  }) {
    final tasksCubit = TasksCubit.c(context);
    showTaskScheduleSheet(
      context,
      task: task,
      dayTasks: dayTasks,
      dayKey: dayKey,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      initialStartMinutes: initialStartMinutes,
      onSave: ({
        required int startMinutes,
        int? estimatedMinutes,
        required bool notifyAtStart,
      }) {
        tasksCubit.scheduleTaskBlock(
          task,
          dayKey: dayKey,
          startMinutes: startMinutes,
          estimatedMinutes: estimatedMinutes,
          clearEstimatedMinutes: estimatedMinutes == null,
          notifyAtStart: notifyAtStart,
          dayEndHour: settings.dayEndHour,
        );
      },
      onSaveWithShift: ({
        required int startMinutes,
        int? estimatedMinutes,
        required bool notifyAtStart,
        required List<AutoFillAssignment> shifts,
      }) {
        tasksCubit.scheduleTaskBlockWithShift(
          task: task,
          dayKey: dayKey,
          startMinutes: startMinutes,
          estimatedMinutes: estimatedMinutes,
          clearEstimatedMinutes: estimatedMinutes == null,
          notifyAtStart: notifyAtStart,
          dayEndHour: settings.dayEndHour,
          shifts: shifts,
        );
      },
      onClearSchedule: () {
        tasksCubit.clearTaskSchedule(task);
      },
    );
  }

  void openHabitScheduleSheet(
    BuildContext context, {
    required Habit habit,
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required DateTime now,
    required DaySettings settings,
    int? initialStartMinutes,
  }) {
    final habitsCubit = HabitsCubit.c(context);
    showHabitScheduleSheet(
      context,
      habitName: habit.name,
      emoji: habit.emoji,
      accentColor: habit.color,
      excludeHabitId: habit.id,
      initialStartMinutes: initialStartMinutes ?? habit.scheduledStartMinutes,
      initialEstimatedMinutes: habit.estimatedMinutes,
      initialReminderEnabled: habit.reminderEnabled,
      isAlreadyScheduled: habit.isScheduled,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      now: now,
      settings: settings,
      onSave: ({
        required int startMinutes,
        int? estimatedMinutes,
        required bool reminderEnabled,
      }) {
        habitsCubit.scheduleHabit(
          habit,
          startMinutes: startMinutes,
          estimatedMinutes: estimatedMinutes,
          clearEstimatedMinutes: estimatedMinutes == null,
          reminderEnabled: reminderEnabled,
        );
      },
      onClearSchedule: () => habitsCubit.clearHabitSchedule(habit),
    );
  }

  void toggleHabitCheckIn(
    BuildContext context, {
    required Habit habit,
    required DateTime now,
    required DateTime activeDay,
    required DateTime naturalToday,
    required bool isPlanningTomorrow,
    required DaySettings settings,
  }) {
    if (isPlanningTomorrow) {
      SnackbarService.instance.showInfo(
        'Habits for ${DateFormat('EEEE').format(activeDay)} unlock at ${_formatDayEndHour(settings.dayEndHour)}.',
        context: context,
      );
      return;
    }
    HabitsCubit.c(context).toggleCheckInForDay(
      habit: habit,
      day: activeDay,
      settings: settings,
      now: now,
    );
  }

  String _formatDayEndHour(int hour) {
    final normalized = hour % 24;
    if (normalized == 0) return '12:00 AM';
    if (normalized < 12) return '$normalized:00 AM';
    if (normalized == 12) return '12:00 PM';
    return '${normalized - 12}:00 PM';
  }

  void openSlotQuickPick(
    BuildContext context, {
    required int hourWallMinutes,
    required int preferredOffsetInHour,
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required List<Habit> unscheduledHabits,
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    List<UpcomingTask> passedTasks = const [],
    required List<UpcomingTask> unscheduledTasks,
  }) {
    final resolved = DaySchedulePlanner.resolveFreeStartInHour(
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      hourWallMinutes: hourWallMinutes,
      preferredOffsetInHour: preferredOffsetInHour,
      durationMinutes: DaySchedulePlanner.defaultBlockDurationMinutes,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
    );

    var targetSlot = resolved;
    if (targetSlot == null) {
      final hourEndOffset =
          DaySchedulePlanner.logicalOffsetMinutes(
            hourWallMinutes,
            dayEndHour: settings.dayEndHour,
          ) +
          60;
      final nowOffset = DaySchedulePlanner.logicalOffsetMinutes(
        now.hour * 60 + now.minute,
        dayEndHour: settings.dayEndHour,
      );
      if (!isPlanningTomorrow && hourEndOffset <= nowOffset) {
        SnackbarService.instance.showInfo(
          'That time has already passed',
          context: context,
        );
        return;
      }

      targetSlot = DaySchedulePlanner.findNextFreeSlot(
        dayTasks: dayTasks,
        scheduledHabits: scheduledHabits,
        completedHabitIds: completedHabitIds,
        fromWallMinutes: hourWallMinutes,
        durationMinutes: DaySchedulePlanner.defaultBlockDurationMinutes,
        now: now,
        settings: settings,
        isPlanningTomorrow: isPlanningTomorrow,
      );
      if (targetSlot == null) {
        SnackbarService.instance.showInfo(
          'No open time slots left today',
          context: context,
        );
        return;
      }
    }

    _openSlotSheetAt(
      context,
      slotMinutes: targetSlot,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      unscheduledHabits: unscheduledHabits,
      dayKey: dayKey,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      passedTasks: passedTasks,
      unscheduledTasks: unscheduledTasks,
    );
  }

  void openAddFromTray(
    BuildContext context, {
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required List<Habit> unscheduledHabits,
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    List<UpcomingTask> passedTasks = const [],
    required List<UpcomingTask> unscheduledTasks,
  }) {
    final preferred = DaySchedulePlanner.nextQuickSlotMinutes(
      now: now,
      isPlanningTomorrow: isPlanningTomorrow,
      tomorrowDefaultStartMinutes: settings.wakeTimeMinutes,
    );
    final free =
        DaySchedulePlanner.findNextFreeSlot(
          dayTasks: dayTasks,
          scheduledHabits: scheduledHabits,
          completedHabitIds: completedHabitIds,
          fromWallMinutes: preferred,
          durationMinutes: DaySchedulePlanner.defaultBlockDurationMinutes,
          now: now,
          settings: settings,
          isPlanningTomorrow: isPlanningTomorrow,
          respectSleepLimit: true,
        ) ??
        DaySchedulePlanner.findNextFreeSlot(
          dayTasks: dayTasks,
          scheduledHabits: scheduledHabits,
          completedHabitIds: completedHabitIds,
          fromWallMinutes: preferred,
          durationMinutes: DaySchedulePlanner.defaultBlockDurationMinutes,
          now: now,
          settings: settings,
          isPlanningTomorrow: isPlanningTomorrow,
        );
    if (free == null) {
      SnackbarService.instance.showInfo(
        'No open time slots left today',
        context: context,
      );
      return;
    }
    _openSlotSheetAt(
      context,
      slotMinutes: free,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      unscheduledHabits: unscheduledHabits,
      dayKey: dayKey,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      passedTasks: passedTasks,
      unscheduledTasks: unscheduledTasks,
    );
  }

  void _openSlotSheetAt(
    BuildContext context, {
    required int slotMinutes,
    required List<UpcomingTask> dayTasks,
    required List<Habit> scheduledHabits,
    required Set<String> completedHabitIds,
    required List<Habit> unscheduledHabits,
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    List<UpcomingTask> passedTasks = const [],
    required List<UpcomingTask> unscheduledTasks,
  }) {
    final tasksCubit = TasksCubit.c(context);
    final habitsCubit = HabitsCubit.c(context);
    final isSleepSlot = DaySchedulePlanner.isStartInSleepTime(
      startMinutes: slotMinutes,
      settings: settings,
    );

    _showSlotQuickPickSheet(
      context,
      slotMinutes: slotMinutes,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      unscheduledHabits: unscheduledHabits,
      settings: settings,
      isSleepSlot: isSleepSlot,
      passedTasks: passedTasks,
      unscheduledTasks: unscheduledTasks,
      onPickExisting: (task, notifyAtStart) {
        tasksCubit.scheduleTaskBlock(
          task,
          dayKey: dayKey,
          startMinutes: slotMinutes,
          notifyAtStart: notifyAtStart,
          dayEndHour: settings.dayEndHour,
        );
      },
      onPickHabit: (habit) {
        final shouldRemind = settings.effectiveHabitRemindersEnabled;
        if (shouldRemind) {
          unawaited(LocalNotificationService.ins.requestPermissions());
          unawaited(
            LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
          );
        }
        habitsCubit.scheduleHabit(
          habit,
          startMinutes: slotMinutes,
          reminderEnabled: shouldRemind,
        );
      },
      onResolveConflictExisting: (task) {
        openScheduleSheet(
          context,
          task: task,
          dayTasks: dayTasks,
          scheduledHabits: scheduledHabits,
          completedHabitIds: completedHabitIds,
          dayKey: dayKey,
          now: now,
          settings: settings,
          isPlanningTomorrow: isPlanningTomorrow,
          initialStartMinutes: slotMinutes,
        );
      },
      onResolveConflictHabit: (habit) {
        openHabitScheduleSheet(
          context,
          habit: habit,
          dayTasks: dayTasks,
          scheduledHabits: scheduledHabits,
          completedHabitIds: completedHabitIds,
          now: now,
          settings: settings,
          initialStartMinutes: slotMinutes,
        );
      },
      onCreateNew: (title, estimatedMinutes, notifyAtStart) {
        final reminderAt = notifyAtStart
            ? DaySchedulePlanner.resolveStartDateTime(
                scheduledDateKey: dayKey,
                startMinutes: slotMinutes,
                dayEndHour: settings.dayEndHour,
              )
            : null;
        tasksCubit.addTask(
          title: title,
          scheduledDateKey: dayKey,
          scheduledStartMinutes: slotMinutes,
          estimatedMinutes: estimatedMinutes,
          reminderAt: reminderAt,
        );
      },
    );
  }

  Future<void> runAutoFill(
    BuildContext context, {
    required String dayKey,
    required DateTime now,
    required DaySettings settings,
    required bool isPlanningTomorrow,
    List<Habit> scheduledHabits = const [],
    Set<String> completedHabitIds = const {},
  }) async {
    final tasksCubit = TasksCubit.c(context);
    final beforeTasks = tasksCubit.state
        .tasksForDay(dayKey, dayEndHour: settings.dayEndHour)
        .where(
          (t) =>
              !t.isCompleted &&
              t.title.trim().isNotEmpty &&
              (DaySchedulePlanner.sanitizeStartMinutes(
                        t.scheduledStartMinutes,
                      ) ==
                      null ||
                  DaySchedulePlanner.isBlockPassed(
                    task: t,
                    now: now,
                    settings: settings,
                    isPlanningTomorrow: isPlanningTomorrow,
                  )),
        )
        .toList(growable: false);

    final previousSchedule =
        <String, ({int? startMinutes, DateTime? reminderAt})>{
          for (final t in beforeTasks)
            t.id: (
              startMinutes: DaySchedulePlanner.sanitizeStartMinutes(
                t.scheduledStartMinutes,
              ),
              reminderAt: t.reminderAt,
            ),
        };
    if (settings.effectiveScheduledTaskNotificationsEnabled &&
        beforeTasks.isNotEmpty) {
      unawaited(LocalNotificationService.ins.requestPermissions());
      unawaited(
        LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
      );
    }

    final count = await tasksCubit.autoFillDaySchedule(
      dayKey: dayKey,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
    );
    if (!context.mounted) return;
    if (count == 0) {
      SnackbarService.instance.showInfo(
        'No open slots left before sleep time',
        context: context,
      );
      return;
    }

    SnackbarService.instance.showInfo(
      'Scheduled $count ${count == 1 ? 'task' : 'tasks'}',
      context: context,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Undo',
        textColor: Colors.white,
        onPressed: () {
          for (final t in tasksCubit.state.tasks) {
            final prev = previousSchedule[t.id];
            if (prev == null) continue;
            if (prev.startMinutes != null) {
              tasksCubit.updateTask(
                t,
                scheduledStartMinutes: prev.startMinutes,
                reminderAt: prev.reminderAt,
                clearReminder: prev.reminderAt == null,
              );
            } else {
              tasksCubit.clearTaskSchedule(
                t,
                clearReminder: prev.reminderAt == null,
              );
            }
          }
        },
      ),
    );
  }

  Future<void> openStartDoingSheet(
    BuildContext context, {
    required UpcomingTask task,
    required String dayKey,
  }) async {
    if (_isOpeningStartDoingSheet) return;
    final activeCubit = ActiveTaskCubit.maybeOf(context);
    if (activeCubit == null) return;
    _isOpeningStartDoingSheet = true;
    try {
      final current = activeCubit.state.session;
      final currentlyDoingTitle =
          current != null && current.taskId != task.id ? current.taskTitle : null;

      final selection = await showStartDoingSheet(
        context,
        taskTitle: task.title,
        initialEstimatedMinutes: task.estimatedMinutes,
        currentlyDoingTitle: currentlyDoingTitle,
      );
      if (selection == null || !context.mounted) return;

      await activeCubit.startTask(
        taskId: task.id,
        taskTitle: task.title,
        dayKey: dayKey,
        durationMinutes: selection.durationMinutes,
        completionAlert: selection.completionAlert,
      );
    } finally {
      _isOpeningStartDoingSheet = false;
    }
  }

  void openActiveTaskControls(BuildContext context) {
    final activeCubit = ActiveTaskCubit.maybeOf(context);
    if (activeCubit == null || activeCubit.state.session == null) return;
    showActiveTaskControlsSheet(
      context,
      onMarkDone: () async {
        final session = activeCubit.state.session;
        if (session == null) return;
        final settings = SettingsCubit.c(context).state.settings;
        final tasksCubit = TasksCubit.c(context);
        activeCubit.stopSession();
        await tasksCubit.completeTaskById(
          taskId: session.taskId,
          settings: settings,
          activeDayKey: session.dayKey,
        );
      },
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _clockTimer = null;
    timelineController.dispose();
    super.dispose();
  }
}

class _SleepOverrideSheet extends StatelessWidget {
  final int startMinutes;
  final String sleepWindowLabel;

  const _SleepOverrideSheet({
    required this.startMinutes,
    required this.sleepWindowLabel,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final startLabel = DaySchedulePlanner.formatTimeOfDay(startMinutes);

    return AppModalBase(
      icon: Icon(Icons.bedtime_rounded, color: AppTheme.c.warning),
      title: 'Schedule during sleep time?',
      subtitle:
          '$startLabel falls inside your sleep schedule ($sleepWindowLabel). Schedule it anyway?',
      actions: [
        AppButton(
          label: 'Schedule anyway',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          onTap: () => Navigator.pop(context, true),
        ),
        AppButton(
          label: 'Cancel',
          style: .creamy,
          size: .small,
          mainAxisSize: .max,
          onTap: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}
