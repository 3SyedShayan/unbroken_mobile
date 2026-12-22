import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';

/// Compact banner showing that a task belongs to a Weekly, Monthly, or Custom Goal.
class GoalOriginBanner extends StatelessWidget {
  final GoalLinkInfo link;
  final bool isCompleted;

  const GoalOriginBanner({
    super.key,
    required this.link,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = isCompleted ? AppTheme.c.subText : link.accentColor;
    final countSuffix = link.totalTasks > 1
        ? ' (${link.completedTasks}/${link.totalTasks})'
        : '';

    return Container(
      padding: Space.sym(8, 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isCompleted ? 0.06 : 0.11),
        borderRadius: BorderRadius.circular(6),
        border: Border(
          left: BorderSide(
            color: color.withValues(alpha: isCompleted ? 0.35 : 0.75),
            width: 2.5,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(link.iconData, size: 12, color: color),
          Space.xf(5),
          Flexible(
            child: Text.rich(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              TextSpan(
                children: [
                  TextSpan(
                    text: link.horizonDisplayLabel,
                    style: AppText.l1b.cl(color).copyWith(fontSize: 10.5),
                  ),
                  TextSpan(
                    text: ' · ${link.goal.title}$countSuffix',
                    style: AppText.l1
                        .cl(
                          isCompleted
                              ? AppTheme.c.subText
                              : AppTheme.c.text.withValues(alpha: 0.85),
                        )
                        .copyWith(fontSize: 10.5),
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
