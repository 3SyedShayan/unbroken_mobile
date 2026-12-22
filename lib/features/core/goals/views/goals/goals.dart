import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/views/horizon_detail/horizon_detail.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/custom_horizon_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_form_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_horizon_badge.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_tile.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_text.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/alerts/app_alert_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/shimmer/app_shimmer.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_completed_goals_dropdown.dart';
part 'widgets/_goals_header.dart';
part 'widgets/_goals_shimmer.dart';
part 'widgets/_horizon_list_card.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (ctx) => _ScreenState(ctx),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final now = DateTime.now();

    return Screen(
      scaffoldBackgroundColor: Colors.transparent,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settingsState) {
          final settings = settingsState.settings;
          final naturalToday = settings.logicalDay(now);
          final activeDayKey = settings.activeDayKey(now);
          final isPlanningTomorrow = settings.isDayEndedEarly(now);

          return BlocBuilder<TasksCubit, TasksState>(
            builder: (context, tasksState) {
              final todayItems = tasksState.tasksForDay(activeDayKey);
              final todayTitlesLower = todayItems
                  .map((it) => it.title.trim().toLowerCase())
                  .toSet();
              final todayGoalIds = todayItems
                  .map((it) => it.sourceGoalId)
                  .whereType<String>()
                  .toSet();

              return BlocBuilder<GoalsCubit, GoalsState>(
                builder: (context, state) {
                  if (state.fetch.isLoading) {
                    return AnimatedSwitcher(
                      duration: AppProps.medium,
                      child: const _GoalsShimmer(
                        key: ValueKey('goals_shimmer'),
                      ),
                    );
                  }

                  final weeklyProgress =
                      GoalProgressCalculator.computeHorizonProgress(
                    ref: const GoalHorizonRef.weekly(),
                    goals: state.goals,
                    tasks: tasksState.tasks,
                    today: naturalToday,
                    weekStartsMonday: settings.weekStartMonday,
                  );
                  final monthlyProgress =
                      GoalProgressCalculator.computeHorizonProgress(
                    ref: const GoalHorizonRef.monthly(),
                    goals: state.goals,
                    tasks: tasksState.tasks,
                    today: naturalToday,
                    weekStartsMonday: settings.weekStartMonday,
                  );
                  final customHorizons = state.sortedCustomHorizons;
                  final customProgressList = [
                    for (final h in customHorizons)
                      GoalProgressCalculator.computeHorizonProgress(
                        ref: GoalHorizonRef.custom(h.id),
                        customHorizon: h,
                        goals: state.goals,
                        tasks: tasksState.tasks,
                        today: naturalToday,
                        weekStartsMonday: settings.weekStartMonday,
                      ),
                  ];
                  final completedGoals = state.completedGoals;

                  return AnimatedSwitcher(
                    duration: AppProps.medium,
                    child: SafeArea(
                      key: const ValueKey('goals_content'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _GoalsHeader(
                            activeCount: state.activeGoals.length,
                            completedCount: completedGoals.length,
                            onAddGoal: () => screenState.openCreateGoalSheet(
                              context,
                              activeDayKey: activeDayKey,
                              isPlanningTomorrow: isPlanningTomorrow,
                            ),
                          ),
                          Expanded(
                            child: ListView(
                              padding: Space.only(4, 20, 24, 20),
                              children: [
                                _HorizonListCard(
                                  rows: [
                                    _HorizonRowData(
                                      ref: const GoalHorizonRef.weekly(),
                                      badge: GoalHorizonBadge.forHorizon(
                                        type: GoalHorizonType.weekly,
                                      ),
                                      title: 'This Week',
                                      subtitle: _buildSubtitle(
                                        countdown: weeklyProgress.countdownLabel,
                                        completed: weeklyProgress.completedGoals,
                                        total: weeklyProgress.totalGoals,
                                      ),
                                      activeCount: weeklyProgress.activeGoals,
                                      percent: weeklyProgress.totalGoals > 0
                                          ? weeklyProgress.percent
                                          : null,
                                      onTap: () => screenState.openHorizon(
                                        context,
                                        const GoalHorizonRef.weekly(),
                                      ),
                                    ),
                                    _HorizonRowData(
                                      ref: const GoalHorizonRef.monthly(),
                                      badge: GoalHorizonBadge.forHorizon(
                                        type: GoalHorizonType.monthly,
                                      ),
                                      title: 'This Month',
                                      subtitle: _buildSubtitle(
                                        countdown:
                                            monthlyProgress.countdownLabel,
                                        completed:
                                            monthlyProgress.completedGoals,
                                        total: monthlyProgress.totalGoals,
                                      ),
                                      activeCount: monthlyProgress.activeGoals,
                                      percent: monthlyProgress.totalGoals > 0
                                          ? monthlyProgress.percent
                                          : null,
                                      onTap: () => screenState.openHorizon(
                                        context,
                                        const GoalHorizonRef.monthly(),
                                      ),
                                    ),
                                  ],
                                ),
                                Space.y.t20,
                                _CustomHorizonsSectionHeader(
                                  onNewHorizon: () =>
                                      screenState.openCreateHorizonSheet(
                                    context,
                                  ),
                                ),
                                Space.y.t08,
                                if (customHorizons.isEmpty)
                                  _NewCustomHorizonStarterCard(
                                    onTap: () =>
                                        screenState.openCreateHorizonSheet(
                                      context,
                                    ),
                                  )
                                else
                                  _HorizonListCard(
                                    rows: [
                                      for (var i = 0;
                                          i < customHorizons.length;
                                          i++)
                                        _buildCustomRow(
                                          context: context,
                                          screenState: screenState,
                                          horizon: customHorizons[i],
                                          progress: customProgressList[i],
                                          today: naturalToday,
                                        ),
                                    ],
                                  ),
                                if (completedGoals.isNotEmpty) ...[
                                  Space.y.t16,
                                  _CompletedGoalsDropdown(
                                    completedGoals: completedGoals,
                                    customHorizonsById: {
                                      for (final h in customHorizons) h.id: h,
                                    },
                                    expanded: screenState.showCompleted,
                                    today: naturalToday,
                                    activeDayKey: activeDayKey,
                                    isPlanningTomorrow: isPlanningTomorrow,
                                    todayTitlesLower: todayTitlesLower,
                                    todayGoalIds: todayGoalIds,
                                    todayItems: todayItems,
                                    tasksForGoal: tasksState.tasksForGoal,
                                    onToggleExpand:
                                        screenState.toggleShowCompleted,
                                    onClearAll: () =>
                                        screenState.confirmClearCompleted(
                                      context,
                                      completedGoals.length,
                                    ),
                                    onToggleGoal: (g) =>
                                        GoalsCubit.c(context).toggleGoal(g),
                                    onTapGoal: (g) =>
                                        screenState.openEditGoalSheet(
                                      context,
                                      goal: g,
                                      todayTitlesLower: todayTitlesLower,
                                      todayGoalIds: todayGoalIds,
                                      isPlanningTomorrow: isPlanningTomorrow,
                                      todayItems: todayItems,
                                      now: now,
                                      settings: settings,
                                    ),
                                    onDeleteGoal: (g) =>
                                        screenState.deleteWithUndo(context, g),
                                    onToggleSubtask: (subtask) =>
                                        TasksCubit.c(context).toggleTask(
                                      subtask,
                                      settings: settings,
                                      activeDayKey: activeDayKey,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _buildSubtitle({
    required String countdown,
    required int completed,
    required int total,
  }) {
    if (total == 0) return countdown;
    return '$countdown · $completed/$total done';
  }

  _HorizonRowData _buildCustomRow({
    required BuildContext context,
    required _ScreenState screenState,
    required CustomGoalHorizon horizon,
    required HorizonGoalProgress progress,
    required DateTime today,
  }) {
    final timeline = GoalPeriodHelper.customTimelineSummary(horizon, today);
    final parts = <String>[
      if (timeline.rangeLabel.isNotEmpty) timeline.rangeLabel,
      if (timeline.countdownLabel.isNotEmpty) timeline.countdownLabel,
      if (progress.totalGoals > 0)
        '${progress.completedGoals}/${progress.totalGoals} done',
    ];
    return _HorizonRowData(
      ref: GoalHorizonRef.custom(horizon.id),
      badge: GoalHorizonBadge.forHorizon(
        type: GoalHorizonType.custom,
        customHorizon: horizon,
      ),
      title: horizon.name,
      subtitle: parts.join(' · '),
      isWarningSubtitle: timeline.isEnded && progress.activeGoals > 0,
      activeCount: progress.activeGoals,
      percent: progress.totalGoals > 0 ? progress.percent : null,
      onTap: () => screenState.openHorizon(
        context,
        GoalHorizonRef.custom(horizon.id),
      ),
      onLongPress: () => screenState.openEditHorizonSheet(
        context,
        horizon: horizon,
        linkedGoalCount: progress.totalGoals,
      ),
    );
  }
}
