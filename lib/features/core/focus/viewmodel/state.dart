part of 'cubit.dart';

class FocusState extends Equatable {
  final List<DailyFocus> focusList;
  final BlocState<List<DailyFocus>> fetch;
  final BlocState<void> action;

  const FocusState({
    this.focusList = const [],
    required this.fetch,
    required this.action,
  });

  FocusState.def()
      : focusList = const [],
        fetch = BlocState<List<DailyFocus>>(),
        action = BlocState<void>();

  FocusState copyWith({
    List<DailyFocus>? focusList,
    BlocState<List<DailyFocus>>? fetch,
    BlocState<void>? action,
  }) {
    return FocusState(
      focusList: focusList ?? this.focusList,
      fetch: fetch ?? this.fetch,
      action: action ?? this.action,
    );
  }

  DailyFocus focusForDay(String dayKey) {
    return focusList.firstWhere(
      (f) => f.logicalDayKey == dayKey,
      orElse: () => DailyFocus(logicalDayKey: dayKey),
    );
  }

  StreakStats streakStats({
    required DateTime asOf,
    required DaySettings settings,
    String? liveDayKey,
    List<UpcomingTask>? liveDayTasks,
  }) {
    var effectiveList = focusList;
    if (liveDayKey != null && liveDayTasks != null) {
      final valid = liveDayTasks
          .where((t) => t.title.trim().isNotEmpty)
          .toList(growable: false);
      final overlaid = focusList
          .where((f) => f.logicalDayKey != liveDayKey)
          .toList();
      if (valid.isNotEmpty) {
        final slots = <String, FocusItem>{};
        for (var i = 0; i < valid.length; i++) {
          final t = valid[i];
          slots[i.toString()] = FocusItem(
            id: t.id,
            text: t.title.trim(),
            done: t.isCompleted,
            estimatedMinutes: TaskEstimate.sanitize(t.estimatedMinutes),
            sourceTaskId: t.id,
          );
        }
        overlaid.add(DailyFocus(logicalDayKey: liveDayKey, slots: slots));
      }
      effectiveList = overlaid;
    }

    return FocusStreakCalculator.stats(
      focusList: effectiveList,
      asOf: asOf,
      settings: settings,
    );
  }

  List<DailyTaskResult> get dailyTaskResults {
    final results = <DailyTaskResult>[];
    for (final focus in focusList) {
      final parsed = DaySettings.startOfDay(focus.logicalDayKey);
      if (parsed != null && focus.itemsList.isNotEmpty) {
        results.add(DailyTaskResult(
          dayKey: focus.logicalDayKey,
          day: parsed,
          items: focus.itemsList,
        ));
      }
    }
    results.sort((a, b) => b.day.compareTo(a.day));
    return results;
  }

  @override
  List<Object?> get props => [focusList, fetch, action];
}
