part of 'today.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  void showTaskUndoSnackbar(
    BuildContext context,
    FocusItem item,
    int index,
    DateTime now,
    DaySettings settings,
  ) {
    SnackbarService.instance.showInfo(
      'Deleted "${item.text}"',
      title: null,
      context: context,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Undo',
        textColor: Colors.white,
        onPressed: () => FocusCubit.c(
          context,
        ).restoreTask(item: item, index: index, asOf: now, settings: settings),
      ),
    );
  }

  void openPullFromGoals(
    BuildContext context,
    FocusState focusState,
    DateTime now,
    DaySettings settings,
  ) {
    final user = AuthCubit.c(context).state.user;
    final docId = user?.firestoreDocumentId ?? user?.uid;
    if (docId != null) {
      GoalsCubit.c(context).startObserving(docId);
    }
    final dayKey = settings.logicalDayKey(now);
    final todayItems = focusState.focusForDay(dayKey).itemsList;
    final todayTitlesLower = todayItems
        .map((it) => it.text.trim().toLowerCase())
        .toSet();

    showPullGoalSheet(
      context,
      todayTitlesLower: todayTitlesLower,
      currentTaskCount: todayItems.length,
      onPullGoal: (goal) => FocusCubit.c(
        context,
      ).addTask(text: goal.title, asOf: now, settings: settings),
    );
  }

  void openEndDaySheet(
    BuildContext context, {
    required DateTime now,
    required DateTime naturalToday,
    required String naturalTodayKey,
    required DaySettings settings,
    required List<Habit> activeHabits,
    required List<Entry> entries,
    required FocusState focusState,
  }) {
    final todayTasks = focusState.focusForDay(naturalTodayKey).itemsList;
    final unfinishedCount = todayTasks.where((t) => !t.done).length;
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
      defaultCarryOver: settings.rolloverTasks,
      dayEndHour: settings.dayEndHour,
      onConfirm: (carryOver) async {
        final user = AuthCubit.c(context).state.user;
        final docId = user?.firestoreDocumentId ?? user?.uid;
        if (carryOver) {
          final tomorrowKey = DaySettings.dayKey(tomorrow);
          await FocusCubit.c(context).carryOverUnfinishedTasks(
            fromDayKey: naturalTodayKey,
            toDayKey: tomorrowKey,
          );
        }
        if (!context.mounted) return;
        await SettingsCubit.c(context).endDayEarly(now: now, uid: docId);
      },
    );
  }

  void reopenToday(BuildContext context, DateTime naturalToday) {
    final user = AuthCubit.c(context).state.user;
    final docId = user?.firestoreDocumentId ?? user?.uid;
    SettingsCubit.c(context).reopenCurrentDay(docId);
    SnackbarService.instance.showInfo(
      'Returned to ${DateFormat('EEEE').format(naturalToday)} — tomorrow\'s planned tasks are saved.',
      context: context,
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
        'Habits for ${DateFormat('EEEE').format(activeDay)} unlock at ${_formatDayEndHour(settings.dayEndHour)} — reopen ${DateFormat('EEEE').format(naturalToday)} to check off today\'s habits.',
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
}
