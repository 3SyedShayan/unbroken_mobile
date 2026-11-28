import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/habits/domain/habit_metrics.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/flame_hero.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/month_heatmap.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/heatmap/app_activity_heatmap.dart';

part '_state.dart';
part 'widgets/_detail_header.dart';
part 'widgets/_heatmaps_section.dart';
part 'widgets/_hero_flame_block.dart';
part 'widgets/_stat_cards.dart';
part 'widgets/_this_week_section.dart';

class HabitDetailScreen extends StatelessWidget {
  final Habit habit;

  const HabitDetailScreen({super.key, required this.habit});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (ctx) => _ScreenState(ctx, initialHabit: habit),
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
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: SafeArea(
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settingsState) {
              final settings = settingsState.settings;
              final today = settings.logicalDay(now);

              return BlocBuilder<HabitsCubit, HabitsState>(
                builder: (context, habitsState) {
                  final liveHabit = habitsState.habits.firstWhere(
                    (h) => h.id == screenState.initialHabit.id,
                    orElse: () => screenState.initialHabit,
                  );

                  final metrics = HabitMetrics(
                    habit: liveHabit,
                    entries: habitsState.entries,
                    settings: settings,
                    now: now,
                  );

                  final isDone = habitsState.isCompletedForDay(
                    habit: liveHabit,
                    day: today,
                  );

                  final completedKeys = habitsState.entries
                      .where((e) => e.habitId == liveHabit.id)
                      .map((e) => e.logicalDayKey)
                      .toSet();

                  return Column(
                    children: [
                      _DetailHeader(
                        habit: liveHabit,
                        onBack: () => Navigator.pop(context),
                        onEdit: () => screenState.openEdit(context, liveHabit),
                      ),
                      Expanded(
                        child: ListView(
                          padding: Space.h.t20,
                          children: [
                            Space.y.t12,
                            _HeroFlameBlock(
                              habit: liveHabit,
                              currentStreak: metrics.stats.current,
                              isDone: isDone,
                              onToggle: () =>
                                  HabitsCubit.c(context).toggleCheckInForDay(
                                    habit: liveHabit,
                                    day: today,
                                    settings: settings,
                                  ),
                            ),
                            Space.y.t20,
                            _StatCards(metrics: metrics),
                            Space.y.t24,
                            _ThisWeekSection(
                              habit: liveHabit,
                              today: today,
                              weekStartsMonday: settings.weekStartMonday,
                              isDone: (d) => habitsState.isCompletedForDay(
                                habit: liveHabit,
                                day: d,
                              ),
                              onToggleDay: (d) => screenState.confirmAndToggle(
                                context: context,
                                habit: liveHabit,
                                targetDay: d,
                                today: today,
                                isDone: habitsState.isCompletedForDay(
                                  habit: liveHabit,
                                  day: d,
                                ),
                                settings: settings,
                              ),
                            ),
                            Space.y.t24,
                            _HeatmapsSection(
                              habit: liveHabit,
                              today: today,
                              weekStartsMonday: settings.weekStartMonday,
                              completedKeys: completedKeys,
                              isDone: (d) => habitsState.isCompletedForDay(
                                habit: liveHabit,
                                day: d,
                              ),
                              onToggleDay: (d) => screenState.confirmAndToggle(
                                context: context,
                                habit: liveHabit,
                                targetDay: d,
                                today: today,
                                isDone: habitsState.isCompletedForDay(
                                  habit: liveHabit,
                                  day: d,
                                ),
                                settings: settings,
                              ),
                            ),
                            Space.y.t32,
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
