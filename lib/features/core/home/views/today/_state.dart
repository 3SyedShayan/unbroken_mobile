part of 'today.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  Timer? _minuteTimer;
  bool _isOpeningStartDoingSheet = false;

  _ScreenState({DateTime Function()? nowBuilder}) {
    if (nowBuilder == null) {
      _minuteTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => notifyListeners(),
      );
    }
  }

  Future<void> sendTaskToTasks(
    BuildContext context, {
    required UpcomingTask task,
    required DateTime now,
    required DaySettings settings,
  }) async {
    final activeCubit = ActiveTaskCubit.maybeOf(context);
    if (activeCubit?.state.session?.taskId == task.id) {
      activeCubit!.stopSession();
    }

    final tasksCubit = TasksCubit.c(context);
    final dayKey = settings.activeDayKey(now);
    await tasksCubit.unscheduleFromToday(task);
    if (!context.mounted) return;
    SnackbarService.instance.showInfo(
      'Moved "${task.title}" to Tasks',
      title: null,
      context: context,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Undo',
        textColor: Colors.white,
        onPressed: () => tasksCubit.moveToDay(task, dayKey),
      ),
    );
  }

  void showTaskUndoSnackbar(
    BuildContext context,
    UpcomingTask task,
  ) {
    final activeCubit = ActiveTaskCubit.maybeOf(context);
    if (activeCubit?.state.session?.taskId == task.id) {
      activeCubit!.stopSession();
    }
    SnackbarService.instance.showInfo(
      'Deleted "${task.title}"',
      title: null,
      context: context,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Undo',
        textColor: Colors.white,
        onPressed: () => TasksCubit.c(context).restoreTask(task),
      ),
    );
  }

  void openPullTasks(
    BuildContext context,
    TasksState tasksState,
    DateTime now,
    DateTime naturalToday,
    DaySettings settings,
  ) {
    final user = AuthCubit.c(context).state.user;
    final docId = user?.firestoreDocumentId ?? user?.uid;
    if (docId != null) {
      TasksCubit.c(context).startObserving(docId);
      GoalsCubit.c(context).startObserving(docId);
    }
    final activeDayKey = settings.activeDayKey(now);
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final todayItems = tasksState.tasksForDay(activeDayKey);
    final todayTaskIds = todayItems.map((t) => t.id).toSet();
    final todayTitlesLower = todayItems
        .map((it) => it.title.trim().toLowerCase())
        .toSet();

    showPullTaskSheet(
      context,
      today: naturalToday,
      activeDayKey: activeDayKey,
      todayTaskIds: todayTaskIds,
      todayTitlesLower: todayTitlesLower,
      isPlanningTomorrow: isPlanningTomorrow,
      onPullTask: (task) => pickUpcomingTask(
        context,
        task: task,
        now: now,
        settings: settings,
      ),
      onPullGoal: (goal) => TasksCubit.c(context).addTask(
        title: goal.title,
        scheduledDateKey: activeDayKey,
        sourceGoalId: goal.id,
      ),
    );
  }

  void pickUpcomingTask(
    BuildContext context, {
    required UpcomingTask task,
    required DateTime now,
    required DaySettings settings,
  }) {
    final activeDayKey = settings.activeDayKey(now);
    TasksCubit.c(context).moveToDay(task, activeDayKey);
  }

  void openEndDaySheet(
    BuildContext context, {
    required DateTime now,
    required DateTime naturalToday,
    required String naturalTodayKey,
    required DaySettings settings,
    required List<Habit> activeHabits,
    required List<Entry> entries,
    required TasksState tasksState,
  }) {
    if (!settings.canEndDayEarly(now)) return;
    final todayTasks = tasksState.tasksForDay(naturalTodayKey);
    final unfinishedCount = todayTasks.where((t) => !t.isCompleted).length;
    final todaySummary = TodaySummaryCalculator.compute(
      activeHabits: activeHabits,
      entries: entries,
      todayTasks: todayTasks,
      now: now,
      settings: settings,
    );
    final tomorrow = DateTime(
      naturalToday.year,
      naturalToday.month,
      naturalToday.day + 1,
    );

    showEndDaySheet(
      context,
      naturalToday: naturalToday,
      tomorrow: tomorrow,
      todaySummary: todaySummary,
      unfinishedTasksCount: unfinishedCount,
      defaultAction: settings.unfinishedTasksAction,
      dayEndHour: settings.dayEndHour,
      onConfirm: (action) async {
        if (!settings.canEndDayEarly(now)) return;
        final focusCubit = FocusCubit.c(context);
        final tasksCubit = TasksCubit.c(context);
        final settingsCubit = SettingsCubit.c(context);
        final activeCubit = ActiveTaskCubit.maybeOf(context);
        final user = AuthCubit.c(context).state.user;
        final docId = user?.firestoreDocumentId ?? user?.uid;
        final tomorrowKey = DaySettings.dayKey(tomorrow);

        // Flush pending edits, calculate & lock today's final state, and switch
        // activeDayKey to tomorrow BEFORE moving unfinished tasks so today's
        // historical ledger stays exact.
        await tasksCubit.flushPendingCommits();
        final latestTodayTasks = tasksCubit.state.tasksForDay(naturalTodayKey);
        await focusCubit.finalizeDay(
          dayKey: naturalTodayKey,
          tasks: latestTodayTasks,
        );
        if (activeCubit?.state.session?.dayKey == naturalTodayKey) {
          await activeCubit!.stopSession();
        }
        await settingsCubit.endDayEarly(now: now, uid: docId);
        await tasksCubit.markDayRolledOver(tomorrowKey);
        await tasksCubit.carryOverUnfinishedTasks(
          fromDayKey: naturalTodayKey,
          toDayKey: tomorrowKey,
          action: action,
        );
      },
    );
  }

  void openReorderSheet(BuildContext context, List<Habit> orderedActive) {
    showHabitReorderSheet(
      context,
      habits: orderedActive,
      onSave: (reordered) {
        final order = reordered.map((h) => h.id).toList();
        SettingsCubit.c(context).updateHabitOrderLocally(order);
        HabitsCubit.c(context).reorderHabits(reordered);
      },
    );
  }

  void openHabitForm(BuildContext context) {
    Navigator.pushNamed(context, AppRoutes.habitForm);
  }

  void openHabitDetail(BuildContext context, Habit habit) {
    Navigator.pushNamed(
      context,
      AppRoutes.habitDetail,
      arguments: habit,
    );
  }

  void openSettings(BuildContext context) {
    AppRoutes.settings.push(context);
  }

  void openDayPlan(
    BuildContext context, {
    DateTime Function()? nowBuilder,
  }) {
    Navigator.pushNamed(
      context,
      AppRoutes.dayPlan,
      arguments: nowBuilder,
    );
  }

  void openWorkTimeBreakdown(
    BuildContext context,
    TodaySummary summary, {
    VoidCallback? onOpenDayPlan,
  }) {
    showAppModalSheet<void>(
      context,
      builder: (_) => _WorkTimeBreakdownSheet(
        summary: summary,
        onOpenDayPlan: onOpenDayPlan,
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
      onMarkDone: () => completeActiveTask(context),
    );
  }

  Future<void> completeActiveTask(BuildContext context) async {
    final activeCubit = ActiveTaskCubit.maybeOf(context);
    final session = activeCubit?.state.session;
    if (activeCubit == null || session == null) return;
    final settings = SettingsCubit.c(context).state.settings;
    final tasksCubit = TasksCubit.c(context);
    activeCubit.stopSession();
    await tasksCubit.completeTaskById(
      taskId: session.taskId,
      settings: settings,
      activeDayKey: session.dayKey,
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
    if (!settings.didCheckInOnce) {
      final user = AuthCubit.c(context).state.user;
      final docId = user?.firestoreDocumentId ?? user?.uid;
      SettingsCubit.c(context).setDidCheckInOnce(true, docId);
    }
    HabitsCubit.c(context).toggleCheckIn(
      habit: habit,
      asOf: now,
      settings: settings,
    );
  }

  String _formatDayEndHour(int hour) {
    final normalized = hour % 24;
    if (normalized == 0) return '12:00 AM';
    if (normalized < 12) return '$normalized:00 AM';
    if (normalized == 12) return '12:00 PM';
    return '${normalized - 12}:00 PM';
  }

  @override
  void dispose() {
    _minuteTimer?.cancel();
    _minuteTimer = null;
    super.dispose();
  }
}
