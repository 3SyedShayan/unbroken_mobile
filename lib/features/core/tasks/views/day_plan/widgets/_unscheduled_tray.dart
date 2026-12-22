part of '../day_plan.dart';

class _UnscheduledTray extends StatelessWidget {
  final List<UpcomingTask> passedTasks;
  final List<UpcomingTask> unscheduledTasks;
  final List<Habit> unscheduledHabits;
  final UpcomingTask? selectedTask;
  final Habit? selectedHabit;
  final ValueChanged<UpcomingTask> onSelectTask;
  final ValueChanged<Habit> onSelectHabit;
  final VoidCallback? onPickTimeForSelected;
  final VoidCallback onCancelSelection;
  final VoidCallback onAddTask;

  const _UnscheduledTray({
    this.passedTasks = const [],
    required this.unscheduledTasks,
    required this.unscheduledHabits,
    required this.selectedTask,
    required this.selectedHabit,
    required this.onSelectTask,
    required this.onSelectHabit,
    required this.onPickTimeForSelected,
    required this.onCancelSelection,
    required this.onAddTask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final totalUnscheduled = unscheduledTasks.length + unscheduledHabits.length;
    final hasAny = passedTasks.isNotEmpty || totalUnscheduled > 0;
    final isSelectedOverdue =
        selectedTask != null &&
        passedTasks.any((t) => t.id == selectedTask!.id);
    final selectedTitle = selectedHabit != null
        ? (selectedHabit!.emoji.trim().isNotEmpty
              ? '${selectedHabit!.emoji.trim()} ${selectedHabit!.name}'
              : selectedHabit!.name)
        : selectedTask?.title;

    final String headerLabel;
    final Color headerColor;
    if (passedTasks.isNotEmpty && totalUnscheduled > 0) {
      headerLabel =
          '${passedTasks.length} OVERDUE · $totalUnscheduled UNSCHEDULED';
      headerColor = AppTheme.c.error;
    } else if (passedTasks.isNotEmpty) {
      headerLabel = 'OVERDUE · ${passedTasks.length}';
      headerColor = AppTheme.c.error;
    } else if (totalUnscheduled > 0) {
      headerLabel = 'UNSCHEDULED · $totalUnscheduled';
      headerColor = AppTheme.c.subText;
    } else {
      headerLabel = 'ALL SCHEDULED ✓';
      headerColor = AppTheme.c.success;
    }

    return Container(
      padding: Space.sym(SpaceToken.t16, SpaceToken.t12),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        border: Border(
          top: BorderSide(color: AppTheme.c.border, width: 1),
        ),
      ),
      child: selectedTitle != null
          ? _PlacingHelperBar(
              taskTitle: selectedTitle,
              isOverdue: isSelectedOverdue,
              onPickTime: onPickTimeForSelected,
              onCancel: onCancelSelection,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        headerLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.l1b
                            .cl(headerColor)
                            .copyWith(letterSpacing: 1.0),
                      ),
                    ),
                    if (hasAny) ...[
                      Space.x.t08,
                      Flexible(
                        child: Text(
                          'Tap item, then tap hour',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppText.l1.cl(AppTheme.c.subText),
                        ),
                      ),
                    ],
                  ],
                ),
                Space.y.t08,
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final task in passedTasks) ...[
                        _UnscheduledTaskChip(
                          task: task,
                          isOverdue: true,
                          onTap: () => onSelectTask(task),
                        ),
                        Space.x.t08,
                      ],
                      for (final task in unscheduledTasks) ...[
                        _UnscheduledTaskChip(
                          task: task,
                          onTap: () => onSelectTask(task),
                        ),
                        Space.x.t08,
                      ],
                      for (final habit in unscheduledHabits) ...[
                        _UnscheduledHabitChip(
                          habit: habit,
                          onTap: () => onSelectHabit(habit),
                        ),
                        Space.x.t08,
                      ],
                      _AddSlotChip(onTap: onAddTask),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _PlacingHelperBar extends StatelessWidget {
  final String taskTitle;
  final bool isOverdue;
  final VoidCallback? onPickTime;
  final VoidCallback onCancel;

  const _PlacingHelperBar({
    required this.taskTitle,
    this.isOverdue = false,
    required this.onPickTime,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final actionVerb = isOverdue ? 'reschedule' : 'place';
    return Row(
      children: [
        Icon(
          LucideIcons.calendar_clock,
          size: 16,
          color: isOverdue ? AppTheme.c.error : AppTheme.c.accent,
        ),
        Space.x.t08,
        Expanded(
          child: Text(
            'Tap a slot to $actionVerb "$taskTitle"',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.b2b.cl(AppTheme.c.text),
          ),
        ),
        if (onPickTime != null) ...[
          Space.x.t08,
          GestureDetector(
            onTap: onPickTime,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: Space.sym(SpaceToken.t08, SpaceToken.t04),
              decoration: BoxDecoration(
                color: AppTheme.c.accent.withValues(alpha: 0.14),
                borderRadius: AppProps.radiusMd.radius(),
              ),
              child: Text(
                'Pick time',
                style: AppText.l1b.cl(AppTheme.c.accent),
              ),
            ),
          ),
        ],
        Space.x.t08,
        GestureDetector(
          onTap: onCancel,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: Space.a.t04,
            child: Text('Cancel', style: AppText.l1b.cl(AppTheme.c.subText)),
          ),
        ),
      ],
    );
  }
}

class _UnscheduledTaskChip extends StatelessWidget {
  final UpcomingTask task;
  final bool isOverdue;
  final VoidCallback onTap;

  const _UnscheduledTaskChip({
    required this.task,
    this.isOverdue = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final est = TaskEstimate.sanitize(task.estimatedMinutes);
    final startMins = DaySchedulePlanner.sanitizeStartMinutes(
      task.scheduledStartMinutes,
    );
    final error = AppTheme.c.error;
    final trailingLabel = isOverdue && startMins != null
        ? '· ${DaySchedulePlanner.formatTimeOfDay(startMins)}'
        : (est != null ? '· ${TaskEstimate.format(est)}' : null);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
        decoration: BoxDecoration(
          color: isOverdue
              ? error.withValues(alpha: 0.10)
              : AppTheme.c.subBackground,
          borderRadius: AppProps.radiusMd.radius(),
          border: Border.all(
            color: isOverdue
                ? error.withValues(alpha: 0.40)
                : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isOverdue) ...[
              Icon(Icons.history_rounded, size: 13, color: error),
              Space.x.t04,
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1b.cl(isOverdue ? error : AppTheme.c.text),
              ),
            ),
            if (trailingLabel != null) ...[
              Space.x.t04,
              Text(
                trailingLabel,
                style: AppText.l1.cl(
                  isOverdue ? error.withValues(alpha: 0.85) : AppTheme.c.subText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UnscheduledHabitChip extends StatelessWidget {
  final Habit habit;
  final VoidCallback onTap;

  const _UnscheduledHabitChip({
    required this.habit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final est = TaskEstimate.sanitize(habit.estimatedMinutes);
    final color = habit.color;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: AppProps.radiusMd.radius(),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              habit.emoji.isEmpty ? '🔥' : habit.emoji,
              style: const TextStyle(fontSize: 12),
            ),
            Space.x.t04,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                habit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1b.cl(AppTheme.c.text),
              ),
            ),
            if (est != null) ...[
              Space.x.t04,
              Text(
                '· ${TaskEstimate.format(est)}',
                style: AppText.l1.cl(AppTheme.c.subText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddSlotChip extends StatelessWidget {
  final VoidCallback onTap;

  const _AddSlotChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
        decoration: BoxDecoration(
          color: AppTheme.c.accent.withValues(alpha: 0.12),
          borderRadius: AppProps.radiusMd.radius(),
          border: Border.all(
            color: AppTheme.c.accent.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 14, color: AppTheme.c.accent),
            Space.x.t04,
            Text('Add', style: AppText.l1b.cl(AppTheme.c.accent)),
          ],
        ),
      ),
    );
  }
}
