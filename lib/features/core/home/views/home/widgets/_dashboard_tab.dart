part of '../home.dart';

class _DashboardTab extends StatefulWidget {
  const _DashboardTab();

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  void _showTaskUndoSnackbar(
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

  void _openPullFromGoals(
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
    final dayKey = settings.activeDayKey(now);
    final isPlanningTomorrow = settings.isDayEndedEarly(now);
    final todayItems = focusState.focusForDay(dayKey).itemsList;
    final todayTitlesLower = todayItems
        .map((it) => it.text.trim().toLowerCase())
        .toSet();

    showPullGoalSheet(
      context,
      todayTitlesLower: todayTitlesLower,
      currentTaskCount: todayItems.length,
      isPlanningTomorrow: isPlanningTomorrow,
      onPullGoal: (goal) => FocusCubit.c(
        context,
      ).addTask(text: goal.title, asOf: now, settings: settings),
    );
  }

  String _formatDayEndHour(int hour) {
    final h = hour % 12;
    final display = h == 0 ? 12 : h;
    final suffix = hour < 12 ? 'AM' : 'PM';
    return '$display:00 $suffix';
  }

  void _openEndDaySheet(
    BuildContext context, {
    required DateTime now,
    required DateTime naturalToday,
    required String naturalTodayKey,
    required DaySettings settings,
    required List<Habit> activeHabits,
    required List<Entry> entries,
    required FocusState focusState,
  }) {
    final tomorrow = DateTime(
      naturalToday.year,
      naturalToday.month,
      naturalToday.day + 1,
    );
    final naturalTasks = focusState.focusForDay(naturalTodayKey).itemsList;
    final naturalSummary = TodaySummaryCalculator.compute(
      activeHabits: activeHabits,
      entries: entries,
      todayTasks: naturalTasks,
      now: now,
      settings: settings,
    );
    final unfinishedCount = naturalTasks
        .where((it) => !it.done && it.text.trim().isNotEmpty)
        .length;

    showEndDaySheet(
      context,
      naturalToday: naturalToday,
      tomorrow: tomorrow,
      todaySummary: naturalSummary,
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

  void _reopenToday(BuildContext context, DateTime naturalToday) {
    final user = AuthCubit.c(context).state.user;
    final docId = user?.firestoreDocumentId ?? user?.uid;
    SettingsCubit.c(context).reopenCurrentDay(docId);
    SnackbarService.instance.showInfo(
      'Returned to ${DateFormat('EEEE').format(naturalToday)} — tomorrow\'s planned tasks are saved.',
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final now = DateTime.now();

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, settingsState) {
        final settings = settingsState.settings;
        final naturalToday = settings.logicalDay(now);
        final naturalTodayKey = settings.logicalDayKey(now);
        final activeDay = settings.activeDay(now);
        final activeDayKey = settings.activeDayKey(now);
        final isPlanningTomorrow = settings.isDayEndedEarly(now);

        return BlocBuilder<HabitsCubit, HabitsState>(
          builder: (context, habitsState) {
            return BlocBuilder<FocusCubit, FocusState>(
              builder: (context, focusState) {
                return BlocBuilder<GoalsCubit, GoalsState>(
                  builder: (context, goalsState) {
                    if (habitsState.fetch.isLoading ||
                        focusState.fetch.isLoading) {
                      return AnimatedSwitcher(
                        duration: AppProps.medium,
                        child: const TodayShimmer(
                          key: ValueKey('today_shimmer'),
                        ),
                      );
                    }

                    final orderedActive = habitsState.activeHabits(
                      settings.habitOrder,
                    );
                    final displayHabits = isPlanningTomorrow
                        ? orderedActive
                        : habitsState.displayHabits(
                            asOf: now,
                            settings: settings,
                          );
                    final activeTasks = focusState
                        .focusForDay(activeDayKey)
                        .itemsList;
                    final summary = TodaySummaryCalculator.compute(
                      activeHabits: orderedActive,
                      entries: habitsState.entries,
                      todayTasks: activeTasks,
                      now: now,
                      settings: settings,
                    );

                    final hasPullableGoals =
                        AuthCubit.c(context).state.user != null ||
                        goalsState.activeFolders.any(
                          (f) =>
                              goalsState.activeGoalsForFolder(f.id).isNotEmpty,
                        );
                    final showCoachMark =
                        !isPlanningTomorrow &&
                        !settings.didCheckInOnce &&
                        summary.habitsCompleted < summary.habitsTotal &&
                        summary.habitsTotal > 0;
                    final firstUndoneIndex = displayHabits.indexWhere(
                      (h) => !habitsState.isCompleted(
                        habit: h,
                        asOf: now,
                        settings: settings,
                      ),
                    );

                    return AnimatedSwitcher(
                      duration: AppProps.medium,
                      child: SafeArea(
                        key: const ValueKey('today_content'),
                        child: ListView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: Space.h.t20,
                          children: [
                            Space.y.t16,
                            _DashboardHeader(
                              activeDay: activeDay,
                              naturalToday: naturalToday,
                              greeting: summary.greeting,
                              isPlanningTomorrow: isPlanningTomorrow,
                              isUnbroken: summary.isUnbroken,
                              onEndDayEarly: () => _openEndDaySheet(
                                context,
                                now: now,
                                naturalToday: naturalToday,
                                naturalTodayKey: naturalTodayKey,
                                settings: settings,
                                activeHabits: orderedActive,
                                entries: habitsState.entries,
                                focusState: focusState,
                              ),
                              onReopenToday: () =>
                                  _reopenToday(context, naturalToday),
                            ),
                            Space.y.t16,
                            TodayHeroCard(
                              summary: summary,
                              dayEndHour: settings.dayEndHour,
                              onReopenToday: isPlanningTomorrow
                                  ? () => _reopenToday(context, naturalToday)
                                  : null,
                            ),
                            Space.y.t16,
                            FocusListCard(
                              today: activeDay,
                              now: now,
                              settings: settings,
                              showPullFromGoals: hasPullableGoals,
                              onPullFromGoals: () => _openPullFromGoals(
                                context,
                                focusState,
                                now,
                                settings,
                              ),
                              onTaskDeleted: (item, index) =>
                                  _showTaskUndoSnackbar(
                                    context,
                                    item,
                                    index,
                                    now,
                                    settings,
                                  ),
                            ),
                            Space.y.t20,
                            _HabitsSectionHeader(
                              completed: summary.habitsCompleted,
                              total: summary.habitsTotal,
                              isPlanningTomorrow: isPlanningTomorrow,
                              canReorder: orderedActive.length >= 2,
                              onReorder: () => showHabitReorderSheet(
                                context,
                                habits: orderedActive,
                                onSave: (reordered) {
                                  final order = reordered
                                      .map((h) => h.id)
                                      .toList();
                                  SettingsCubit.c(
                                    context,
                                  ).updateHabitOrderLocally(order);
                                  HabitsCubit.c(
                                    context,
                                  ).reorderHabits(reordered);
                                },
                              ),
                              onAddHabit: () => Navigator.pushNamed(
                                context,
                                AppRoutes.habitForm,
                              ),
                            ),
                            Space.y.t12,
                            if (displayHabits.isEmpty)
                              _EmptyHabitsCard(
                                onCreate: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.habitForm,
                                ),
                              )
                            else ...[
                              AnimatedReorderList<Habit>(
                                items: displayHabits,
                                itemKey: (h) => h.id,
                                separator: Space.y.t12,
                                itemBuilder: (context, habit, i) {
                                  return HabitRowCard(
                                    key: ValueKey(habit.id),
                                    habit: habit,
                                    isDone: isPlanningTomorrow
                                        ? false
                                        : habitsState.isCompleted(
                                            habit: habit,
                                            asOf: now,
                                            settings: settings,
                                          ),
                                    isReadOnly: isPlanningTomorrow,
                                    stats: habitsState.streakStats(
                                      habit: habit,
                                      asOf: now,
                                      settings: settings,
                                    ),
                                    recentDays: habitsState
                                        .recentDaysCompletion(
                                          habit: habit,
                                          today: naturalToday,
                                        ),
                                    showCoachMark:
                                        showCoachMark && i == firstUndoneIndex,
                                    isAtRisk:
                                        !isPlanningTomorrow && summary.isAtRisk,
                                    onTap: () => Navigator.pushNamed(
                                      context,
                                      AppRoutes.habitDetail,
                                      arguments: habit,
                                    ),
                                    onToggle: () {
                                      if (isPlanningTomorrow) {
                                        SnackbarService.instance.showInfo(
                                          'Habits for ${DateFormat('EEEE').format(activeDay)} unlock at ${_formatDayEndHour(settings.dayEndHour)} — reopen ${DateFormat('EEEE').format(naturalToday)} to check off today\'s habits.',
                                          context: context,
                                        );
                                        return;
                                      }
                                      if (!settings.didCheckInOnce) {
                                        final user = AuthCubit.c(
                                          context,
                                        ).state.user;
                                        final docId =
                                            user?.firestoreDocumentId ??
                                            user?.uid;
                                        SettingsCubit.c(
                                          context,
                                        ).setDidCheckInOnce(true, docId);
                                      }
                                      HabitsCubit.c(context).toggleCheckIn(
                                        habit: habit,
                                        asOf: now,
                                        settings: settings,
                                      );
                                    },
                                  );
                                },
                              ),
                              Space.y.t12,
                              AddHabitButton(
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.habitForm,
                                ),
                              ),
                            ],
                            Space.y.t24,
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final DateTime activeDay;
  final DateTime naturalToday;
  final String greeting;
  final bool isPlanningTomorrow;
  final bool isUnbroken;
  final VoidCallback onEndDayEarly;
  final VoidCallback onReopenToday;

  const _DashboardHeader({
    required this.activeDay,
    required this.naturalToday,
    required this.greeting,
    required this.isPlanningTomorrow,
    required this.isUnbroken,
    required this.onEndDayEarly,
    required this.onReopenToday,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final dateStr = DateFormat('EEEE, MMM d').format(activeDay).toUpperCase();
    final shortToday = DateFormat('EEE').format(naturalToday);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                dateStr,
                style: AppText.l1b
                    .cl(AppTheme.c.subText)
                    .copyWith(letterSpacing: 1.0),
              ),
            ),
            _DayCycleActionPill(
              isPlanningTomorrow: isPlanningTomorrow,
              isUnbroken: isUnbroken,
              shortTodayLabel: shortToday,
              onEndDayEarly: onEndDayEarly,
              onReopenToday: onReopenToday,
            ),
          ],
        ),
        Space.y.t04,
        AppAnimatedText(text: greeting, style: AppText.h1b.cl(AppTheme.c.text)),
      ],
    );
  }
}

class _DayCycleActionPill extends StatelessWidget {
  final bool isPlanningTomorrow;
  final bool isUnbroken;
  final String shortTodayLabel;
  final VoidCallback onEndDayEarly;
  final VoidCallback onReopenToday;

  const _DayCycleActionPill({
    required this.isPlanningTomorrow,
    required this.isUnbroken,
    required this.shortTodayLabel,
    required this.onEndDayEarly,
    required this.onReopenToday,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final highlight = !isPlanningTomorrow && isUnbroken;
    final foreground = highlight ? AppTheme.c.accent : AppTheme.c.subText;

    return GestureDetector(
      onTap: isPlanningTomorrow ? onReopenToday : onEndDayEarly,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: highlight
              ? AppTheme.c.accent.withValues(alpha: 0.12)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: highlight
                ? AppTheme.c.accent.withValues(alpha: 0.35)
                : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPlanningTomorrow
                  ? Icons.undo_rounded
                  : Icons.bedtime_outlined,
              size: 13,
              color: foreground,
            ),
            const SizedBox(width: 4),
            Text(
              isPlanningTomorrow ? 'Back to $shortTodayLabel' : 'End Day',
              style: AppText.l1b.cl(foreground),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitsSectionHeader extends StatelessWidget {
  final int completed;
  final int total;
  final bool isPlanningTomorrow;
  final bool canReorder;
  final VoidCallback onReorder;
  final VoidCallback onAddHabit;

  const _HabitsSectionHeader({
    required this.completed,
    required this.total,
    this.isPlanningTomorrow = false,
    required this.canReorder,
    required this.onReorder,
    required this.onAddHabit,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final title = isPlanningTomorrow
        ? 'TOMORROW\'S HABITS'
        : (total > 0 ? 'HABITS · $completed/$total' : 'HABITS');

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.2),
          ),
        ),
        if (canReorder) ...[
          GestureDetector(
            onTap: onReorder,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.c.specBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.c.border, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swap_vert_rounded,
                    size: 14,
                    color: AppTheme.c.subText,
                  ),
                  const SizedBox(width: 3),
                  Text('Order', style: AppText.l1b.cl(AppTheme.c.subText)),
                ],
              ),
            ),
          ),
          Space.x.t08,
        ],
        GestureDetector(
          onTap: onAddHabit,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.c.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('+ Habit', style: AppText.l1b.cl(AppTheme.c.accent)),
          ),
        ),
      ],
    );
  }
}

class _EmptyHabitsCard extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyHabitsCard({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.a.t20,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        children: [
          const Text('🔥', style: TextStyle(fontSize: 30)),
          Space.y.t08,
          Text(
            'Build your first daily habit',
            style: AppText.h3b.cl(AppTheme.c.text),
            textAlign: TextAlign.center,
          ),
          Space.y.t04,
          Text(
            'Start small — one consistent check-in each day starts your unbroken streak.',
            style: AppText.b2.cl(AppTheme.c.subText),
            textAlign: TextAlign.center,
          ),
          Space.y.t16,
          AppButton(
            label: 'Create Habit',
            icon: Icons.add_rounded,
            style: .primary,
            size: .small,
            onTap: onCreate,
          ),
        ],
      ),
    );
  }
}
