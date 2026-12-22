import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/active_task_controls_sheet.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/start_doing_sheet.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/focus_list_card.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/models/entry.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_reorder_sheet.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_row_card.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/today_hero_card.dart';
import 'package:unbroken_mobile/features/core/home/domain/today_summary_calculator.dart';
import 'package:unbroken_mobile/features/core/home/widgets/end_day_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/pull_task_sheet.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_reorder_list.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_text.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/app_icon_button.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/shimmer/app_shimmer.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_dashboard_header.dart';
part 'widgets/_empty_habits_card.dart';
part 'widgets/_end_day_footer_card.dart';
part 'widgets/_habits_section_header.dart';
part 'widgets/_today_shimmer.dart';
part 'widgets/_work_time_sheet.dart';

class TodayScreen extends StatelessWidget {
  final DateTime Function()? nowBuilder;

  const TodayScreen({super.key, this.nowBuilder});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(nowBuilder: nowBuilder),
      child: _Body(nowBuilder: nowBuilder),
    );
  }
}

class _Body extends StatelessWidget {
  final DateTime Function()? nowBuilder;

  const _Body({this.nowBuilder});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final now = nowBuilder?.call() ?? DateTime.now();

    return Material(
      type: MaterialType.transparency,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settingsState) {
          final settings = settingsState.settings;
          final naturalToday = settings.logicalDay(now);
          final naturalTodayKey = settings.logicalDayKey(now);
          final activeDay = settings.activeDay(now);
          final activeDayKey = settings.activeDayKey(now);
          final isPlanningTomorrow = settings.isDayEndedEarly(now);
          final canEndDayEarly = settings.canEndDayEarly(now);

          return BlocBuilder<HabitsCubit, HabitsState>(
            builder: (context, habitsState) {
              return BlocBuilder<FocusCubit, FocusState>(
                builder: (context, focusState) {
                  return BlocBuilder<TasksCubit, TasksState>(
                    builder: (context, tasksState) {
                      return BlocBuilder<GoalsCubit, GoalsState>(
                        builder: (context, goalsState) {
                          if (habitsState.fetch.isLoading ||
                              focusState.fetch.isLoading ||
                              (tasksState.fetch.isLoading &&
                                  tasksState.tasks.isEmpty)) {
                            return AnimatedSwitcher(
                              duration: AppProps.medium,
                              child: const _TodayShimmer(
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
                          final activeTasks = tasksState.tasksForDay(
                            activeDayKey,
                            dayEndHour: settings.dayEndHour,
                          );
                          final activeTaskIds =
                              activeTasks.map((t) => t.id).toSet();
                          final currentDoingTaskId = ActiveTaskCubit.maybeOf(
                            context,
                            true,
                          )?.state.session?.taskId;
                          final completedHabitIds = isPlanningTomorrow
                              ? const <String>{}
                              : orderedActive
                                    .where(
                                      (h) => habitsState.isCompleted(
                                        habit: h,
                                        asOf: now,
                                        settings: settings,
                                      ),
                                    )
                                    .map((h) => h.id)
                                    .toSet();
                          final upNext = DaySchedulePlanner.resolveUpNext(
                            dayTasks: activeTasks,
                            dayKey: activeDayKey,
                            now: now,
                            settings: settings,
                            activeTaskId: currentDoingTaskId,
                            scheduledHabits: orderedActive,
                            completedHabitIds: completedHabitIds,
                          );
                          final unpushedDueCount = tasksState.unpushedDueCount(
                            today: naturalToday,
                            activeDayKey: activeDayKey,
                            activeTaskIds: activeTaskIds,
                          );
                          final summary = TodaySummaryCalculator.compute(
                            activeHabits: orderedActive,
                            entries: habitsState.entries,
                            todayTasks: activeTasks,
                            now: now,
                            settings: settings,
                          );

                          final hasPullableSources =
                              AuthCubit.c(context).state.user != null ||
                              tasksState.activeTasks.isNotEmpty ||
                              goalsState.activeGoals.isNotEmpty;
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
                                    naturalToday: naturalToday,
                                    greeting: summary.greeting,
                                    onOpenSettings: () =>
                                        screenState.openSettings(context),
                                  ),
                                  Space.y.t16,
                                  TodayHeroCard(
                                    summary: summary,
                                    dayEndHour: settings.dayEndHour,
                                    onTapWorkTime: () => screenState
                                        .openWorkTimeBreakdown(
                                          context,
                                          summary,
                                          onOpenDayPlan: () => screenState
                                              .openDayPlan(
                                                context,
                                                nowBuilder: nowBuilder,
                                              ),
                                        ),
                                  ),
                                  Space.y.t16,
                                  FocusListCard(
                                    today: activeDay,
                                    now: now,
                                    settings: settings,
                                    upNext: upNext,
                                    activeTaskId: currentDoingTaskId,
                                    onOpenDayPlan: () =>
                                        screenState.openDayPlan(
                                          context,
                                          nowBuilder: nowBuilder,
                                        ),
                                    onStartDoing: isPlanningTomorrow
                                        ? null
                                        : (task) =>
                                              screenState.openStartDoingSheet(
                                                context,
                                                task: task,
                                                dayKey: activeDayKey,
                                              ),
                                    onTapActiveTask: () => screenState
                                        .openActiveTaskControls(context),
                                    showPullTasks: hasPullableSources,
                                    unpushedDueCount: unpushedDueCount,
                                    upcomingTasks: tasksState.activeTasks,
                                    onPullTasks: () => screenState.openPullTasks(
                                      context,
                                      tasksState,
                                      now,
                                      naturalToday,
                                      settings,
                                    ),
                                    onPickUpcomingTask: (task) =>
                                        screenState.pickUpcomingTask(
                                          context,
                                          task: task,
                                          now: now,
                                          settings: settings,
                                        ),
                                    onSendTaskToTasks: (task) =>
                                        screenState.sendTaskToTasks(
                                          context,
                                          task: task,
                                          now: now,
                                          settings: settings,
                                        ),
                                    onTaskDeleted: (task) =>
                                        screenState.showTaskUndoSnackbar(
                                          context,
                                          task,
                                        ),
                                  ),
                                  Space.y.t20,
                                  _HabitsSectionHeader(
                                    completed: summary.habitsCompleted,
                                    total: summary.habitsTotal,
                                    isPlanningTomorrow: isPlanningTomorrow,
                                    canReorder: orderedActive.length >= 2,
                                    onReorder: () =>
                                        screenState.openReorderSheet(
                                          context,
                                          orderedActive,
                                        ),
                                    onAddHabit: () =>
                                        screenState.openHabitForm(context),
                                  ),
                                  Space.y.t12,
                                  if (displayHabits.isEmpty)
                                    _EmptyHabitsCard(
                                      onCreate: () =>
                                          screenState.openHabitForm(context),
                                    )
                                  else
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
                                              showCoachMark &&
                                              i == firstUndoneIndex,
                                          isAtRisk:
                                              !isPlanningTomorrow &&
                                              summary.isAtRisk,
                                          onTap: () =>
                                              screenState.openHabitDetail(
                                                context,
                                                habit,
                                              ),
                                          onToggle: () =>
                                              screenState.toggleHabitCheckIn(
                                                context,
                                                habit: habit,
                                                now: now,
                                                activeDay: activeDay,
                                                naturalToday: naturalToday,
                                                isPlanningTomorrow:
                                                    isPlanningTomorrow,
                                                settings: settings,
                                              ),
                                        );
                                      },
                                    ),
                                  if (canEndDayEarly && !isPlanningTomorrow) ...[
                                    Space.y.t20,
                                    _EndDayFooterCard(
                                      isUnbroken: summary.isUnbroken,
                                      onTap: () => screenState.openEndDaySheet(
                                        context,
                                        now: now,
                                        naturalToday: naturalToday,
                                        naturalTodayKey: naturalTodayKey,
                                        settings: settings,
                                        activeHabits: orderedActive,
                                        entries: habitsState.entries,
                                        tasksState: tasksState,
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
        },
      ),
    );
  }
}
