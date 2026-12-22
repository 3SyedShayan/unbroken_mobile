import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/task_estimate_badge.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/task_estimate_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/task_category_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/task_detail_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/widgets/upcoming_task_tile.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_text.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/app_icon_button.dart';
import 'package:unbroken_mobile/shared/widgets/design/alerts/app_alert_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/misc/app_empty_state.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/shimmer/app_shimmer.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_quick_add_task_bar.dart';
part 'widgets/_task_section_group.dart';
part 'widgets/_tasks_empty_view.dart';
part 'widgets/_tasks_filter_sheet.dart';
part 'widgets/_tasks_header.dart';
part 'widgets/_tasks_shimmer.dart';

class TasksScreen extends StatelessWidget {
  final VoidCallback? onOpenToday;

  const TasksScreen({super.key, this.onOpenToday});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (ctx) => _ScreenState(ctx),
      child: _Body(onOpenToday: onOpenToday),
    );
  }
}

class _Body extends StatelessWidget {
  final VoidCallback? onOpenToday;

  const _Body({this.onOpenToday});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final now = DateTime.now();

    return Material(
      type: MaterialType.transparency,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settingsState) {
          final settings = settingsState.settings;
          final naturalToday = settings.logicalDay(now);
          final activeDayKey = settings.activeDayKey(now);
          final isPlanningTomorrow = settings.isDayEndedEarly(now);

          return BlocBuilder<TasksCubit, TasksState>(
            builder: (context, tasksState) {
              if (tasksState.fetch.isLoading && tasksState.tasks.isEmpty) {
                return AnimatedSwitcher(
                  duration: AppProps.medium,
                  child: const _TasksShimmer(
                    key: ValueKey('tasks_shimmer'),
                  ),
                );
              }

              final activeFilter = screenState.filter;
              final allActive = tasksState.activeTasks;
              final allBuckets = UpcomingTaskGrouper.groupForTasksScreen(
                tasksState.tasks,
                naturalToday,
                activeDayKey: activeDayKey,
                dayEndHour: settings.dayEndHour,
              );
              final attentionCount = allBuckets.needsAttention.length;

              final categoryCounts = <String, ({String name, int count})>{};
              for (final t in allActive) {
                final cat = TaskCategory.sanitize(t.category);
                if (cat != null) {
                  final key = TaskCategory.normalizeKey(cat);
                  final prev = categoryCounts[key];
                  categoryCounts[key] = (
                    name: prev?.name ?? cat,
                    count: (prev?.count ?? 0) + 1,
                  );
                }
              }
              final categoriesInUse = categoryCounts.values.toList()
                ..sort(
                  (a, b) => a.name.toLowerCase().compareTo(
                        b.name.toLowerCase(),
                      ),
                );

              final isFiltered = activeFilter.kind != TaskFilterKind.all;
              final filteredTasks = isFiltered
                  ? tasksState.tasks
                      .where((t) => activeFilter.matches(t, naturalToday))
                      .toList(growable: false)
                  : tasksState.tasks;
              final buckets = UpcomingTaskGrouper.groupForTasksScreen(
                filteredTasks,
                naturalToday,
                activeDayKey: activeDayKey,
                dayEndHour: settings.dayEndHour,
              );
              final completedOutsideToday =
                  tasksState.completedTasksExcludingDay(activeDayKey);
              final completed = isFiltered
                  ? completedOutsideToday
                      .where((t) => activeFilter.matches(t, naturalToday))
                      .toList(growable: false)
                  : completedOutsideToday;

              final availableCategories = tasksState.availableCategories;
              final showFilterButton =
                  categoriesInUse.isNotEmpty || attentionCount > 0 || isFiltered;
              final goalsState = GoalsCubit.maybeOf(context, true)?.state;
              GoalLinkInfo? resolveGoalLink(UpcomingTask task) =>
                  goalsState == null
                      ? null
                      : GoalProgressCalculator.resolveGoalLink(
                          sourceGoalId: task.sourceGoalId,
                          goals: goalsState.goals,
                          customHorizons: goalsState.customHorizons,
                          tasks: tasksState.tasks,
                        );

              final activeFilterLabel = switch (activeFilter.kind) {
                TaskFilterKind.all => '',
                TaskFilterKind.needsAttention => 'Needs Attention',
                TaskFilterKind.category => activeFilter.categoryName ?? '',
              };
              final activeFilterColor = switch (activeFilter.kind) {
                TaskFilterKind.all => AppTheme.c.accent,
                TaskFilterKind.needsAttention => AppTheme.c.warning,
                TaskFilterKind.category =>
                  TaskCategory.colorFor(activeFilter.categoryName ?? ''),
              };

              void openEdit(UpcomingTask t) => screenState.openEditTaskSheet(
                    context,
                    task: t,
                    today: naturalToday,
                    weekStartsMonday: settings.weekStartMonday,
                    availableCategories: availableCategories,
                    activeDayKey: activeDayKey,
                    isPlanningTomorrow: isPlanningTomorrow,
                    now: now,
                    settings: settings,
                  );

              void toggleTask(UpcomingTask t) =>
                  TasksCubit.c(context).toggleTask(
                    t,
                    settings: settings,
                    activeDayKey: activeDayKey,
                  );

              void pushTask(UpcomingTask t) => screenState.pushToToday(
                    context,
                    task: t,
                    now: now,
                    settings: settings,
                  );

              void deleteTask(UpcomingTask t) =>
                  screenState.deleteWithUndo(context, t);

              final todayTotal = buckets.todayTasks.length;
              final todayDone =
                  buckets.todayTasks.where((t) => t.isCompleted).length;
              final hasAnySections = buckets.todayTasks.isNotEmpty ||
                  buckets.needsAttention.isNotEmpty ||
                  buckets.upcoming.isNotEmpty ||
                  buckets.someday.isNotEmpty ||
                  completed.isNotEmpty;

              return AnimatedSwitcher(
                duration: AppProps.medium,
                child: SafeArea(
                  key: const ValueKey('tasks_content'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TasksHeader(
                        openCount: allActive.length,
                        attentionCount: attentionCount,
                        showFilterButton: showFilterButton,
                        isFilterActive: isFiltered,
                        onOpenFilter: () => _showTasksFilterSheet(
                          context,
                          activeFilter: activeFilter,
                          categoriesInUse: categoriesInUse,
                          attentionCount: attentionCount,
                          onSelect: screenState.setFilter,
                        ),
                      ),
                      Padding(
                        padding: Space.h.t20,
                        child: _QuickAddTaskBar(
                          today: naturalToday,
                          weekStartsMonday: settings.weekStartMonday,
                          availableCategories: availableCategories,
                          onAddTask: (
                            title,
                            scheduledDateKey,
                            estimatedMinutes,
                            category,
                          ) =>
                              TasksCubit.c(context).addTask(
                            title: title,
                            scheduledDateKey: scheduledDateKey,
                            estimatedMinutes: estimatedMinutes,
                            category: category,
                          ),
                        ),
                      ),
                      if (isFiltered) ...[
                        Space.y.t08,
                        Padding(
                          padding: Space.h.t20,
                          child: _ActiveFilterBanner(
                            label: 'Filtered: $activeFilterLabel',
                            color: activeFilterColor,
                            onClear: () =>
                                screenState.setFilter(const TaskFilter.all()),
                          ),
                        ),
                      ],
                      Space.y.t12,
                      Expanded(
                        child: tasksState.tasks.isEmpty
                            ? _TasksEmptyView(
                                onAddTask: () =>
                                    screenState.openCreateTaskSheet(
                                  context,
                                  today: naturalToday,
                                  weekStartsMonday: settings.weekStartMonday,
                                  availableCategories: availableCategories,
                                ),
                              )
                            : !hasAnySections
                                ? AppEmptyState(
                                    icon: Icons.filter_list_off_rounded,
                                    title: 'No matching tasks',
                                    subtitle:
                                        'Try another filter or show all tasks.',
                                    actionLabel: 'Show all tasks',
                                    onAction: () => screenState.setFilter(
                                      const TaskFilter.all(),
                                    ),
                                  )
                                : ListView(
                                    keyboardDismissBehavior:
                                        ScrollViewKeyboardDismissBehavior
                                            .onDrag,
                                    padding: Space.only(4, 20, 24, 20),
                                    children: [
                                      if (buckets.todayTasks.isNotEmpty) ...[
                                        _TodaySummaryCard(
                                          total: todayTotal,
                                          completed: todayDone,
                                          isPlanningTomorrow:
                                              isPlanningTomorrow,
                                          onTap: onOpenToday,
                                        ),
                                        Space.y.t16,
                                      ],
                                      if (buckets
                                          .needsAttention.isNotEmpty) ...[
                                        _TaskBucketSection(
                                          title: 'Needs Attention',
                                          headerColor: AppTheme.c.warning,
                                          tasks: buckets.needsAttention,
                                          today: naturalToday,
                                          activeDayKey: activeDayKey,
                                          isPlanningTomorrow:
                                              isPlanningTomorrow,
                                          actionLabel: isPlanningTomorrow
                                              ? 'Move all to Tomorrow'
                                              : 'Move all to Today',
                                          onActionTap: () =>
                                              screenState.moveAllToToday(
                                            context,
                                            tasks: buckets.needsAttention,
                                            now: now,
                                            settings: settings,
                                          ),
                                          resolveGoalLink: resolveGoalLink,
                                          onToggleTask: toggleTask,
                                          onPushToToday: pushTask,
                                          onDeleteTask: deleteTask,
                                          onTapTask: openEdit,
                                        ),
                                        if (buckets.upcoming.isNotEmpty ||
                                            buckets.someday.isNotEmpty)
                                          Space.y.t16,
                                      ],
                                      if (buckets.upcoming.isNotEmpty) ...[
                                        _TaskBucketSection(
                                          title: 'Upcoming',
                                          headerColor: AppTheme.c.subText,
                                          tasks: buckets.upcoming,
                                          today: naturalToday,
                                          activeDayKey: activeDayKey,
                                          isPlanningTomorrow:
                                              isPlanningTomorrow,
                                          resolveGoalLink: resolveGoalLink,
                                          onToggleTask: toggleTask,
                                          onPushToToday: pushTask,
                                          onDeleteTask: deleteTask,
                                          onTapTask: openEdit,
                                        ),
                                        if (buckets.someday.isNotEmpty)
                                          Space.y.t16,
                                      ],
                                      if (buckets.someday.isNotEmpty)
                                        _TaskBucketSection(
                                          title: 'Someday',
                                          headerColor: AppTheme.c.subText,
                                          tasks: buckets.someday,
                                          today: naturalToday,
                                          activeDayKey: activeDayKey,
                                          isPlanningTomorrow:
                                              isPlanningTomorrow,
                                          resolveGoalLink: resolveGoalLink,
                                          onToggleTask: toggleTask,
                                          onPushToToday: pushTask,
                                          onDeleteTask: deleteTask,
                                          onTapTask: openEdit,
                                        ),
                                      if (completed.isNotEmpty) ...[
                                        if (buckets.todayTasks.isNotEmpty ||
                                            buckets.hasNonTodayTasks)
                                          Space.y.t20,
                                        _CompletedSection(
                                          completedTasks: completed,
                                          isExpanded: screenState.showCompleted,
                                          today: naturalToday,
                                          isPlanningTomorrow:
                                              isPlanningTomorrow,
                                          resolveGoalLink: resolveGoalLink,
                                          onToggleExpand:
                                              screenState.toggleShowCompleted,
                                          onClearCompleted: () =>
                                              screenState.confirmClearCompleted(
                                            context,
                                            completed.length,
                                            excludeDayKey: activeDayKey,
                                          ),
                                          onToggleTask: toggleTask,
                                          onDeleteTask: deleteTask,
                                          onTapTask: openEdit,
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
      ),
    );
  }
}
