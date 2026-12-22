part of 'cubit.dart';

class GoalsState extends Equatable {
  final List<CustomGoalHorizon> customHorizons;
  final List<Goal> goals;
  final List<String> savedCategories;
  final BlocState<List<Goal>> fetch;
  final BlocState<void> action;

  const GoalsState({
    this.customHorizons = const [],
    this.goals = const [],
    this.savedCategories = const [],
    required this.fetch,
    required this.action,
  });

  GoalsState.def()
      : customHorizons = const [],
        goals = const [],
        savedCategories = const [],
        fetch = BlocState<List<Goal>>(),
        action = BlocState<void>();

  GoalsState copyWith({
    List<CustomGoalHorizon>? customHorizons,
    List<Goal>? goals,
    List<String>? savedCategories,
    BlocState<List<Goal>>? fetch,
    BlocState<void>? action,
  }) {
    return GoalsState(
      customHorizons: customHorizons ?? this.customHorizons,
      goals: goals ?? this.goals,
      savedCategories: savedCategories ?? this.savedCategories,
      fetch: fetch ?? this.fetch,
      action: action ?? this.action,
    );
  }

  List<CustomGoalHorizon> get sortedCustomHorizons {
    final list = List<CustomGoalHorizon>.from(customHorizons);
    list.sort((a, b) {
      final endCmp = a.endDateKey.compareTo(b.endDateKey);
      if (endCmp != 0) return endCmp;
      final sortCmp = a.sortOrder.compareTo(b.sortOrder);
      if (sortCmp != 0) return sortCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  CustomGoalHorizon? customHorizonById(String? id) {
    if (id == null || id.trim().isEmpty) return null;
    for (final h in customHorizons) {
      if (h.id == id) return h;
    }
    return null;
  }

  List<Goal> get activeGoals => _sorted(goals.where((g) => !g.isCompleted));

  List<Goal> get completedGoals {
    final list = goals.where((g) => g.isCompleted).toList();
    list.sort((a, b) {
      final bTime = b.completedAt ?? b.updatedAt ?? b.createdAt ?? DateTime(2000);
      final aTime = a.completedAt ?? a.updatedAt ?? a.createdAt ?? DateTime(2000);
      return bTime.compareTo(aTime);
    });
    return list;
  }

  List<Goal> goalsForHorizon(GoalHorizonRef ref) =>
      _sorted(goals.where(ref.matchesGoal));

  List<Goal> activeGoalsForHorizon(GoalHorizonRef ref) =>
      _sorted(goals.where((g) => !g.isCompleted && ref.matchesGoal(g)));

  List<Goal> completedGoalsForHorizon(GoalHorizonRef ref) {
    final list = goals
        .where((g) => g.isCompleted && ref.matchesGoal(g))
        .toList();
    list.sort((a, b) {
      final bTime = b.completedAt ?? b.updatedAt ?? b.createdAt ?? DateTime(2000);
      final aTime = a.completedAt ?? a.updatedAt ?? a.createdAt ?? DateTime(2000);
      return bTime.compareTo(aTime);
    });
    return list;
  }

  List<String> get availableCategories =>
      GoalCategory.mergeAvailable(savedCategories, goals);

  ({int completed, int total}) horizonCounts(GoalHorizonRef ref) {
    final items = goals.where(ref.matchesGoal).toList();
    final total = items.length;
    final completed = items.where((g) => g.isCompleted).length;
    return (completed: completed, total: total);
  }

  ({int completed, int total}) get overallProgress {
    final total = goals.length;
    final completed = goals.where((g) => g.isCompleted).length;
    return (completed: completed, total: total);
  }

  static List<Goal> _sorted(Iterable<Goal> items) {
    final list = items.toList();
    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final sortCmp = a.sortOrder.compareTo(b.sortOrder);
      if (sortCmp != 0) return sortCmp;
      if (a.createdAt != null && b.createdAt != null) {
        return a.createdAt!.compareTo(b.createdAt!);
      }
      return 0;
    });
    return list;
  }

  @override
  List<Object?> get props => [
        customHorizons,
        goals,
        savedCategories,
        fetch,
        action,
      ];
}
