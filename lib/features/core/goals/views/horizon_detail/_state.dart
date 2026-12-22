part of 'horizon_detail.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  bool _showCompleted = false;
  bool get showCompleted => _showCompleted;

  String? _selectedCategoryKey;
  String? get selectedCategoryKey => _selectedCategoryKey;

  void toggleShowCompleted() {
    _showCompleted = !_showCompleted;
    notifyListeners();
  }

  void setCategoryFilter(String? categoryKey) {
    _selectedCategoryKey = categoryKey;
    notifyListeners();
  }

  void openCreateGoalSheet(
    BuildContext context, {
    required GoalHorizonRef horizonRef,
    required String activeDayKey,
    required bool isPlanningTomorrow,
  }) {
    showGoalFormSheet(
      context,
      initialHorizon: horizonRef,
      activeDayKey: activeDayKey,
      isPlanningTomorrow: isPlanningTomorrow,
    );
  }

  void openEditGoalSheet(
    BuildContext context, {
    required Goal goal,
    required Set<String> todayTitlesLower,
    required Set<String> todayGoalIds,
    required bool isPlanningTomorrow,
    required List<UpcomingTask> todayItems,
    required DateTime now,
    required DaySettings settings,
  }) {
    final activeDayKey = settings.activeDayKey(now);
    showGoalFormSheet(
      context,
      existingGoal: goal,
      isInToday: todayGoalIds.contains(goal.id) ||
          todayTitlesLower.contains(goal.title.trim().toLowerCase()),
      activeDayKey: activeDayKey,
      isPlanningTomorrow: isPlanningTomorrow,
      onPushToToday: () =>
          pushToToday(context, goal, todayItems, now, settings),
      onDelete: () => deleteWithUndo(context, goal),
      onToggleSubtask: (subtask) => TasksCubit.c(context).toggleTask(
        subtask,
        settings: settings,
        activeDayKey: activeDayKey,
      ),
      onPushSubtaskToToday: (subtask) =>
          pushSubtaskToToday(context, subtask, now, settings),
      onDeleteSubtask: (subtask) =>
          TasksCubit.c(context).deleteTask(subtask.id),
    );
  }

  void openEditHorizon(
    BuildContext context, {
    required CustomGoalHorizon horizon,
    required int linkedGoalCount,
  }) {
    showCustomHorizonSheet(
      context,
      existing: horizon,
      linkedGoalCount: linkedGoalCount,
      onDeleted: () {
        if (context.mounted) {
          Navigator.pop(context);
        }
      },
    );
  }

  void pushToToday(
    BuildContext context,
    Goal goal,
    List<UpcomingTask> todayItems,
    DateTime now,
    DaySettings settings,
  ) {
    final activeDayKey = settings.activeDayKey(now);
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final targetLabel =
        isPlanningTomorrow ? "Tomorrow's Tasks" : 'Daily Tasks';
    final alreadyExists = todayItems.any(
      (it) =>
          it.sourceGoalId == goal.id ||
          it.title.trim().toLowerCase() == goal.title.trim().toLowerCase(),
    );
    if (alreadyExists) {
      SnackbarService.instance.showInfo(
        'Already in $targetLabel',
        context: context,
      );
      return;
    }
    TasksCubit.c(context).addTask(
      title: goal.title,
      scheduledDateKey: activeDayKey,
      sourceGoalId: goal.id,
    );
    SnackbarService.instance.showSuccess(
      'Pushed "${goal.title}" to $targetLabel!',
      context: context,
    );
  }

  void pushSubtaskToToday(
    BuildContext context,
    UpcomingTask subtask,
    DateTime now,
    DaySettings settings,
  ) {
    final activeDayKey = settings.activeDayKey(now);
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final targetLabel =
        isPlanningTomorrow ? "Tomorrow's Tasks" : 'Daily Tasks';
    if (subtask.scheduledDateKey == activeDayKey) {
      SnackbarService.instance.showInfo(
        'Already in $targetLabel',
        context: context,
      );
      return;
    }
    TasksCubit.c(context).moveToDay(subtask, activeDayKey);
    SnackbarService.instance.showSuccess(
      'Pushed "${subtask.title}" to $targetLabel!',
      context: context,
    );
  }

  void deleteWithUndo(BuildContext context, Goal goal) {
    GoalsCubit.c(context).deleteGoal(goal.id);
    SnackbarService.instance.showInfo(
      'Deleted "${goal.title}"',
      title: null,
      context: context,
      action: SnackBarAction(
        label: 'Undo',
        textColor: Colors.white,
        onPressed: () => GoalsCubit.c(context).restoreGoal(goal),
      ),
    );
  }

  Future<void> confirmClearCompleted(
    BuildContext context, {
    required GoalHorizonRef horizonRef,
    required int count,
  }) async {
    await showAppAlert<void>(
      context,
      routeName: 'clear_completed_goals',
      icon: Icon(Icons.cleaning_services_rounded, color: AppTheme.c.error),
      title: 'Clear completed goals?',
      subtitle:
          'Remove $count completed ${count == 1 ? 'goal' : 'goals'} from this horizon?',
      actions: [
        AppAlertAction(
          label: 'Cancel',
          onTap: () => Navigator.pop(context),
        ),
        AppAlertAction(
          label: 'Clear',
          isDestructive: true,
          onTap: () {
            Navigator.pop(context);
            GoalsCubit.c(context).clearCompleted(ref: horizonRef);
          },
        ),
      ],
    );
  }
}
