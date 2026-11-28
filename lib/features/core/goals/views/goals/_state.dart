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

  void openFolderForm(BuildContext context, {GoalFolder? folder}) {
    Navigator.push(
      context,
      SlideUpRoute(
        child: FolderFormScreen(folder: folder),
        settings: const RouteSettings(name: AppRoutes.goalFolderForm),
      ),
    );
  }

  void openArchivedFolders(
    BuildContext context,
    List<GoalFolder> archivedFolders,
    ({int completed, int total}) Function(String folderId) progressOf,
  ) {
    _showArchivedFoldersSheet(
      context,
      folders: archivedFolders,
      progressOf: progressOf,
      onRestore: (f) => GoalsCubit.c(context).unarchiveFolder(f),
      onDelete: (f) => GoalsCubit.c(context).deleteFolder(f.id),
    );
  }

  void pushToToday(
    BuildContext context,
    Goal goal,
    List<FocusItem> todayItems,
    DateTime now,
    DaySettings settings,
  ) {
    final alreadyExists = todayItems.any(
      (it) => it.text.trim().toLowerCase() == goal.title.trim().toLowerCase(),
    );
    if (alreadyExists) {
      SnackbarService.instance.showInfo(
        'Already in Today\'s Focus',
        context: context,
      );
      return;
    }
    if (todayItems.length >= FocusCubit.maxTasks) {
      SnackbarService.instance.showWarning(
        'Today\'s Focus is full (${FocusCubit.maxTasks}/${FocusCubit.maxTasks}). Clear a slot first.',
        context: context,
      );
      return;
    }
    FocusCubit.c(context).addTask(
      text: goal.title,
      asOf: now,
      settings: settings,
    );
    SnackbarService.instance.showSuccess(
      'Pushed "${goal.title}" to Today\'s Focus!',
      context: context,
    );
  }

  void deleteWithUndo(BuildContext context, Goal goal) {
    GoalsCubit.c(context).deleteGoal(goal.id);
    SnackbarService.instance.showInfo(
      'Deleted "${goal.title}"',
      title: null,
      context: context,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Undo',
        textColor: Colors.white,
        onPressed: () => GoalsCubit.c(context).restoreGoal(goal),
      ),
    );
  }

  void openGoalEditSheet(
    BuildContext context, {
    required Goal goal,
    required Set<String> todayTitlesLower,
    required bool isPlanningTomorrow,
    required List<FocusItem> todayItems,
    required DateTime now,
    required DaySettings settings,
  }) {
    _showGoalEditSheet(
      context,
      goal: goal,
      isInToday: todayTitlesLower.contains(goal.title.trim().toLowerCase()),
      isPlanningTomorrow: isPlanningTomorrow,
      onSave: ({
        required title,
        notes,
        targetDateKey,
        required clearNotes,
        required clearTargetDate,
      }) =>
          GoalsCubit.c(context).updateGoal(
            goal,
            title: title,
            notes: notes,
            targetDateKey: targetDateKey,
            clearNotes: clearNotes,
            clearTargetDate: clearTargetDate,
          ),
      onPushToToday: () =>
          pushToToday(context, goal, todayItems, now, settings),
      onDelete: () => deleteWithUndo(context, goal),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
