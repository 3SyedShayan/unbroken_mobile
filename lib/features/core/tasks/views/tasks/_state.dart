part of 'tasks.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  bool _showCompleted = false;
  bool get showCompleted => _showCompleted;

  TaskFilter _filter = const TaskFilter.all();
  TaskFilter get filter => _filter;

  bool _disposed = false;

  _ScreenState(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !context.mounted) return;
      final user = AuthCubit.c(context).state.user;
      final docId = user?.firestoreDocumentId ?? user?.uid;
      if (docId != null) {
        TasksCubit.c(context).startObserving(docId);
      }
    });
  }

  void toggleShowCompleted() {
    _showCompleted = !_showCompleted;
    notifyListeners();
  }

  void setFilter(TaskFilter next) {
    if (_filter == next) return;
    _filter = next;
    notifyListeners();
  }

  void pushToToday(
    BuildContext context, {
    required UpcomingTask task,
    required DateTime now,
    required DaySettings settings,
  }) {
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final targetLabel =
        isPlanningTomorrow ? "Tomorrow's Tasks" : "Today's Tasks";
    final activeDayKey = settings.activeDayKey(now);

    if (task.scheduledDateKey == activeDayKey) {
      SnackbarService.instance.showInfo(
        'Already in $targetLabel',
        context: context,
      );
      return;
    }

    TasksCubit.c(context).moveToDay(task, activeDayKey);
    SnackbarService.instance.showSuccess(
      'Moved "${task.title}" to $targetLabel',
      context: context,
    );
  }

  Future<void> moveAllToToday(
    BuildContext context, {
    required List<UpcomingTask> tasks,
    required DateTime now,
    required DaySettings settings,
  }) async {
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final targetLabel =
        isPlanningTomorrow ? "Tomorrow's Tasks" : "Today's Tasks";
    final activeDayKey = settings.activeDayKey(now);
    final moved = await TasksCubit.c(context).moveTasksToDay(
      tasks,
      activeDayKey,
    );
    if (!context.mounted || moved == 0) return;
    SnackbarService.instance.showSuccess(
      'Moved $moved ${moved == 1 ? 'task' : 'tasks'} to $targetLabel',
      context: context,
    );
  }

  void deleteWithUndo(BuildContext context, UpcomingTask task) {
    TasksCubit.c(context).deleteTask(task.id);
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

  void openCreateTaskSheet(
    BuildContext context, {
    required DateTime today,
    required bool weekStartsMonday,
    required List<String> availableCategories,
  }) {
    showTaskDetailSheet(
      context,
      today: today,
      weekStartsMonday: weekStartsMonday,
      availableCategories: availableCategories,
      onSave: ({
        required title,
        notes,
        scheduledDateKey,
        reminderAt,
        estimatedMinutes,
        category,
        required clearNotes,
        required clearScheduledDate,
        required clearReminder,
        required clearEstimatedMinutes,
        required clearCategory,
      }) =>
          TasksCubit.c(context).addTask(
            title: title,
            notes: notes,
            scheduledDateKey: scheduledDateKey,
            reminderAt: reminderAt,
            estimatedMinutes: estimatedMinutes,
            category: category,
          ),
    );
  }

  void openEditTaskSheet(
    BuildContext context, {
    required UpcomingTask task,
    required DateTime today,
    required bool weekStartsMonday,
    required List<String> availableCategories,
    required String activeDayKey,
    required bool isPlanningTomorrow,
    required DateTime now,
    required DaySettings settings,
  }) {
    final isInToday = task.scheduledDateKey == activeDayKey;
    showTaskDetailSheet(
      context,
      task: task,
      today: today,
      weekStartsMonday: weekStartsMonday,
      availableCategories: availableCategories,
      isInToday: isInToday,
      isPlanningTomorrow: isPlanningTomorrow,
      onSave: ({
        required title,
        notes,
        scheduledDateKey,
        reminderAt,
        estimatedMinutes,
        category,
        required clearNotes,
        required clearScheduledDate,
        required clearReminder,
        required clearEstimatedMinutes,
        required clearCategory,
      }) async {
        await TasksCubit.c(context).updateTask(
          task,
          title: title,
          notes: notes,
          scheduledDateKey: scheduledDateKey,
          reminderAt: reminderAt,
          estimatedMinutes: estimatedMinutes,
          category: category,
          clearNotes: clearNotes,
          clearScheduledDate: clearScheduledDate,
          clearReminder: clearReminder,
          clearEstimatedMinutes: clearEstimatedMinutes,
          clearCategory: clearCategory,
        );
      },
      onPushToToday: isInToday
          ? null
          : () => pushToToday(
                context,
                task: task,
                now: now,
                settings: settings,
              ),
      onMoveToLater: isInToday
          ? () => TasksCubit.c(context).unscheduleFromToday(task)
          : null,
      onDelete: () => deleteWithUndo(context, task),
    );
  }

  void confirmClearCompleted(
    BuildContext context,
    int count, {
    required String excludeDayKey,
  }) {
    showAppAlert<void>(
      context,
      title: 'Clear completed tasks?',
      subtitle:
          'Permanently remove $count completed ${count == 1 ? 'task' : 'tasks'} from your list.',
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
            TasksCubit.c(context).clearCompleted(excludeDayKey: excludeDayKey);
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

enum TaskFilterKind { all, needsAttention, category }

class TaskFilter {
  final TaskFilterKind kind;
  final String? categoryName;

  const TaskFilter._(this.kind, [this.categoryName]);

  const TaskFilter.all() : this._(TaskFilterKind.all);
  const TaskFilter.needsAttention() : this._(TaskFilterKind.needsAttention);

  factory TaskFilter.category(String name) =>
      TaskFilter._(TaskFilterKind.category, name);

  String? get categoryKey =>
      categoryName != null ? TaskCategory.normalizeKey(categoryName!) : null;

  bool matches(UpcomingTask task, DateTime today) {
    return switch (kind) {
      TaskFilterKind.all => true,
      TaskFilterKind.needsAttention => () {
          final h = UpcomingTaskGrouper.horizonFor(
            task.scheduledDateKey,
            today,
            rolledFromDayKey: task.rolledFromDayKey,
          );
          return h == UpcomingHorizon.overdue || h == UpcomingHorizon.oldTasks;
        }(),
      TaskFilterKind.category => TaskCategory.sanitize(task.category) != null &&
          TaskCategory.normalizeKey(task.category!) == categoryKey,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskFilter &&
          kind == other.kind &&
          categoryKey == other.categoryKey;

  @override
  int get hashCode => Object.hash(kind, categoryKey);
}
