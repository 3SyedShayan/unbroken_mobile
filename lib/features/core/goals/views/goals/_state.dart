part of 'goals.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  bool _showCompleted = false;
  bool get showCompleted => _showCompleted;

  bool _disposed = false;

  _ScreenState(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !context.mounted) return;
      final user = AuthCubit.c(context).state.user;
      final docId = user?.firestoreDocumentId ?? user?.uid;
      if (docId != null) {
        GoalsCubit.c(context).startObserving(docId);
      }
    });
  }

  void toggleShowCompleted() {
    _showCompleted = !_showCompleted;
    notifyListeners();
  }

  void openHorizon(BuildContext context, GoalHorizonRef ref) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => GoalHorizonDetailScreen(horizonRef: ref),
        settings: const RouteSettings(name: AppRoutes.goalHorizonDetail),
      ),
    );
  }

  void openCreateGoalSheet(
    BuildContext context, {
    required String activeDayKey,
    required bool isPlanningTomorrow,
  }) {
    showGoalFormSheet(
      context,
      initialHorizon: const GoalHorizonRef.weekly(),
      activeDayKey: activeDayKey,
      isPlanningTomorrow: isPlanningTomorrow,
    );
  }

  void openCreateHorizonSheet(BuildContext context) {
    showCustomHorizonSheet(context);
  }

  void openEditHorizonSheet(
    BuildContext context, {
    required CustomGoalHorizon horizon,
    required int linkedGoalCount,
  }) {
    showCustomHorizonSheet(
      context,
      existing: horizon,
      linkedGoalCount: linkedGoalCount,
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
      onDelete: () => deleteWithUndo(context, goal),
      onToggleSubtask: (subtask) => TasksCubit.c(context).toggleTask(
        subtask,
        settings: settings,
        activeDayKey: activeDayKey,
      ),
      onDeleteSubtask: (subtask) =>
          TasksCubit.c(context).deleteTask(subtask.id),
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

  Future<void> confirmClearCompleted(BuildContext context, int count) async {
    await showAppAlert<void>(
      context,
      routeName: 'clear_all_completed_goals',
      icon: Icon(Icons.cleaning_services_rounded, color: AppTheme.c.error),
      title: 'Clear completed goals?',
      subtitle:
          'Remove all $count completed ${count == 1 ? 'goal' : 'goals'} across all horizons?',
      actions: [
        AppAlertAction(
          label: 'Cancel',
          onTap: () => Navigator.pop(context),
        ),
        AppAlertAction(
          label: 'Clear All',
          isDestructive: true,
          onTap: () {
            Navigator.pop(context);
            GoalsCubit.c(context).clearCompleted();
          },
        ),
      ],
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
