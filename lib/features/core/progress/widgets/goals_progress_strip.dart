import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_models.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';

/// Compact 1-row Goals summary strip for `ProgressScreen` (~64px tall).
class GoalsProgressStrip extends StatelessWidget {
  final GoalsRangeSummary summary;
  final ProgressRange range;
  final VoidCallback? onOpenGoals;

  const GoalsProgressStrip({
    super.key,
    required this.summary,
    required this.range,
    this.onOpenGoals,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final weekly = summary.weekly;
    final monthly = summary.monthly;
    final customCount = summary.customHorizons.length;
    final customSingle = customCount == 1 ? summary.customHorizons.first : null;
    final barRatio = (range == ProgressRange.oneWeek && weekly != null)
        ? weekly.ratio
        : summary.overallRatio;
    final barColor = barRatio >= 1.0 ? AppTheme.c.success : AppTheme.c.accent;

    return GestureDetector(
      onTap: onOpenGoals,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.c.border, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: Space.sym(14, 11),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.c.accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.track_changes_rounded,
                      size: 16,
                      color: AppTheme.c.accent,
                    ),
                  ),
                  Space.x.t08,
                  Text(
                    'Goals',
                    style: AppText.b2b.cl(AppTheme.c.text),
                  ),
                  Space.x.t08,
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (weekly != null) ...[
                            _HorizonPercentPill(
                              label: 'Week ${weekly.percent}%',
                              color: weekly.isComplete
                                  ? AppTheme.c.success
                                  : GoalHorizonStyle.colorForHex(
                                      GoalHorizonStyle.weeklyColorHex,
                                    ),
                            ),
                            Space.xf(6),
                          ],
                          if (monthly != null) ...[
                            _HorizonPercentPill(
                              label: 'Month ${monthly.percent}%',
                              color: monthly.isComplete
                                  ? AppTheme.c.success
                                  : GoalHorizonStyle.colorForHex(
                                      GoalHorizonStyle.monthlyColorHex,
                                    ),
                            ),
                            Space.xf(6),
                          ],
                          if (customSingle != null) ...[
                            _HorizonPercentPill(
                              label:
                                  '${customSingle.title} ${customSingle.percent}%',
                              color: customSingle.isComplete
                                  ? AppTheme.c.success
                                  : GoalHorizonStyle.colorForHex(
                                      customSingle.customHorizon?.colorHex,
                                    ),
                            ),
                            Space.xf(6),
                          ] else if (customCount > 1) ...[
                            _HorizonPercentPill(
                              label: '+$customCount custom',
                              color: GoalHorizonStyle.colorForHex(
                                GoalHorizonStyle.defaultCustomColorHex,
                              ),
                            ),
                            Space.xf(6),
                          ],
                          if (summary.completedInRange > 0)
                            _HorizonPercentPill(
                              label: '${summary.completedInRange} done',
                              color: AppTheme.c.success,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (onOpenGoals != null) ...[
                    Space.x.t04,
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppTheme.c.subText,
                    ),
                  ],
                ],
              ),
            ),
            TweenAnimationBuilder<double>(
              duration: AppProps.medium,
              curve: Curves.easeOutCubic,
              tween: Tween<double>(end: barRatio.clamp(0.0, 1.0)),
              builder: (_, val, _) => LinearProgressIndicator(
                value: val,
                minHeight: 3,
                backgroundColor: AppTheme.c.border.withValues(alpha: 0.45),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HorizonPercentPill extends StatelessWidget {
  final String label;
  final Color color;

  const _HorizonPercentPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(7, 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: AppText.l1b.cl(color).copyWith(fontSize: 10.5),
      ),
    );
  }
}
