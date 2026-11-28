part of 'cubit.dart';

class HabitsState extends Equatable {
  final List<Habit> habits;
  final List<Entry> entries;
  final BlocState<List<Habit>> fetch;
  final BlocState<void> action;

  const HabitsState({
    this.habits = const [],
    this.entries = const [],
    required this.fetch,
    required this.action,
  });

  HabitsState.def()
      : habits = const [],
        entries = const [],
        fetch = BlocState<List<Habit>>(),
        action = BlocState<void>();

  HabitsState copyWith({
    List<Habit>? habits,
    List<Entry>? entries,
    BlocState<List<Habit>>? fetch,
    BlocState<void>? action,
  }) {
    return HabitsState(
      habits: habits ?? this.habits,
      entries: entries ?? this.entries,
      fetch: fetch ?? this.fetch,
      action: action ?? this.action,
    );
  }

  /// Returns true if [habit] has a check-in for the already-resolved logical
  /// calendar [day] (no `dayEndHour` shift applied).
  bool isCompletedForDay({
    required Habit habit,
    required DateTime day,
  }) {
    final dayKey = DaySettings.dayKey(day);
    return entries.any((e) => e.habitId == habit.id && e.logicalDayKey == dayKey);
  }

  bool isCompleted({
    required Habit habit,
    required DateTime asOf,
    required DaySettings settings,
  }) =>
      isCompletedForDay(habit: habit, day: settings.logicalDay(asOf));

  /// Returns completion flags for the last [days] logical days ending at
  /// [today], ordered from oldest (`today - (days - 1)`) to `today`.
  List<bool> recentDaysCompletion({
    required Habit habit,
    required DateTime today,
    int days = 10,
  }) {
    final completedKeys = entries
        .where((e) => e.habitId == habit.id)
        .map((e) => e.logicalDayKey)
        .toSet();
    return List<bool>.generate(days, (i) {
      final day = DateTime(
        today.year,
        today.month,
        today.day - (days - 1 - i),
      );
      return completedKeys.contains(DaySettings.dayKey(day));
    });
  }

  ({int completed, int total}) todayProgress({
    required DateTime asOf,
    required DaySettings settings,
  }) {
    final active = habits.where((h) => !h.isArchived).toList();
    if (active.isEmpty) return (completed: 0, total: 0);
    final dayKey = settings.logicalDayKey(asOf);
    final completedSet = entries
        .where((e) => e.logicalDayKey == dayKey)
        .map((e) => e.habitId)
        .toSet();
    final completedCount =
        active.where((h) => completedSet.contains(h.id)).length;
    return (completed: completedCount, total: active.length);
  }

  StreakStats streakStats({
    required Habit habit,
    required DateTime asOf,
    required DaySettings settings,
  }) {
    final computed = StreakCalculator.stats(
      habit: habit,
      entries: entries,
      asOf: asOf,
      settings: settings,
    );
    final best = computed.best > habit.bestStreak ? computed.best : habit.bestStreak;
    final today = settings.logicalDay(asOf);
    final todayKey = DaySettings.dayKey(today);
    final yesterdayKey = DaySettings.dayKey(
      DateTime(today.year, today.month, today.day - 1),
    );
    final isStillActive = computed.current > 0 &&
        (habit.lastCompletedDayKey == todayKey ||
            habit.lastCompletedDayKey == yesterdayKey);
    final current = (isStillActive && habit.currentStreak > computed.current)
        ? habit.currentStreak
        : computed.current;
    return StreakStats(
      current: current,
      best: best,
      lastCompletedDay: computed.lastCompletedDay,
    );
  }

  List<Habit> activeHabits(List<String> habitOrder) {
    final active = habits.where((h) => !h.isArchived).toList();
    if (habitOrder.isNotEmpty) {
      active.sort((h1, h2) {
        final i1 = habitOrder.indexOf(h1.id);
        final i2 = habitOrder.indexOf(h2.id);
        final pos1 = i1 != -1 ? i1 : (10000 + h1.sortOrder);
        final pos2 = i2 != -1 ? i2 : (10000 + h2.sortOrder);
        return pos1.compareTo(pos2);
      });
      return active;
    }
    active.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return active;
  }

  List<Habit> displayHabits({
    required DateTime asOf,
    required DaySettings settings,
  }) {
    final active = activeHabits(settings.habitOrder);
    if (!settings.sinkCompletedHabits) {
      return active;
    }

    final dayKey = settings.logicalDayKey(asOf);
    final completedSet = entries
        .where((e) => e.logicalDayKey == dayKey)
        .map((e) => e.habitId)
        .toSet();

    final uncompleted = active.where((h) => !completedSet.contains(h.id)).toList();
    final completed = active.where((h) => completedSet.contains(h.id)).toList();

    return [...uncompleted, ...completed];
  }

  @override
  List<Object?> get props => [habits, entries, fetch, action];
}
