import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/task_estimate_badge.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/task_estimate_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/domain/streak_calculator.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/task_detail_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/task_schedule_sheet.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_checkmark.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_reorder_list.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_text.dart';

part '_focus_controls.dart';
part '_focus_header.dart';
part '_focus_row.dart';

class FocusListCard extends StatefulWidget {
  final DateTime today;
  final DateTime now;
  final DaySettings settings;
  final UpNextBlock? upNext;
  final bool showPullTasks;
  final int unpushedDueCount;
  final List<UpcomingTask> upcomingTasks;
  final VoidCallback? onPullTasks;
  final ValueChanged<UpcomingTask>? onPickUpcomingTask;
  final ValueChanged<UpcomingTask>? onSendTaskToTasks;
  final ValueChanged<UpcomingTask>? onTaskDeleted;
  final String? activeTaskId;
  final ValueChanged<UpcomingTask>? onStartDoing;
  final VoidCallback? onTapActiveTask;
  final VoidCallback? onOpenDayPlan;

  const FocusListCard({
    super.key,
    required this.today,
    required this.now,
    required this.settings,
    this.upNext,
    this.showPullTasks = false,
    this.unpushedDueCount = 0,
    this.upcomingTasks = const [],
    this.onPullTasks,
    this.onPickUpcomingTask,
    this.onSendTaskToTasks,
    this.onTaskDeleted,
    this.activeTaskId,
    this.onStartDoing,
    this.onTapActiveTask,
    this.onOpenDayPlan,
  });

  @override
  State<FocusListCard> createState() => _FocusListCardState();
}

class _FocusListCardState extends State<FocusListCard> {
  final _addController = TextEditingController();
  bool _showCompleted = false;
  int? _draftEstimatedMinutes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _triggerRollover();
    });
  }

  @override
  void didUpdateWidget(FocusListCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.today != widget.today || oldWidget.now != widget.now) {
      _triggerRollover();
    }
  }

  void _triggerRollover() {
    final tasksCubit = TasksCubit.maybeOf(context);
    if (tasksCubit == null) return;
    final focusCubit = FocusCubit.maybeOf(context);
    if (focusCubit != null && !focusCubit.hasInitialSnapshot) return;
    unawaited(
      tasksCubit.applyDailyRollover(
        asOf: widget.now,
        settings: widget.settings,
        onSnapshotDayBeforeRollover: focusCubit == null
            ? null
            : (fromDayKey, dayTasks) => focusCubit.finalizeDay(
                  dayKey: fromDayKey,
                  tasks: dayTasks,
                ),
      ),
    );
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final dayKey = widget.settings.activeDayKey(widget.now);
    final naturalToday = widget.settings.logicalDay(widget.now);
    final isPlanningTomorrow = widget.settings.isDayEndedEarly(widget.now);
    final focusState =
        FocusCubit.maybeOf(context, true)?.state ?? FocusState.def();
    final goalsState = GoalsCubit.maybeOf(context, true)?.state;

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, tasksState) {
        final items = tasksState.tasksForDay(
          dayKey,
          dayEndHour: widget.settings.dayEndHour,
        );
        final activeTaskIds = items.map((t) => t.id).toSet();
        final scheduledCount = items
            .where(
              (it) =>
                  it.title.trim().isNotEmpty &&
                  DaySchedulePlanner.sanitizeStartMinutes(
                        it.scheduledStartMinutes,
                      ) !=
                      null,
            )
            .length;
        final streakStats = focusState.streakStats(
          asOf: widget.now,
          settings: widget.settings,
          liveDayKey: dayKey,
          liveDayTasks: items,
        );

        final filled = items.where((it) => it.title.trim().isNotEmpty).length;
        final done = items
            .where((it) => it.isCompleted && it.title.trim().isNotEmpty)
            .length;
        final cleared = filled > 0 && done == filled;

        final String? statusLine;
        if (isPlanningTomorrow) {
          if (filled == 0) {
            statusLine = 'Plan your tasks for tomorrow';
          } else if (cleared) {
            statusLine = 'All done for tomorrow';
          } else {
            statusLine = null;
          }
        } else {
          if (cleared) {
            statusLine =
                StreakCalculator.shouldShowStreakFlame(streakStats.current)
                    ? 'all done — ${streakStats.current} days in a row 🔥'
                    : 'all done for today';
          } else {
            statusLine = null;
          }
        }

        final incompleteItems = items
            .where((it) => !it.isCompleted)
            .toList(growable: false);
        final completedItems = items
            .where((it) => it.isCompleted)
            .toList(growable: false);

        return Container(
          padding: Space.a.t16,
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.c.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _FocusHeader(
                streak: streakStats.current,
                cleared: cleared,
                isPlanningTomorrow: isPlanningTomorrow,
                statusLine: statusLine,
                done: done,
                total: filled,
                scheduledCount: scheduledCount,
                onOpenDayPlan: widget.onOpenDayPlan,
                showPullTasks: widget.showPullTasks,
                unpushedDueCount: widget.unpushedDueCount,
                onPullTasks: widget.onPullTasks,
              ),
              if (incompleteItems.isNotEmpty) ...[
                Space.y.t12,
                _FocusRowGroup(
                  items: incompleteItems,
                  dayTasks: items,
                  allTasks: tasksState.tasks,
                  availableCategories: tasksState.availableCategories,
                  goalsState: goalsState,
                  upNext: widget.upNext,
                  dayKey: dayKey,
                  naturalToday: naturalToday,
                  now: widget.now,
                  settings: widget.settings,
                  isPlanningTomorrow: isPlanningTomorrow,
                  activeTaskId: widget.activeTaskId,
                  onStartDoing: widget.onStartDoing,
                  onTapActiveTask: widget.onTapActiveTask,
                  onSendTaskToTasks: widget.onSendTaskToTasks,
                  onTaskDeleted: widget.onTaskDeleted,
                ),
              ],
              if (completedItems.isNotEmpty) ...[
                Space.y.t08,
                _CompletedTasksToggle(
                  isExpanded: _showCompleted,
                  count: completedItems.length,
                  onTap: () =>
                      setState(() => _showCompleted = !_showCompleted),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity, height: 0),
                  secondChild: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Space.y.t04,
                      _FocusRowGroup(
                        items: completedItems,
                        dayTasks: items,
                        allTasks: tasksState.tasks,
                        availableCategories: tasksState.availableCategories,
                        goalsState: goalsState,
                        upNext: null,
                        dayKey: dayKey,
                        naturalToday: naturalToday,
                        now: widget.now,
                        settings: widget.settings,
                        isPlanningTomorrow: isPlanningTomorrow,
                        activeTaskId: widget.activeTaskId,
                        onStartDoing: widget.onStartDoing,
                        onTapActiveTask: widget.onTapActiveTask,
                        onSendTaskToTasks: widget.onSendTaskToTasks,
                        onTaskDeleted: widget.onTaskDeleted,
                      ),
                    ],
                  ),
                  crossFadeState: _showCompleted
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: AppProps.medium,
                  sizeCurve: Curves.easeInOutCubic,
                ),
              ],
              Space.y.t08,
              _AddTaskRow(
                key: const ValueKey('add_task_row'),
                controller: _addController,
                today: naturalToday,
                activeDayKey: dayKey,
                upcomingTasks: widget.upcomingTasks,
                activeTaskIds: activeTaskIds,
                estimatedMinutes: _draftEstimatedMinutes,
                onPickEstimate: () => showTaskEstimateSheet(
                  context,
                  initialMinutes: _draftEstimatedMinutes,
                  onSelected: (minutes) {
                    if (mounted) {
                      setState(() => _draftEstimatedMinutes = minutes);
                    }
                  },
                ),
                onPickUpcomingTask: (task) {
                  if (widget.onPickUpcomingTask != null) {
                    widget.onPickUpcomingTask!(task);
                  } else {
                    TasksCubit.c(context).moveToDay(task, dayKey);
                  }
                  _addController.clear();
                  setState(() => _draftEstimatedMinutes = null);
                },
                onSubmitted: (text) {
                  TasksCubit.c(context).addTask(
                    title: text,
                    scheduledDateKey: dayKey,
                    estimatedMinutes: _draftEstimatedMinutes,
                  );
                  _addController.clear();
                  setState(() => _draftEstimatedMinutes = null);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FocusRowGroup extends StatelessWidget {
  final List<UpcomingTask> items;
  final List<UpcomingTask> dayTasks;
  final List<UpcomingTask> allTasks;
  final List<String> availableCategories;
  final GoalsState? goalsState;
  final UpNextBlock? upNext;
  final String dayKey;
  final DateTime naturalToday;
  final DateTime now;
  final DaySettings settings;
  final bool isPlanningTomorrow;
  final String? activeTaskId;
  final ValueChanged<UpcomingTask>? onStartDoing;
  final VoidCallback? onTapActiveTask;
  final ValueChanged<UpcomingTask>? onSendTaskToTasks;
  final ValueChanged<UpcomingTask>? onTaskDeleted;

  const _FocusRowGroup({
    required this.items,
    required this.dayTasks,
    required this.allTasks,
    required this.availableCategories,
    this.goalsState,
    this.upNext,
    required this.dayKey,
    required this.naturalToday,
    required this.now,
    required this.settings,
    required this.isPlanningTomorrow,
    required this.activeTaskId,
    required this.onStartDoing,
    required this.onTapActiveTask,
    this.onSendTaskToTasks,
    required this.onTaskDeleted,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return AnimatedReorderList<UpcomingTask>(
      items: items,
      itemKey: (task) => task.id,
      separator: Space.y.t08,
      separatorHeight: SpaceToken.t08,
      duration: AppProps.medium,
      itemBuilder: (context, task, _) {
        final goalLink = goalsState == null
            ? null
            : GoalProgressCalculator.resolveGoalLink(
                sourceGoalId: task.sourceGoalId,
                goals: goalsState!.goals,
                customHorizons: goalsState!.customHorizons,
                tasks: allTasks,
              );
        final isDoing = !isPlanningTomorrow &&
            activeTaskId != null &&
            activeTaskId == task.id;
        final matchesUpNext =
            !isPlanningTomorrow && upNext?.task?.id == task.id;
        final isSchedulePassed = DaySchedulePlanner.isBlockPassed(
          task: task,
          now: now,
          settings: settings,
          isPlanningTomorrow: isPlanningTomorrow,
        );

        return _FocusRow(
          key: ValueKey(task.id),
          task: task,
          goalLink: goalLink,
          upNext: matchesUpNext ? upNext : null,
          now: now,
          isSchedulePassed: isSchedulePassed,
          isActiveDoing: isDoing,
          onStartDoing: !isPlanningTomorrow && onStartDoing != null
              ? () => onStartDoing!(task)
              : null,
          onScheduleTap: !isPlanningTomorrow
              ? () => _openScheduleSheet(context, task)
              : null,
          onTapActiveDoing: onTapActiveTask,
          onTapRow: () => _openDetailSheet(
            context,
            task: task,
            isDoing: isDoing,
          ),
          onToggle: () => TasksCubit.c(context).toggleTask(
            task,
            settings: settings,
            activeDayKey: dayKey,
          ),
          onDelete: () {
            TasksCubit.c(context).deleteTask(task.id);
            onTaskDeleted?.call(task);
          },
        );
      },
    );
  }

  void _openScheduleSheet(BuildContext context, UpcomingTask task) {
    final tasksCubit = TasksCubit.c(context);
    showTaskScheduleSheet(
      context,
      task: task,
      dayTasks: dayTasks,
      dayKey: dayKey,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      onSave: ({
        required int startMinutes,
        int? estimatedMinutes,
        required bool notifyAtStart,
      }) =>
          tasksCubit.scheduleTaskBlock(
            task,
            dayKey: dayKey,
            startMinutes: startMinutes,
            estimatedMinutes: estimatedMinutes,
            clearEstimatedMinutes: estimatedMinutes == null,
            notifyAtStart: notifyAtStart,
            dayEndHour: settings.dayEndHour,
          ),
      onSaveWithShift: ({
        required int startMinutes,
        int? estimatedMinutes,
        required bool notifyAtStart,
        required List<AutoFillAssignment> shifts,
      }) =>
          tasksCubit.scheduleTaskBlockWithShift(
            task: task,
            dayKey: dayKey,
            startMinutes: startMinutes,
            estimatedMinutes: estimatedMinutes,
            clearEstimatedMinutes: estimatedMinutes == null,
            notifyAtStart: notifyAtStart,
            dayEndHour: settings.dayEndHour,
            shifts: shifts,
          ),
      onClearSchedule: () => tasksCubit.clearTaskSchedule(task),
    );
  }

  void _openDetailSheet(
    BuildContext context, {
    required UpcomingTask task,
    required bool isDoing,
  }) {
    final tasksCubit = TasksCubit.c(context);
    showTaskDetailSheet(
      context,
      task: task,
      today: naturalToday,
      weekStartsMonday: settings.weekStartMonday,
      availableCategories: availableCategories,
      isInToday: task.scheduledDateKey == dayKey,
      isPlanningTomorrow: isPlanningTomorrow,
      isDoing: isDoing,
      onSave: ({
        required title,
        notes,
        scheduledDateKey,
        reminderAt,
        estimatedMinutes,
        category,
        required clearNotes,
        required clearScheduledDate,
        required clearReminder,
        required clearEstimatedMinutes,
        required clearCategory,
      }) =>
          tasksCubit.updateTask(
            task,
            title: title,
            notes: notes,
            scheduledDateKey: scheduledDateKey,
            reminderAt: reminderAt,
            estimatedMinutes: estimatedMinutes,
            category: category,
            clearNotes: clearNotes,
            clearScheduledDate: clearScheduledDate,
            clearReminder: clearReminder,
            clearEstimatedMinutes: clearEstimatedMinutes,
            clearCategory: clearCategory,
          ),
      onStartDoing: !isPlanningTomorrow && onStartDoing != null
          ? () => onStartDoing!(task)
          : null,
      onScheduleTap: () => _openScheduleSheet(context, task),
      onMoveToLater: onSendTaskToTasks != null
          ? () => onSendTaskToTasks!(task)
          : null,
      onDelete: () {
        tasksCubit.deleteTask(task.id);
        onTaskDeleted?.call(task);
      },
    );
  }
}
