import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_aggregator.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_models.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/goals_progress_strip.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/habit_progress_card.dart';
import 'package:unbroken_mobile/features/core/progress/widgets/progress_trend_card.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/misc/app_empty_state.dart';
import 'package:unbroken_mobile/shared/widgets/design/shimmer/app_shimmer.dart';

part '_state.dart';
part 'listeners/_progress_range_listener.dart';
part 'widgets/_momentum_summary_row.dart';
part 'widgets/_progress_empty_body.dart';
part 'widgets/_progress_header.dart';
part 'widgets/_progress_shimmer.dart';

class ProgressScreen extends StatelessWidget {
  final VoidCallback? onOpenGoals;

  const ProgressScreen({super.key, this.onOpenGoals});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (ctx) => _ScreenState(ctx),
      child: _Body(onOpenGoals: onOpenGoals),
    );
  }
}

class _Body extends StatelessWidget {
  final VoidCallback? onOpenGoals;

  const _Body({this.onOpenGoals});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final now = DateTime.now();

    return Screen(
      scaffoldBackgroundColor: Colors.transparent,
      belowBuilders: const [_ProgressRangeListener()],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settingsState) {
          final settings = settingsState.settings;
          final range = ProgressRange.fromKey(settings.progressRange);

          return BlocBuilder<HabitsCubit, HabitsState>(
            builder: (context, habitsState) {
              return BlocBuilder<FocusCubit, FocusState>(
                builder: (context, focusState) {
                  return BlocBuilder<GoalsCubit, GoalsState>(
                    builder: (context, goalsState) {
                      final tasksCubit = TasksCubit.maybeOf(context, true);
                      final tasks =
                          tasksCubit?.state.tasks ?? const <UpcomingTask>[];

                      final isLoading =
                          habitsState.fetch.isLoading ||
                          focusState.fetch.isLoading;

                      if (isLoading) {
                        return AnimatedSwitcher(
                          duration: AppProps.medium,
                          child: const _ProgressShimmer(
                            key: ValueKey('progress_shimmer'),
                          ),
                        );
                      }

                      final habitsWindow = HabitsCubit.c(
                        context,
                      ).observedWindowDays;
                      final focusWindow = FocusCubit.c(
                        context,
                      ).observedWindowDays;
                      final minWindow = habitsWindow < focusWindow
                          ? habitsWindow
                          : focusWindow;

                      final snapshot = ProgressAggregator.compute(
                        activeHabits: habitsState.activeHabits(
                          settings.habitOrder,
                        ),
                        entries: habitsState.entries,
                        focusList: focusState.focusList,
                        goals: goalsState.goals,
                        customHorizons: goalsState.customHorizons,
                        tasks: tasks,
                        settings: settings,
                        range: range,
                        now: now,
                        observedWindowDays: minWindow,
                      );

                      final isEmpty =
                          snapshot.habitSummaries.isEmpty &&
                          snapshot.taskSummary.trackedDaysInRange == 0 &&
                          !snapshot.goalsSummary.hasAnyData;

                      final effectiveChartIndex = _resolveChartIndex(
                        scrubbedIndex: screenState.scrubbedChartIndex,
                        selectedDay: screenState.selectedDay,
                        points: snapshot.chartPoints,
                      );

                      return AnimatedSwitcher(
                        duration: AppProps.medium,
                        child: SafeArea(
                          key: const ValueKey('progress_content'),
                          child: isEmpty
                              ? _ProgressEmptyBody(
                                  snapshot: snapshot,
                                  onRangeChanged: (r) =>
                                      screenState.onRangeChanged(context, r),
                                )
                              : ListView(
                                  padding: Space.h.t20,
                                  children: [
                                    Space.y.t16,
                                    _ProgressHeader(
                                      selectedRange: range,
                                      startDay: snapshot.startDay,
                                      endDay: snapshot.endDay,
                                      deltaVsPreviousPercent:
                                          snapshot.deltaVsPreviousPercent,
                                      onRangeChanged: (r) => screenState
                                          .onRangeChanged(context, r),
                                    ),
                                    Space.y.t16,
                                    _MomentumSummaryRow(
                                      consistencyPercent:
                                          snapshot.consistencyPercent,
                                      unbrokenDaysCount:
                                          snapshot.unbrokenDaysCount,
                                      bestHabitStreak: snapshot.bestHabitStreak,
                                    ),
                                    Space.y.t16,
                                    ProgressTrendCard(
                                      snapshot: snapshot,
                                      filter: screenState.filter,
                                      selectedIndex: effectiveChartIndex,
                                      onFilterChanged: screenState.setFilter,
                                      onSelectIndex: (idx) =>
                                          screenState.onScrubChartIndex(
                                            idx,
                                            snapshot.chartPoints,
                                          ),
                                    ),
                                    if (snapshot.goalsSummary.hasAnyData) ...[
                                      Space.y.t16,
                                      GoalsProgressStrip(
                                        summary: snapshot.goalsSummary,
                                        range: range,
                                        onOpenGoals: onOpenGoals,
                                      ),
                                    ],
                                    if (snapshot.habitSummaries.isNotEmpty) ...[
                                      Space.y.t20,
                                      Text(
                                        'HABITS',
                                        style: AppText.l1b
                                            .cl(AppTheme.c.subText)
                                            .copyWith(letterSpacing: 1.2),
                                      ),
                                      Space.y.t12,
                                      for (final summary
                                          in snapshot.habitSummaries) ...[
                                        HabitProgressCard(
                                          summary: summary,
                                          range: range,
                                          today: snapshot.endDay,
                                          weekStartsMonday:
                                              settings.weekStartMonday,
                                        ),
                                        Space.y.t12,
                                      ],
                                    ],
                                    Space.y.t16,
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
      ),
    );
  }

  int? _resolveChartIndex({
    required int? scrubbedIndex,
    required DateTime? selectedDay,
    required List<ProgressChartPoint> points,
  }) {
    if (scrubbedIndex != null &&
        scrubbedIndex >= 0 &&
        scrubbedIndex < points.length) {
      return scrubbedIndex;
    }
    if (selectedDay != null) {
      for (var i = 0; i < points.length; i++) {
        final pt = points[i];
        if (!pt.isWeeklyBucket && pt.startDay == selectedDay) {
          return i;
        }
      }
    }
    return null;
  }
}
