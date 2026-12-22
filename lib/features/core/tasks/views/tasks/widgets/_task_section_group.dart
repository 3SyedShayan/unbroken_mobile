part of '../tasks.dart';

class _TodaySummaryCard extends StatelessWidget {
  final int total;
  final int completed;
  final bool isPlanningTomorrow;
  final VoidCallback? onTap;

  const _TodaySummaryCard({
    required this.total,
    required this.completed,
    required this.isPlanningTomorrow,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final allDone = total > 0 && completed == total;
    final accent = allDone ? AppTheme.c.success : AppTheme.c.accent;
    final label = isPlanningTomorrow ? 'Tomorrow' : 'Today';
    final countText = completed > 0
        ? '$completed/$total done'
        : '$total ${total == 1 ? 'task' : 'tasks'}';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(14, 12),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accent.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Center(
                child: Icon(
                  allDone
                      ? Icons.check_circle_outline_rounded
                      : Icons.local_fire_department_rounded,
                  size: 16,
                  color: accent,
                ),
              ),
            ),
            Space.x.t12,
            Expanded(
              child: Row(
                children: [
                  Text(label, style: AppText.b1b.cl(AppTheme.c.text)),
                  Space.x.t08,
                  Text(countText, style: AppText.b2.cl(AppTheme.c.subText)),
                ],
              ),
            ),
            if (onTap != null) ...[
              Text('View', style: AppText.l1b.cl(accent)),
              Space.xf(2),
              Icon(Icons.chevron_right_rounded, size: 16, color: accent),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskBucketSection extends StatelessWidget {
  final String title;
  final Color headerColor;
  final List<UpcomingTask> tasks;
  final DateTime today;
  final String activeDayKey;
  final bool isPlanningTomorrow;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final GoalLinkInfo? Function(UpcomingTask task)? resolveGoalLink;
  final ValueChanged<UpcomingTask> onToggleTask;
  final ValueChanged<UpcomingTask> onPushToToday;
  final ValueChanged<UpcomingTask> onDeleteTask;
  final ValueChanged<UpcomingTask> onTapTask;

  const _TaskBucketSection({
    required this.title,
    required this.headerColor,
    required this.tasks,
    required this.today,
    required this.activeDayKey,
    required this.isPlanningTomorrow,
    this.actionLabel,
    this.onActionTap,
    this.resolveGoalLink,
    required this.onToggleTask,
    required this.onPushToToday,
    required this.onDeleteTask,
    required this.onTapTask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.l1b
                          .cl(headerColor)
                          .copyWith(letterSpacing: 1.0),
                    ),
                  ),
                  Space.x.t08,
                  Container(
                    padding: Space.sym(6, 2),
                    decoration: BoxDecoration(
                      color: headerColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${tasks.length}',
                      style: AppText.l1b.cl(headerColor).copyWith(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
            if (actionLabel != null && onActionTap != null) ...[
              Space.x.t08,
              GestureDetector(
                onTap: onActionTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: Space.sym(4, 2),
                  child: Text(
                    actionLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.l1b.cl(AppTheme.c.accent),
                  ),
                ),
              ),
            ],
          ],
        ),
        Space.y.t08,
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.c.border, width: 1),
          ),
          child: Column(
            children: [
              for (var i = 0; i < tasks.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 48,
                    color: AppTheme.c.divider,
                  ),
                UpcomingTaskTile(
                  key: ValueKey(tasks[i].id),
                  task: tasks[i],
                  goalLink: resolveGoalLink?.call(tasks[i]),
                  today: today,
                  isInToday: tasks[i].scheduledDateKey == activeDayKey,
                  isPlanningTomorrow: isPlanningTomorrow,
                  useCardChrome: false,
                  onToggle: () => onToggleTask(tasks[i]),
                  onTap: () => onTapTask(tasks[i]),
                  onPushToToday: () => onPushToToday(tasks[i]),
                  onDelete: () => onDeleteTask(tasks[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CompletedSection extends StatelessWidget {
  final List<UpcomingTask> completedTasks;
  final bool isExpanded;
  final DateTime today;
  final bool isPlanningTomorrow;
  final GoalLinkInfo? Function(UpcomingTask task)? resolveGoalLink;
  final VoidCallback onToggleExpand;
  final VoidCallback onClearCompleted;
  final ValueChanged<UpcomingTask> onToggleTask;
  final ValueChanged<UpcomingTask> onDeleteTask;
  final ValueChanged<UpcomingTask> onTapTask;

  const _CompletedSection({
    required this.completedTasks,
    required this.isExpanded,
    required this.today,
    required this.isPlanningTomorrow,
    this.resolveGoalLink,
    required this.onToggleExpand,
    required this.onClearCompleted,
    required this.onToggleTask,
    required this.onDeleteTask,
    required this.onTapTask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onToggleExpand,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: Space.v.t08,
                  child: Row(
                    children: [
                      AnimatedRotation(
                        turns: isExpanded ? 0.25 : 0.0,
                        duration: AppProps.fast,
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppTheme.c.subText,
                        ),
                      ),
                      Space.x.t04,
                      Text(
                        'COMPLETED (${completedTasks.length})',
                        style: AppText.l1b
                            .cl(AppTheme.c.subText)
                            .copyWith(letterSpacing: 1.0),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isExpanded)
              GestureDetector(
                onTap: onClearCompleted,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: Space.sym(6, 4),
                  child: Text(
                    'Clear',
                    style: AppText.l1b.cl(AppTheme.c.error),
                  ),
                ),
              ),
          ],
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity, height: 0),
          secondChild: Padding(
            padding: Space.t.t04,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppTheme.c.specBackground.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.c.border.withValues(alpha: 0.7),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < completedTasks.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 48,
                        color: AppTheme.c.divider,
                      ),
                    UpcomingTaskTile(
                      key: ValueKey('completed_${completedTasks[i].id}'),
                      task: completedTasks[i],
                      goalLink: resolveGoalLink?.call(completedTasks[i]),
                      today: today,
                      isInToday: false,
                      isPlanningTomorrow: isPlanningTomorrow,
                      useCardChrome: false,
                      onToggle: () => onToggleTask(completedTasks[i]),
                      onTap: () => onTapTask(completedTasks[i]),
                      onPushToToday: () {},
                      onDelete: () => onDeleteTask(completedTasks[i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
          crossFadeState:
              isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: AppProps.medium,
          sizeCurve: Curves.easeInOutCubic,
        ),
      ],
    );
  }
}
