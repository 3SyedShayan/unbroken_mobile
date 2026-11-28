import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/focus_list_card.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/pull_goal_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/models/entry.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_reorder_sheet.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_row_card.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/today_hero_card.dart';
import 'package:unbroken_mobile/features/core/home/domain/today_summary_calculator.dart';
import 'package:unbroken_mobile/features/core/home/widgets/end_day_sheet.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_reorder_list.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_text.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/shimmer/app_shimmer.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_add_habit_button.dart';
part 'widgets/_dashboard_header.dart';
part 'widgets/_empty_habits_card.dart';
part 'widgets/_habits_section_header.dart';
part 'widgets/_today_shimmer.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context);
    final now = DateTime.now();

    return Screen(
      scaffoldBackgroundColor: Colors.transparent,
      child: BlocBuilder<SettingsCubit, SettingsState>(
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
                            (f) => goalsState
                                .activeGoalsForFolder(f.id)
                                .isNotEmpty,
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
                                onEndDayEarly: () => screenState.openEndDaySheet(
                                  context,
                                  now: now,
                                  naturalToday: naturalToday,
                                  naturalTodayKey: naturalTodayKey,
                                  settings: settings,
                                  activeHabits: orderedActive,
                                  entries: habitsState.entries,
                                  focusState: focusState,
                                ),
                                onReopenToday: () => screenState.reopenToday(
                                  context,
                                  naturalToday,
                                ),
                              ),
                              Space.y.t16,
                              TodayHeroCard(
                                summary: summary,
                                dayEndHour: settings.dayEndHour,
                                onReopenToday: isPlanningTomorrow
                                    ? () => screenState.reopenToday(
                                          context,
                                          naturalToday,
                                        )
                                    : null,
                              ),
                              Space.y.t16,
                              FocusListCard(
                                today: activeDay,
                                now: now,
                                settings: settings,
                                showPullFromGoals: hasPullableGoals,
                                onPullFromGoals: () =>
                                    screenState.openPullFromGoals(
                                      context,
                                      focusState,
                                      now,
                                      settings,
                                    ),
                                onTaskDeleted: (item, index) =>
                                    screenState.showTaskUndoSnackbar(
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
                                onReorder: () => screenState.openReorderSheet(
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
                                          showCoachMark &&
                                          i == firstUndoneIndex,
                                      isAtRisk:
                                          !isPlanningTomorrow &&
                                          summary.isAtRisk,
                                      onTap: () => screenState.openHabitDetail(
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
                                Space.y.t12,
                                _AddHabitButton(
                                  onTap: () =>
                                      screenState.openHabitForm(context),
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
      ),
    );
  }
}
