import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/task_estimate_badge.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_horizon_badge.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

enum PullSourceTab { tasks, goals }

Future<void> showPullTaskSheet(
  BuildContext context, {
  required DateTime today,
  String? activeDayKey,
  required Set<String> todayTitlesLower,
  Set<String> todayTaskIds = const {},
  bool isPlanningTomorrow = false,
  PullSourceTab initialTab = PullSourceTab.tasks,
  required ValueChanged<UpcomingTask> onPullTask,
  required ValueChanged<Goal> onPullGoal,
}) {
  final tasksCubit = TasksCubit.c(context);
  final goalsCubit = GoalsCubit.c(context);
  return showAppModalSheet<void>(
    context,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: tasksCubit),
        BlocProvider.value(value: goalsCubit),
      ],
      child: PullTaskSheet(
        today: today,
        activeDayKey: activeDayKey,
        todayTitlesLower: todayTitlesLower,
        todayTaskIds: todayTaskIds,
        isPlanningTomorrow: isPlanningTomorrow,
        initialTab: initialTab,
        onPullTask: onPullTask,
        onPullGoal: onPullGoal,
      ),
    ),
  );
}

class PullTaskSheet extends StatefulWidget {
  final DateTime today;
  final String? activeDayKey;
  final Set<String> todayTitlesLower;
  final Set<String> todayTaskIds;
  final bool isPlanningTomorrow;
  final PullSourceTab initialTab;
  final ValueChanged<UpcomingTask> onPullTask;
  final ValueChanged<Goal> onPullGoal;

  const PullTaskSheet({
    super.key,
    required this.today,
    this.activeDayKey,
    required this.todayTitlesLower,
    this.todayTaskIds = const {},
    this.isPlanningTomorrow = false,
    this.initialTab = PullSourceTab.tasks,
    required this.onPullTask,
    required this.onPullGoal,
  });

  @override
  State<PullTaskSheet> createState() => _PullTaskSheetState();
}

class _PullTaskSheetState extends State<PullTaskSheet> {
  final Set<String> _addedTitles = {};
  final Set<String> _addedTaskIds = {};
  late PullSourceTab _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
  }

  void _pullTask(UpcomingTask task) {
    if ((widget.activeDayKey != null &&
            task.scheduledDateKey == widget.activeDayKey) ||
        widget.todayTaskIds.contains(task.id) ||
        _addedTaskIds.contains(task.id)) {
      return;
    }
    setState(() {
      _addedTaskIds.add(task.id);
    });
    widget.onPullTask(task);
  }

  void _pullGoal(Goal goal) {
    final lower = goal.title.trim().toLowerCase();
    if (widget.todayTitlesLower.contains(lower) ||
        _addedTitles.contains(lower)) {
      return;
    }
    setState(() {
      _addedTitles.add(lower);
    });
    widget.onPullGoal(goal);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final targetLabel =
        widget.isPlanningTomorrow ? 'Tomorrow\'s Focus' : 'Today\'s Focus';

    return AppModalBase(
      icon: Icon(
        _activeTab == PullSourceTab.tasks
            ? Icons.upcoming_rounded
            : Icons.track_changes_rounded,
        color: AppTheme.c.accent,
      ),
      title: _activeTab == PullSourceTab.tasks
          ? 'Pick from Tasks'
          : 'Pick from Goals',
      subtitle: 'Tap any item to add it to $targetLabel',
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _SourceSegmentedSwitch(
            activeTab: _activeTab,
            onSelect: (tab) => setState(() => _activeTab = tab),
          ),
          Space.y.t16,
          if (_activeTab == PullSourceTab.tasks)
            _UpcomingTasksPickerBody(
              today: widget.today,
              activeDayKey: widget.activeDayKey,
              todayTaskIds: widget.todayTaskIds,
              addedTaskIds: _addedTaskIds,
              isPlanningTomorrow: widget.isPlanningTomorrow,
              onPullTask: _pullTask,
            )
          else
            _GoalsPickerBody(
              activeDayKey: widget.activeDayKey,
              todayTitlesLower: widget.todayTitlesLower,
              todayTaskIds: widget.todayTaskIds,
              addedTitles: _addedTitles,
              addedTaskIds: _addedTaskIds,
              isPlanningTomorrow: widget.isPlanningTomorrow,
              onPullTask: _pullTask,
              onPullGoal: _pullGoal,
            ),
        ],
      ),
    );
  }
}

class _SourceSegmentedSwitch extends StatelessWidget {
  final PullSourceTab activeTab;
  final ValueChanged<PullSourceTab> onSelect;

  const _SourceSegmentedSwitch({
    required this.activeTab,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.a.t04,
      decoration: BoxDecoration(
        color: AppTheme.c.subBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              icon: Icons.upcoming_rounded,
              label: 'Upcoming Tasks',
              isSelected: activeTab == PullSourceTab.tasks,
              onTap: () => onSelect(PullSourceTab.tasks),
            ),
          ),
          Space.x.t04,
          Expanded(
            child: _SegmentButton(
              icon: Icons.track_changes_rounded,
              label: 'Goals',
              isSelected: activeTab == PullSourceTab.goals,
              onTap: () => onSelect(PullSourceTab.goals),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(10, 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.c.specBackground : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isSelected ? AppTheme.c.border : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? AppTheme.c.accent : AppTheme.c.subText,
            ),
            Space.x.t04,
            Flexible(
              child: Text(
                label,
                style: (isSelected ? AppText.b2b : AppText.b2).cl(
                  isSelected ? AppTheme.c.text : AppTheme.c.subText,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingTasksPickerBody extends StatelessWidget {
  final DateTime today;
  final String? activeDayKey;
  final Set<String> todayTaskIds;
  final Set<String> addedTaskIds;
  final bool isPlanningTomorrow;
  final ValueChanged<UpcomingTask> onPullTask;

  const _UpcomingTasksPickerBody({
    required this.today,
    this.activeDayKey,
    required this.todayTaskIds,
    required this.addedTaskIds,
    required this.isPlanningTomorrow,
    required this.onPullTask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, tasksState) {
        final isLoading =
            tasksState.fetch.isLoading && tasksState.tasks.isEmpty;
        if (isLoading) {
          return Center(
            child: Padding(
              padding: Space.v.t24,
              child: const CircularProgressIndicator.adaptive(),
            ),
          );
        }

        final groups = tasksState.groupedActiveTasks(today);
        if (groups.isEmpty) {
          return Padding(
            padding: Space.v.t16,
            child: Text(
              'No upcoming tasks yet. Add tasks in the Tasks tab so you can pick them here anytime.',
              style: AppText.b2.cl(AppTheme.c.subText),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < groups.length; i++) ...[
              if (i > 0) Space.y.t16,
              _HorizonGroupSection(
                group: groups[i],
                today: today,
                activeDayKey: activeDayKey,
                todayTaskIds: todayTaskIds,
                addedTaskIds: addedTaskIds,
                isPlanningTomorrow: isPlanningTomorrow,
                onPull: onPullTask,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _HorizonGroupSection extends StatelessWidget {
  final UpcomingTaskGroup group;
  final DateTime today;
  final String? activeDayKey;
  final Set<String> todayTaskIds;
  final Set<String> addedTaskIds;
  final bool isPlanningTomorrow;
  final ValueChanged<UpcomingTask> onPull;

  const _HorizonGroupSection({
    required this.group,
    required this.today,
    this.activeDayKey,
    required this.todayTaskIds,
    required this.addedTaskIds,
    required this.isPlanningTomorrow,
    required this.onPull,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final headerColor = switch (group.horizon) {
      UpcomingHorizon.overdue => AppTheme.c.error,
      UpcomingHorizon.today => AppTheme.c.accent,
      UpcomingHorizon.oldTasks => AppTheme.c.warning,
      _ => AppTheme.c.subText,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          group.horizon.title.toUpperCase(),
          style: AppText.l1b.cl(headerColor).copyWith(letterSpacing: 0.9),
        ),
        Space.y.t08,
        for (var i = 0; i < group.tasks.length; i++) ...[
          if (i > 0) Space.y.t08,
          _PullItemRow(
            title: group.tasks[i].title,
            subtitle: _subtitleFor(group.tasks[i]),
            estimatedMinutes: group.tasks[i].estimatedMinutes,
            category: TaskCategory.sanitize(group.tasks[i].category),
            inToday: (activeDayKey != null &&
                    group.tasks[i].scheduledDateKey == activeDayKey) ||
                todayTaskIds.contains(group.tasks[i].id) ||
                addedTaskIds.contains(group.tasks[i].id),
            isPlanningTomorrow: isPlanningTomorrow,
            onTap: () => onPull(group.tasks[i]),
          ),
        ],
      ],
    );
  }

  String? _subtitleFor(UpcomingTask task) {
    final badge = UpcomingTaskGrouper.dateBadge(task.scheduledDateKey, today);
    final oldLabel = task.isOldTask ? 'Old task' : null;
    final rem = task.reminderAt != null
        ? UpcomingTaskGrouper.formatReminderLabel(task.reminderAt!, today)
        : null;
    final parts = [
      if (badge != null) badge.label,
      ?oldLabel,
      ?rem,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class _GoalsPickerBody extends StatelessWidget {
  final String? activeDayKey;
  final Set<String> todayTitlesLower;
  final Set<String> todayTaskIds;
  final Set<String> addedTitles;
  final Set<String> addedTaskIds;
  final bool isPlanningTomorrow;
  final ValueChanged<UpcomingTask> onPullTask;
  final ValueChanged<Goal> onPullGoal;

  const _GoalsPickerBody({
    this.activeDayKey,
    required this.todayTitlesLower,
    this.todayTaskIds = const {},
    required this.addedTitles,
    this.addedTaskIds = const {},
    required this.isPlanningTomorrow,
    required this.onPullTask,
    required this.onPullGoal,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return BlocBuilder<GoalsCubit, GoalsState>(
      builder: (context, goalsState) {
        final populated = <({
          String title,
          GoalHorizonType type,
          CustomGoalHorizon? customHorizon,
          List<Goal> goals,
        })>[];

        final weeklyGoals = goalsState.activeGoalsForHorizon(
          const GoalHorizonRef.weekly(),
        );
        if (weeklyGoals.isNotEmpty) {
          populated.add((
            title: 'This Week',
            type: GoalHorizonType.weekly,
            customHorizon: null,
            goals: weeklyGoals,
          ));
        }

        final monthlyGoals = goalsState.activeGoalsForHorizon(
          const GoalHorizonRef.monthly(),
        );
        if (monthlyGoals.isNotEmpty) {
          populated.add((
            title: 'This Month',
            type: GoalHorizonType.monthly,
            customHorizon: null,
            goals: monthlyGoals,
          ));
        }

        for (final h in goalsState.sortedCustomHorizons) {
          final list = goalsState.activeGoalsForHorizon(
            GoalHorizonRef.custom(h.id),
          );
          if (list.isNotEmpty) {
            populated.add((
              title: h.name,
              type: GoalHorizonType.custom,
              customHorizon: h,
              goals: list,
            ));
          }
        }

        final isLoading =
            goalsState.fetch.isLoading && goalsState.goals.isEmpty;
        if (isLoading) {
          return Center(
            child: Padding(
              padding: Space.v.t24,
              child: const CircularProgressIndicator.adaptive(),
            ),
          );
        }

        if (populated.isEmpty) {
          return Padding(
            padding: Space.v.t16,
            child: Text(
              'No active goals yet. Create goals in the Goals tab first!',
              style: AppText.b2.cl(AppTheme.c.subText),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < populated.length; i++) ...[
              if (i > 0) Space.y.t16,
              _GoalHorizonSection(
                title: populated[i].title,
                type: populated[i].type,
                customHorizon: populated[i].customHorizon,
                goals: populated[i].goals,
                activeDayKey: activeDayKey,
                todayTitlesLower: todayTitlesLower,
                todayTaskIds: todayTaskIds,
                addedTitles: addedTitles,
                addedTaskIds: addedTaskIds,
                isPlanningTomorrow: isPlanningTomorrow,
                onPullTask: onPullTask,
                onPull: onPullGoal,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _GoalHorizonSection extends StatelessWidget {
  final String title;
  final GoalHorizonType type;
  final CustomGoalHorizon? customHorizon;
  final List<Goal> goals;
  final String? activeDayKey;
  final Set<String> todayTitlesLower;
  final Set<String> todayTaskIds;
  final Set<String> addedTitles;
  final Set<String> addedTaskIds;
  final bool isPlanningTomorrow;
  final ValueChanged<UpcomingTask> onPullTask;
  final ValueChanged<Goal> onPull;

  const _GoalHorizonSection({
    required this.title,
    required this.type,
    this.customHorizon,
    required this.goals,
    this.activeDayKey,
    required this.todayTitlesLower,
    this.todayTaskIds = const {},
    required this.addedTitles,
    this.addedTaskIds = const {},
    required this.isPlanningTomorrow,
    required this.onPullTask,
    required this.onPull,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final tasksState = TasksCubit.maybeOf(context, true)?.state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GoalHorizonBadge.forHorizon(
              type: type,
              customHorizon: customHorizon,
              size: 20,
            ),
            Space.x.t08,
            Text(
              title,
              style: AppText.b2b.cl(AppTheme.c.subText),
            ),
          ],
        ),
        Space.y.t08,
        for (var i = 0; i < goals.length; i++) ...[
          if (i > 0) Space.y.t08,
          _GoalPickerEntry(
            goal: goals[i],
            subtasks: tasksState
                    ?.tasksForGoal(goals[i].id)
                    .where((t) => !t.isCompleted)
                    .toList() ??
                const [],
            activeDayKey: activeDayKey,
            todayTitlesLower: todayTitlesLower,
            todayTaskIds: todayTaskIds,
            addedTitles: addedTitles,
            addedTaskIds: addedTaskIds,
            isPlanningTomorrow: isPlanningTomorrow,
            onPullTask: onPullTask,
            onPullGoal: () => onPull(goals[i]),
          ),
        ],
      ],
    );
  }
}

class _GoalPickerEntry extends StatelessWidget {
  final Goal goal;
  final List<UpcomingTask> subtasks;
  final String? activeDayKey;
  final Set<String> todayTitlesLower;
  final Set<String> todayTaskIds;
  final Set<String> addedTitles;
  final Set<String> addedTaskIds;
  final bool isPlanningTomorrow;
  final ValueChanged<UpcomingTask> onPullTask;
  final VoidCallback onPullGoal;

  const _GoalPickerEntry({
    required this.goal,
    required this.subtasks,
    required this.activeDayKey,
    required this.todayTitlesLower,
    required this.todayTaskIds,
    required this.addedTitles,
    required this.addedTaskIds,
    required this.isPlanningTomorrow,
    required this.onPullTask,
    required this.onPullGoal,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    if (subtasks.isEmpty) {
      return _PullItemRow(
        title: goal.title,
        inToday: todayTitlesLower.contains(goal.title.trim().toLowerCase()) ||
            addedTitles.contains(goal.title.trim().toLowerCase()),
        isPlanningTomorrow: isPlanningTomorrow,
        onTap: onPullGoal,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: Space.only(2, 0, 4, 4),
          child: Text(
            '${goal.title} · ${subtasks.length} ${subtasks.length == 1 ? 'task' : 'tasks'}',
            style: AppText.l1b.cl(AppTheme.c.subText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        for (var i = 0; i < subtasks.length; i++) ...[
          if (i > 0) Space.yf(6),
          _PullItemRow(
            title: subtasks[i].title,
            estimatedMinutes: subtasks[i].estimatedMinutes,
            inToday: (activeDayKey != null &&
                    subtasks[i].scheduledDateKey == activeDayKey) ||
                todayTaskIds.contains(subtasks[i].id) ||
                addedTaskIds.contains(subtasks[i].id),
            isPlanningTomorrow: isPlanningTomorrow,
            onTap: () => onPullTask(subtasks[i]),
          ),
        ],
      ],
    );
  }
}

class _PullItemRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int? estimatedMinutes;
  final String? category;
  final bool inToday;
  final bool isPlanningTomorrow;
  final VoidCallback onTap;

  const _PullItemRow({
    required this.title,
    this.subtitle,
    this.estimatedMinutes,
    this.category,
    required this.inToday,
    required this.isPlanningTomorrow,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final pillColor = inToday ? AppTheme.c.success : AppTheme.c.accent;
    final addedLabel = isPlanningTomorrow ? 'In Tomorrow ✓' : 'In Today ✓';

    return GestureDetector(
      onTap: inToday ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(12, 10),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.c.border, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: AppText.b1.cl(AppTheme.c.text),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (estimatedMinutes != null) ...[
                        Space.x.t08,
                        TaskEstimateBadge(minutes: estimatedMinutes!),
                      ],
                    ],
                  ),
                  if (subtitle != null || category != null) ...[
                    Space.yf(2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (category != null)
                          Text(
                            category!,
                            style: AppText.l1b.cl(
                              TaskCategory.colorFor(category!),
                            ),
                          ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: AppText.l1.cl(AppTheme.c.subText),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Space.x.t08,
            Container(
              padding: Space.sym(10, 5),
              decoration: BoxDecoration(
                color: pillColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                inToday ? addedLabel : '+ Add',
                style: AppText.l1b.cl(pillColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
