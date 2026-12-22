import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_checkmark.dart';

class GoalTile extends StatefulWidget {
  final Goal goal;
  final Color accentColor;
  final DateTime today;
  final bool isInToday;
  final bool isPlanningTomorrow;
  final String? horizonTag;
  final List<UpcomingTask> linkedTasks;
  final String? activeDayKey;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onPushToToday;
  final VoidCallback onDelete;
  final ValueChanged<UpcomingTask>? onToggleSubtask;
  final ValueChanged<UpcomingTask>? onPushSubtaskToToday;

  const GoalTile({
    super.key,
    required this.goal,
    required this.accentColor,
    required this.today,
    required this.isInToday,
    this.isPlanningTomorrow = false,
    this.horizonTag,
    this.linkedTasks = const [],
    this.activeDayKey,
    required this.onToggle,
    required this.onTap,
    required this.onPushToToday,
    required this.onDelete,
    this.onToggleSubtask,
    this.onPushSubtaskToToday,
  });

  @override
  State<GoalTile> createState() => _GoalTileState();
}

class _GoalTileState extends State<GoalTile> {
  bool _subtasksExpanded = false;

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final goal = widget.goal;
    final cleanCategory = GoalCategory.sanitize(goal.category);
    final checkColor = cleanCategory != null
        ? GoalCategory.colorFor(cleanCategory)
        : widget.accentColor;
    final dateBadge =
        GoalPeriodHelper.targetDateBadge(goal.targetDateKey, widget.today);
    final hasNotes = (goal.notes ?? '').trim().isNotEmpty;
    final isDecomposed = widget.linkedTasks.length > 1 ||
        (widget.linkedTasks.length == 1 &&
            (widget.linkedTasks.first.title.trim().toLowerCase() !=
                    goal.title.trim().toLowerCase() ||
                widget.linkedTasks.first.scheduledDateKey == null));
    final doneCount = widget.linkedTasks.where((t) => t.isCompleted).length;
    final totalCount = widget.linkedTasks.length;
    final subtaskRatio =
        totalCount > 0 ? (doneCount / totalCount).clamp(0.0, 1.0) : 0.0;

    return Dismissible(
      key: ValueKey('dismiss_${goal.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => widget.onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: Space.r.t16,
        decoration: BoxDecoration(
          color: AppTheme.c.error.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(Icons.delete_outline_rounded, color: AppTheme.c.error),
      ),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppProps.fast,
          padding: Space.sym(14, 11),
          decoration: BoxDecoration(
            color: goal.isCompleted
                ? AppTheme.c.specBackground.withValues(alpha: 0.55)
                : AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: goal.isCompleted
                  ? AppTheme.c.border.withValues(alpha: 0.6)
                  : AppTheme.c.border,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onToggle();
                    },
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: AppProps.fast,
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: goal.isCompleted
                            ? checkColor
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: goal.isCompleted
                              ? checkColor
                              : AppTheme.c.subText,
                          width: 1.8,
                        ),
                      ),
                      child: AppAnimatedCheckmark(
                        checked: goal.isCompleted,
                        size: 16,
                        color: AppTheme.c.onPrimary,
                      ),
                    ),
                  ),
                  Space.x.t12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: AppText.b1
                              .cl(goal.isCompleted
                                  ? AppTheme.c.subText
                                  : AppTheme.c.text)
                              .copyWith(
                                fontWeight: FontWeight.w500,
                                decoration: goal.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppTheme.c.subText,
                              ),
                        ),
                        if (isDecomposed) ...[
                          Space.yf(5),
                          _SubtaskProgressStrip(
                            done: doneCount,
                            total: totalCount,
                            ratio: subtaskRatio,
                            color: goal.isCompleted
                                ? AppTheme.c.success
                                : checkColor,
                          ),
                        ],
                        if (widget.horizonTag != null ||
                            cleanCategory != null ||
                            dateBadge != null ||
                            hasNotes) ...[
                          Space.y.t04,
                          _GoalMetadataRow(
                            horizonTag: widget.horizonTag,
                            category: cleanCategory,
                            dateBadge: dateBadge,
                            notes: hasNotes ? goal.notes!.trim() : null,
                            isCompleted: goal.isCompleted,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isDecomposed) ...[
                    Space.x.t08,
                    _SubtasksToggleChip(
                      done: doneCount,
                      total: totalCount,
                      expanded: _subtasksExpanded,
                      color: checkColor,
                      onTap: () => setState(
                        () => _subtasksExpanded = !_subtasksExpanded,
                      ),
                    ),
                  ] else if (!goal.isCompleted) ...[
                    Space.x.t08,
                    _TodayActionPill(
                      isInToday: widget.isInToday,
                      isPlanningTomorrow: widget.isPlanningTomorrow,
                      onTap: widget.onPushToToday,
                    ),
                  ],
                ],
              ),
              AnimatedSize(
                duration: AppProps.fast,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: isDecomposed && _subtasksExpanded
                    ? _GoalSubtasksList(
                        subtasks: widget.linkedTasks,
                        activeDayKey: widget.activeDayKey,
                        accentColor: checkColor,
                        isPlanningTomorrow: widget.isPlanningTomorrow,
                        onToggleSubtask: widget.onToggleSubtask,
                        onPushSubtaskToToday: widget.onPushSubtaskToToday,
                        onAddSubtask: widget.onTap,
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubtaskProgressStrip extends StatelessWidget {
  final int done;
  final int total;
  final double ratio;
  final Color color;

  const _SubtaskProgressStrip({
    required this.done,
    required this.total,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder<double>(
              duration: AppProps.fast,
              curve: Curves.easeOutCubic,
              tween: Tween<double>(end: ratio),
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 4,
                backgroundColor: AppTheme.c.border,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ),
        Space.x.t08,
        Text(
          '$done/$total tasks',
          style: AppText.l1.cl(AppTheme.c.subText).copyWith(fontSize: 10.5),
        ),
      ],
    );
  }
}

class _SubtasksToggleChip extends StatelessWidget {
  final int done;
  final int total;
  final bool expanded;
  final Color color;
  final VoidCallback onTap;

  const _SubtasksToggleChip({
    required this.done,
    required this.total,
    required this.expanded,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final allDone = total > 0 && done >= total;
    final chipColor = allDone ? AppTheme.c.success : color;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(8, 4),
        decoration: BoxDecoration(
          color: chipColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$done/$total',
              style: AppText.l1b.cl(chipColor),
            ),
            Space.xf(2),
            Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: chipColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalSubtasksList extends StatelessWidget {
  final List<UpcomingTask> subtasks;
  final String? activeDayKey;
  final Color accentColor;
  final bool isPlanningTomorrow;
  final ValueChanged<UpcomingTask>? onToggleSubtask;
  final ValueChanged<UpcomingTask>? onPushSubtaskToToday;
  final VoidCallback onAddSubtask;

  const _GoalSubtasksList({
    required this.subtasks,
    required this.activeDayKey,
    required this.accentColor,
    required this.isPlanningTomorrow,
    this.onToggleSubtask,
    this.onPushSubtaskToToday,
    required this.onAddSubtask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      margin: Space.t.t12,
      padding: Space.only(8, 0, 0, 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.c.divider, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < subtasks.length; i++) ...[
            if (i > 0) Space.yf(6),
            _SubtaskInlineRow(
              task: subtasks[i],
              isInToday: activeDayKey != null &&
                  subtasks[i].scheduledDateKey == activeDayKey,
              accentColor: accentColor,
              isPlanningTomorrow: isPlanningTomorrow,
              onToggle: onToggleSubtask == null
                  ? null
                  : () => onToggleSubtask!(subtasks[i]),
              onPushToToday: onPushSubtaskToToday == null
                  ? null
                  : () => onPushSubtaskToToday!(subtasks[i]),
            ),
          ],
          Space.yf(6),
          GestureDetector(
            onTap: onAddSubtask,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: Space.sym(2, 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 14, color: accentColor),
                  Space.x.t04,
                  Text(
                    'Add or edit tasks',
                    style: AppText.l1b.cl(accentColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtaskInlineRow extends StatelessWidget {
  final UpcomingTask task;
  final bool isInToday;
  final Color accentColor;
  final bool isPlanningTomorrow;
  final VoidCallback? onToggle;
  final VoidCallback? onPushToToday;

  const _SubtaskInlineRow({
    required this.task,
    required this.isInToday,
    required this.accentColor,
    required this.isPlanningTomorrow,
    this.onToggle,
    this.onPushToToday,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onToggle?.call();
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: AppProps.fast,
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: task.isCompleted ? accentColor : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: task.isCompleted ? accentColor : AppTheme.c.subText,
                width: 1.5,
              ),
            ),
            child: AppAnimatedCheckmark(
              checked: task.isCompleted,
              size: 12,
              color: AppTheme.c.onPrimary,
            ),
          ),
        ),
        Space.x.t08,
        Expanded(
          child: Text(
            task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.b2
                .cl(task.isCompleted ? AppTheme.c.subText : AppTheme.c.text)
                .copyWith(
                  decoration:
                      task.isCompleted ? TextDecoration.lineThrough : null,
                  decorationColor: AppTheme.c.subText,
                ),
          ),
        ),
        if (!task.isCompleted && onPushToToday != null) ...[
          Space.x.t08,
          _TodayActionPill(
            isInToday: isInToday,
            isPlanningTomorrow: isPlanningTomorrow,
            onTap: onPushToToday!,
          ),
        ],
      ],
    );
  }
}

class _GoalMetadataRow extends StatelessWidget {
  final String? horizonTag;
  final String? category;
  final GoalDateBadge? dateBadge;
  final String? notes;
  final bool isCompleted;

  const _GoalMetadataRow({
    this.horizonTag,
    this.category,
    required this.dateBadge,
    required this.notes,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    Color? dateColor;
    if (dateBadge != null) {
      if (isCompleted) {
        dateColor = AppTheme.c.subText;
      } else {
        dateColor = switch (dateBadge!.urgency) {
          GoalDateUrgency.overdue => AppTheme.c.error,
          GoalDateUrgency.dueSoon => AppTheme.c.warning,
          GoalDateUrgency.normal => AppTheme.c.subText,
        };
      }
    }
    final catColor = category != null
        ? (isCompleted
            ? AppTheme.c.subText
            : GoalCategory.colorFor(category!))
        : null;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (horizonTag != null)
          Container(
            padding: Space.sym(6, 2),
            decoration: BoxDecoration(
              color: AppTheme.c.subBackground,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              horizonTag!,
              style: AppText.l1b.cl(AppTheme.c.subText).copyWith(fontSize: 10),
            ),
          ),
        if (category != null && catColor != null)
          Container(
            padding: Space.sym(6, 2),
            decoration: BoxDecoration(
              color: catColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: catColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Space.xf(4),
                Text(
                  category!,
                  style: AppText.l1b.cl(catColor).copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        if (dateBadge != null && dateColor != null)
          Container(
            padding: Space.sym(6, 2),
            decoration: BoxDecoration(
              color: dateColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              dateBadge!.label,
              style: AppText.l1b.cl(dateColor).copyWith(fontSize: 10),
            ),
          ),
        if (notes != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notes_rounded, size: 12, color: AppTheme.c.subText),
              Space.xf(3),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  notes!,
                  style: AppText.l1.cl(AppTheme.c.subText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _TodayActionPill extends StatelessWidget {
  final bool isInToday;
  final bool isPlanningTomorrow;
  final VoidCallback onTap;

  const _TodayActionPill({
    required this.isInToday,
    required this.isPlanningTomorrow,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = isInToday ? AppTheme.c.success : AppTheme.c.accent;
    final label = isInToday
        ? (isPlanningTomorrow ? 'In Tomorrow ✓' : 'In Today ✓')
        : (isPlanningTomorrow ? 'Tomorrow' : 'Today');

    return GestureDetector(
      onTap: isInToday ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(8, 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isInToday) Icon(Icons.bolt_rounded, size: 14, color: color),
            Text(
              label,
              style: AppText.l1b.cl(color),
            ),
          ],
        ),
      ),
    );
  }
}
