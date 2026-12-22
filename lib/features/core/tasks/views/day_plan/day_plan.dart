import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/active_task_controls_sheet.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/start_doing_sheet.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_schedule_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/task_schedule_sheet.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_checkmark.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/app_icon_button.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_day_plan_header.dart';
part 'widgets/_slot_quick_pick_sheet.dart';
part 'widgets/_timeline_grid.dart';
part 'widgets/_unscheduled_tray.dart';

class DayPlanScreen extends StatelessWidget {
  final DateTime Function()? nowBuilder;

  const DayPlanScreen({super.key, this.nowBuilder});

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

    return Screen(
      child: Container(
        decoration: BoxDecoration(gradient: AppTheme.c.screenGradient),
        child: SafeArea(
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settingsState) {
              final settings = settingsState.settings;
              final dayKey = settings.activeDayKey(now);
              final activeDay = settings.activeDay(now);
              final naturalToday = settings.logicalDay(now);
              final isPlanningTomorrow = settings.isDayEndedEarly(now);
              final activeTaskId = ActiveTaskCubit.maybeOf(
                context,
                true,
              )?.state.session?.taskId;

              return BlocBuilder<HabitsCubit, HabitsState>(
                builder: (context, habitsState) {
                  final activeHabits = habitsState.activeHabits(
                    settings.habitOrder,
                  );
                  final scheduledHabits = activeHabits
                      .where((h) => h.isScheduled)
                      .toList(growable: false);
                  final unscheduledHabits = activeHabits
                      .where((h) => !h.isScheduled)
                      .toList(growable: false);
                  final completedHabitIds = isPlanningTomorrow
                      ? const <String>{}
                      : activeHabits
                            .where(
                              (h) => habitsState.isCompletedForDay(
                                habit: h,
                                day: DaySettings.startOfDay(dayKey) ??
                                    activeDay,
                              ),
                            )
                            .map((h) => h.id)
                            .toSet();

                  return BlocBuilder<TasksCubit, TasksState>(
                    builder: (context, tasksState) {
                      final dayTasks = tasksState.tasksForDay(
                        dayKey,
                        dayEndHour: settings.dayEndHour,
                      );
                      final validTasks = dayTasks
                          .where((t) => t.title.trim().isNotEmpty)
                          .toList(growable: false);
                      final scheduledTaskCount = validTasks
                          .where(
                            (t) =>
                                DaySchedulePlanner.sanitizeStartMinutes(
                                  t.scheduledStartMinutes,
                                ) !=
                                null,
                          )
                          .length;
                      final scheduledCount =
                          scheduledTaskCount + scheduledHabits.length;
                      final totalCount =
                          validTasks.length + activeHabits.length;
                      final passedIncomplete = validTasks
                          .where(
                            (t) => DaySchedulePlanner.isBlockPassed(
                              task: t,
                              now: now,
                              settings: settings,
                              isPlanningTomorrow: isPlanningTomorrow,
                            ),
                          )
                          .toList(growable: false);
                      final unscheduledIncomplete = validTasks
                          .where(
                            (t) =>
                                !t.isCompleted &&
                                DaySchedulePlanner.sanitizeStartMinutes(
                                      t.scheduledStartMinutes,
                                    ) ==
                                    null,
                          )
                          .toList(growable: false);
                      final needsPlanningTasks = <UpcomingTask>[
                        ...passedIncomplete,
                        ...unscheduledIncomplete,
                      ];
                      var plannedMinutes = 0;
                      for (final t in validTasks) {
                        if (DaySchedulePlanner.sanitizeStartMinutes(
                              t.scheduledStartMinutes,
                            ) !=
                            null) {
                          plannedMinutes +=
                              DaySchedulePlanner.effectiveDurationMinutes(t);
                        }
                      }
                      for (final h in scheduledHabits) {
                        plannedMinutes +=
                            DaySchedulePlanner.effectiveHabitDurationMinutes(h);
                      }

                      screenState.scheduleInitialScroll(
                        now: now,
                        settings: settings,
                        isPlanningTomorrow: isPlanningTomorrow,
                        dayTasks: validTasks,
                        scheduledHabits: scheduledHabits,
                      );

                      UpcomingTask? selectedTask;
                      if (screenState.selectedTaskId != null) {
                        for (final t in needsPlanningTasks) {
                          if (t.id == screenState.selectedTaskId) {
                            selectedTask = t;
                            break;
                          }
                        }
                      }

                      Habit? selectedHabit;
                      if (screenState.selectedHabitId != null) {
                        for (final h in unscheduledHabits) {
                          if (h.id == screenState.selectedHabitId) {
                            selectedHabit = h;
                            break;
                          }
                        }
                      }

                      return Column(
                        children: [
                          _DayPlanHeader(
                            isPlanningTomorrow: isPlanningTomorrow,
                            scheduledCount: scheduledCount,
                            totalCount: totalCount,
                            plannedMinutes: plannedMinutes,
                            canAutoFill: needsPlanningTasks.isNotEmpty,
                            onBack: () => Navigator.of(context).maybePop(),
                            onAutoFill: () => screenState.runAutoFill(
                              context,
                              dayKey: dayKey,
                              now: now,
                              settings: settings,
                              isPlanningTomorrow: isPlanningTomorrow,
                              scheduledHabits: scheduledHabits,
                              completedHabitIds: completedHabitIds,
                            ),
                          ),
                          Expanded(
                            child: _TimelineGrid(
                              controller: screenState.timelineController,
                              dayTasks: validTasks,
                              scheduledHabits: scheduledHabits,
                              completedHabitIds: completedHabitIds,
                              now: now,
                              settings: settings,
                              isPlanningTomorrow: isPlanningTomorrow,
                              showEarlierHours: screenState.showEarlierHours,
                              onToggleEarlierHours:
                                  screenState.toggleEarlierHours,
                              activeTaskId: activeTaskId,
                              selectedTask: selectedTask,
                              selectedHabit: selectedHabit,
                              onTapSlot: (wallHourMinutes, preferredOffset) {
                                if (selectedHabit != null) {
                                  screenState.placeSelectedHabitAt(
                                    context,
                                    habit: selectedHabit,
                                    dayTasks: validTasks,
                                    scheduledHabits: scheduledHabits,
                                    completedHabitIds: completedHabitIds,
                                    hourWallMinutes: wallHourMinutes,
                                    preferredOffsetInHour: preferredOffset,
                                    now: now,
                                    settings: settings,
                                  );
                                } else if (selectedTask != null) {
                                  screenState.placeSelectedTaskAt(
                                    context,
                                    task: selectedTask,
                                    dayTasks: validTasks,
                                    scheduledHabits: scheduledHabits,
                                    completedHabitIds: completedHabitIds,
                                    dayKey: dayKey,
                                    hourWallMinutes: wallHourMinutes,
                                    preferredOffsetInHour: preferredOffset,
                                    now: now,
                                    settings: settings,
                                    isPlanningTomorrow: isPlanningTomorrow,
                                  );
                                } else {
                                  screenState.openSlotQuickPick(
                                    context,
                                    hourWallMinutes: wallHourMinutes,
                                    preferredOffsetInHour: preferredOffset,
                                    dayTasks: validTasks,
                                    scheduledHabits: scheduledHabits,
                                    completedHabitIds: completedHabitIds,
                                    unscheduledHabits: unscheduledHabits,
                                    dayKey: dayKey,
                                    now: now,
                                    settings: settings,
                                    isPlanningTomorrow: isPlanningTomorrow,
                                    passedTasks: passedIncomplete,
                                    unscheduledTasks: unscheduledIncomplete,
                                  );
                                }
                              },
                              onTapBlock: (task) =>
                                  screenState.openScheduleSheet(
                                    context,
                                    task: task,
                                    dayTasks: validTasks,
                                    scheduledHabits: scheduledHabits,
                                    completedHabitIds: completedHabitIds,
                                    dayKey: dayKey,
                                    now: now,
                                    settings: settings,
                                    isPlanningTomorrow: isPlanningTomorrow,
                                  ),
                              onToggleBlock: (task) =>
                                  TasksCubit.c(context).toggleTask(
                                    task,
                                    settings: settings,
                                    activeDayKey: dayKey,
                                  ),
                              onTapHabitBlock: (habit) =>
                                  screenState.openHabitScheduleSheet(
                                    context,
                                    habit: habit,
                                    dayTasks: validTasks,
                                    scheduledHabits: scheduledHabits,
                                    completedHabitIds: completedHabitIds,
                                    now: now,
                                    settings: settings,
                                  ),
                              onToggleHabitBlock: (habit) =>
                                  screenState.toggleHabitCheckIn(
                                    context,
                                    habit: habit,
                                    now: now,
                                    activeDay: activeDay,
                                    naturalToday: naturalToday,
                                    isPlanningTomorrow: isPlanningTomorrow,
                                    settings: settings,
                                  ),
                              onStartDoing: isPlanningTomorrow
                                  ? null
                                  : (task) => screenState.openStartDoingSheet(
                                      context,
                                      task: task,
                                      dayKey: dayKey,
                                    ),
                              onTapActiveDoing: () =>
                                  screenState.openActiveTaskControls(context),
                            ),
                          ),
                          _UnscheduledTray(
                            passedTasks: passedIncomplete,
                            unscheduledTasks: unscheduledIncomplete,
                            unscheduledHabits: unscheduledHabits,
                            selectedTask: selectedTask,
                            selectedHabit: selectedHabit,
                            onSelectTask: (task) => screenState.selectTask(
                              screenState.selectedTaskId == task.id
                                  ? null
                                  : task.id,
                            ),
                            onSelectHabit: (habit) => screenState.selectHabit(
                              screenState.selectedHabitId == habit.id
                                  ? null
                                  : habit.id,
                            ),
                            onPickTimeForSelected: selectedHabit != null
                                ? () {
                                    final target = selectedHabit!;
                                    screenState.selectHabit(null);
                                    screenState.openHabitScheduleSheet(
                                      context,
                                      habit: target,
                                      dayTasks: validTasks,
                                      scheduledHabits: scheduledHabits,
                                      completedHabitIds: completedHabitIds,
                                      now: now,
                                      settings: settings,
                                    );
                                  }
                                : (selectedTask == null
                                      ? null
                                      : () {
                                          final target = selectedTask!;
                                          screenState.selectTask(null);
                                          screenState.openScheduleSheet(
                                            context,
                                            task: target,
                                            dayTasks: validTasks,
                                            scheduledHabits: scheduledHabits,
                                            completedHabitIds:
                                                completedHabitIds,
                                            dayKey: dayKey,
                                            now: now,
                                            settings: settings,
                                            isPlanningTomorrow:
                                                isPlanningTomorrow,
                                          );
                                        }),
                            onCancelSelection: screenState.clearSelection,
                            onAddTask: () => screenState.openAddFromTray(
                              context,
                              dayTasks: validTasks,
                              scheduledHabits: scheduledHabits,
                              completedHabitIds: completedHabitIds,
                              unscheduledHabits: unscheduledHabits,
                              dayKey: dayKey,
                              now: now,
                              settings: settings,
                              isPlanningTomorrow: isPlanningTomorrow,
                              passedTasks: passedIncomplete,
                              unscheduledTasks: unscheduledIncomplete,
                            ),
                          ),
                        ],
                      );
                    },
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
