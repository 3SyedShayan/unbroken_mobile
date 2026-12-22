part of 'cubit.dart';

class TasksState extends Equatable {
  final List<UpcomingTask> tasks;
  final List<String> savedCategories;
  final BlocState<List<UpcomingTask>> fetch;
  final BlocState<void> action;

  const TasksState({
    this.tasks = const [],
    this.savedCategories = const [],
    required this.fetch,
    required this.action,
  });

  TasksState.def()
      : tasks = const [],
        savedCategories = const [],
        fetch = BlocState<List<UpcomingTask>>(),
        action = BlocState<void>();

  TasksState copyWith({
    List<UpcomingTask>? tasks,
    List<String>? savedCategories,
    BlocState<List<UpcomingTask>>? fetch,
    BlocState<void>? action,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      savedCategories: savedCategories ?? this.savedCategories,
      fetch: fetch ?? this.fetch,
      action: action ?? this.action,
    );
  }

  List<String> get availableCategories =>
      TaskCategory.mergeAvailable(savedCategories, tasks);

  List<UpcomingTask> get activeTasks =>
      tasks.where((t) => !t.isCompleted).toList(growable: false);

  /// Returns all tasks (incomplete first, completed sunk to bottom) scheduled for [dayKey].
  List<UpcomingTask> tasksForDay(String dayKey, {int dayEndHour = 3}) {
    final byId = <String, UpcomingTask>{};
    for (final task in tasks) {
      if (task.scheduledDateKey == dayKey) {
        byId[task.id] = task;
      }
    }
    final list = byId.values.toList();
    list.sort(
      (a, b) => UpcomingTaskGrouper.compareDayTasks(
        a,
        b,
        dayEndHour: dayEndHour,
      ),
    );
    return list;
  }

  List<UpcomingTask> get completedTasks {
    final completed = tasks.where((t) => t.isCompleted).toList();
    completed.sort((a, b) {
      final atA = a.completedAt ?? a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final atB = b.completedAt ?? b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return atB.compareTo(atA);
    });
    return completed;
  }

  /// Completed tasks excluding [dayKey] (since today's completed tasks remain inline under Today).
  List<UpcomingTask> completedTasksExcludingDay(String dayKey) =>
      completedTasks
          .where((t) => t.scheduledDateKey != dayKey)
          .toList(growable: false);

  List<UpcomingTaskGroup> groupedActiveTasks(
    DateTime today, {
    bool includeCompletedToday = false,
  }) =>
      UpcomingTaskGrouper.groupActiveTasks(
        tasks,
        today,
        includeCompletedToday: includeCompletedToday,
      );

  List<UpcomingTask> dueTasks(DateTime today) =>
      UpcomingTaskGrouper.dueTasks(tasks, today);

  int unpushedDueCount({
    required DateTime today,
    String? activeDayKey,
    Set<String> activeTaskIds = const {},
  }) =>
      UpcomingTaskGrouper.unpushedDueCount(
        tasks: tasks,
        today: today,
        activeDayKey: activeDayKey,
        activeTaskIds: activeTaskIds,
      );

  /// Returns all tasks linked to [goalId], sorted incomplete first, then sortOrder, then createdAt.
  List<UpcomingTask> tasksForGoal(String goalId) {
    final list = tasks
        .where((t) => t.sourceGoalId == goalId)
        .toList();
    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final sortCmp = a.sortOrder.compareTo(b.sortOrder);
      if (sortCmp != 0) return sortCmp;
      final aCreated = a.createdAt ?? DateTime(2000);
      final bCreated = b.createdAt ?? DateTime(2000);
      return aCreated.compareTo(bCreated);
    });
    return list;
  }

  /// Counts completed and total tasks linked to [goalId].
  ({int completed, int total}) goalTaskProgress(String goalId) {
    final linked = tasks.where((t) => t.sourceGoalId == goalId).toList();
    final total = linked.length;
    final completed = linked.where((t) => t.isCompleted).length;
    return (completed: completed, total: total);
  }

  @override
  List<Object?> get props => [tasks, savedCategories, fetch, action];
}
