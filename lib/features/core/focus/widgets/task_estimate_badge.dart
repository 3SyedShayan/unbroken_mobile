import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';

class TaskEstimateBadge extends StatelessWidget {
  final int minutes;
  final bool isCompleted;
  final bool isHighlighted;
  final VoidCallback? onTap;

  const TaskEstimateBadge({
    super.key,
    required this.minutes,
    this.isCompleted = false,
    this.isHighlighted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final label = TaskEstimate.format(minutes);
    final fgColor = isHighlighted
        ? AppTheme.c.accent
        : (isCompleted
              ? AppTheme.c.subText.withValues(alpha: 0.7)
              : AppTheme.c.subText);
    final bgColor = isHighlighted
        ? AppTheme.c.accent.withValues(alpha: 0.12)
        : AppTheme.c.subBackground;
    final borderColor = isHighlighted
        ? AppTheme.c.accent.withValues(alpha: 0.35)
        : AppTheme.c.border;

    final badge = Container(
      padding: Space.sym(6, 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_rounded, size: 12, color: fgColor),
          Space.xf(3),
          Text(
            label,
            style: (isHighlighted ? AppText.l1b : AppText.l1).cl(fgColor),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: badge,
    );
  }
}
