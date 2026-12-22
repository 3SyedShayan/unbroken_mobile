import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_checkmark.dart';

class UpcomingTaskTile extends StatelessWidget {
  final UpcomingTask task;
  final GoalLinkInfo? goalLink;
  final DateTime today;
  final bool isInToday;
  final bool isPlanningTomorrow;
  final bool useCardChrome;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onPushToToday;
  final VoidCallback onDelete;

  const UpcomingTaskTile({
    super.key,
    required this.task,
    this.goalLink,
    required this.today,
    required this.isInToday,
    this.isPlanningTomorrow = false,
    this.useCardChrome = true,
    required this.onToggle,
    required this.onTap,
    required this.onPushToToday,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final dateBadge = UpcomingTaskGrouper.dateBadge(task.scheduledDateKey, today);
    final showDate = dateBadge != null && !isInToday;
    final hasNotes = (task.notes ?? '').trim().isNotEmpty;
    final category = TaskCategory.sanitize(task.category);
    final oldTaskLabel = _formatOldTaskLabel(task.rolledFromDayKey);
    final reminderLabel = task.reminderAt != null
        ? UpcomingTaskGrouper.formatReminderLabel(task.reminderAt!, today)
        : null;
    final hasMetadata = showDate ||
        oldTaskLabel != null ||
        task.estimatedMinutes != null ||
        category != null ||
        goalLink != null ||
        reminderLabel != null ||
        hasNotes;

    final rowContent = GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(14, 12),
        decoration: useCardChrome
            ? BoxDecoration(
                color: task.isCompleted
                    ? AppTheme.c.specBackground.withValues(alpha: 0.55)
                    : AppTheme.c.specBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: task.isCompleted
                      ? AppTheme.c.border.withValues(alpha: 0.6)
                      : AppTheme.c.border,
                  width: 1,
                ),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                onToggle();
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: Space.v.t04,
                child: AnimatedContainer(
                  duration: AppProps.fast,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: task.isCompleted
                        ? AppTheme.c.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: task.isCompleted
                          ? AppTheme.c.accent
                          : AppTheme.c.border,
                      width: 1.6,
                    ),
                  ),
                  child: AppAnimatedCheckmark(
                    checked: task.isCompleted,
                    size: 14,
                    color: AppTheme.c.onPrimary,
                  ),
                ),
              ),
            ),
            Space.x.t12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.b1
                        .cl(
                          task.isCompleted
                              ? AppTheme.c.subText
                              : AppTheme.c.text,
                        )
                        .copyWith(
                          fontWeight: FontWeight.w500,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: AppTheme.c.subText,
                        ),
                  ),
                  if (hasMetadata) ...[
                    Space.yf(3),
                    _TaskMetadataLine(
                      taskTitle: task.title,
                      dateBadge: showDate ? dateBadge : null,
                      oldTaskLabel: oldTaskLabel,
                      estimatedMinutes: task.estimatedMinutes,
                      category: category,
                      goalLink: goalLink,
                      reminderLabel: reminderLabel,
                      notes: hasNotes ? task.notes!.trim() : null,
                      isCompleted: task.isCompleted,
                    ),
                  ],
                ],
              ),
            ),
            if (!task.isCompleted && !isInToday) ...[
              Space.x.t08,
              _MoveToTodayButton(
                isPlanningTomorrow: isPlanningTomorrow,
                onTap: onPushToToday,
              ),
            ],
          ],
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('dismiss_task_${task.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: Space.r.t16,
        decoration: BoxDecoration(
          color: AppTheme.c.error.withValues(alpha: 0.14),
          borderRadius: useCardChrome
              ? BorderRadius.circular(14)
              : BorderRadius.zero,
        ),
        child: Icon(Icons.delete_outline_rounded, color: AppTheme.c.error),
      ),
      child: rowContent,
    );
  }

  static String? _formatOldTaskLabel(String? rolledFromDayKey) {
    if (rolledFromDayKey == null || rolledFromDayKey.trim().isEmpty) {
      return null;
    }
    final date = DaySettings.startOfDay(rolledFromDayKey);
    if (date == null) return 'From earlier';
    return 'From ${DateFormat('MMM d').format(date)}';
  }
}

class _TaskMetadataLine extends StatelessWidget {
  final String taskTitle;
  final TaskDateBadge? dateBadge;
  final String? oldTaskLabel;
  final int? estimatedMinutes;
  final String? category;
  final GoalLinkInfo? goalLink;
  final String? reminderLabel;
  final String? notes;
  final bool isCompleted;

  const _TaskMetadataLine({
    required this.taskTitle,
    required this.dateBadge,
    required this.oldTaskLabel,
    required this.estimatedMinutes,
    required this.category,
    required this.goalLink,
    required this.reminderLabel,
    required this.notes,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final subColor = isCompleted
        ? AppTheme.c.subText.withValues(alpha: 0.65)
        : AppTheme.c.subText;

    final segments = <Widget>[];
    void addDot() {
      if (segments.isNotEmpty) {
        segments.add(Text('·', style: AppText.l1.cl(subColor)));
      }
    }

    if (dateBadge != null) {
      final dateColor = isCompleted
          ? subColor
          : switch (dateBadge!.urgency) {
              TaskDateUrgency.overdue => AppTheme.c.error,
              TaskDateUrgency.today => AppTheme.c.accent,
              TaskDateUrgency.soon => AppTheme.c.warning,
              TaskDateUrgency.normal => AppTheme.c.subText,
            };
      segments.add(
        Text(
          dateBadge!.label,
          style: (dateBadge!.urgency == TaskDateUrgency.overdue
                  ? AppText.l1b
                  : AppText.l1)
              .cl(dateColor),
        ),
      );
    }

    if (oldTaskLabel != null) {
      addDot();
      segments.add(
        Text(
          oldTaskLabel!,
          style: AppText.l1b.cl(isCompleted ? subColor : AppTheme.c.warning),
        ),
      );
    }

    if (category != null) {
      addDot();
      final categoryColor =
          isCompleted ? subColor : TaskCategory.colorFor(category!);
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: categoryColor,
                shape: BoxShape.circle,
              ),
            ),
            Space.xf(4),
            Text(category!, style: AppText.l1.cl(subColor)),
          ],
        ),
      );
    }

    if (goalLink != null) {
      addDot();
      final goalColor = isCompleted ? subColor : goalLink!.accentColor;
      final sameAsTitle = goalLink!.goal.title.trim().toLowerCase() ==
          taskTitle.trim().toLowerCase();
      final goalText = sameAsTitle
          ? goalLink!.horizonDisplayLabel
          : '${goalLink!.horizonDisplayLabel} · ${goalLink!.goal.title}';
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(goalLink!.iconData, size: 11, color: goalColor),
            Space.xf(3),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: Text(
                goalText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1.cl(goalColor),
              ),
            ),
          ],
        ),
      );
    }

    if (estimatedMinutes != null) {
      addDot();
      segments.add(
        Text(
          TaskEstimate.format(estimatedMinutes!),
          style: AppText.l1.cl(subColor),
        ),
      );
    }

    if (reminderLabel != null) {
      addDot();
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_active_outlined,
              size: 11,
              color: isCompleted ? subColor : AppTheme.c.accent,
            ),
            Space.xf(3),
            Text(reminderLabel!, style: AppText.l1.cl(subColor)),
          ],
        ),
      );
    }

    if (notes != null) {
      addDot();
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notes_rounded, size: 11, color: subColor),
            Space.xf(3),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(
                notes!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1.cl(subColor),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: segments,
    );
  }
}

class _MoveToTodayButton extends StatelessWidget {
  final bool isPlanningTomorrow;
  final VoidCallback onTap;

  const _MoveToTodayButton({
    required this.isPlanningTomorrow,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final label = isPlanningTomorrow ? '+ Tomorrow' : '+ Today';

    return Tooltip(
      message: isPlanningTomorrow ? 'Move to Tomorrow' : 'Move to Today',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: Space.sym(8, 4),
          decoration: BoxDecoration(
            color: AppTheme.c.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: AppText.l1b.cl(AppTheme.c.accent),
          ),
        ),
      ),
    );
  }
}
