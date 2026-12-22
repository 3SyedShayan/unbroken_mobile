import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/home/domain/today_summary_calculator.dart';

class TodayHeroCard extends StatelessWidget {
  final TodaySummary summary;
  final int? dayEndHour;
  final VoidCallback? onTapWorkTime;

  const TodayHeroCard({
    super.key,
    required this.summary,
    this.dayEndHour,
    this.onTapWorkTime,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    if (summary.isPlanningTomorrow) {
      return _PlanningHeroCard(
        summary: summary,
        dayEndHour: dayEndHour ?? 3,
      );
    }

    final totalDone = summary.habitsCompleted + summary.tasksCompleted;
    final totalItems = summary.habitsTotal + summary.tasksTotal;
    final badgeColor =
        summary.isUnbroken ? AppTheme.c.success : AppTheme.c.accent;
    final progressLabel =
        totalItems == 0 ? 'Start your day' : '$totalDone of $totalItems done';
    final hasWorkTime = summary.totalWorkMinutes > 0;
    final workTimeDone = summary.remainingWorkMinutes == 0;
    final workTimeLabel = workTimeDone
        ? 'Done'
        : '${TaskEstimate.formatTotal(summary.remainingWorkMinutes)} left';

    return Container(
      padding: Space.a.t16,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: summary.isUnbroken
              ? AppTheme.c.success.withValues(alpha: 0.45)
              : AppTheme.c.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  progressLabel,
                  style: AppText.b1b.cl(AppTheme.c.text),
                ),
              ),
              if (hasWorkTime) ...[
                GestureDetector(
                  onTap: onTapWorkTime,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: Space.sym(6, 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          workTimeDone
                              ? Icons.check_circle_outline_rounded
                              : Icons.schedule_rounded,
                          size: 13,
                          color: workTimeDone
                              ? AppTheme.c.success
                              : AppTheme.c.subText,
                        ),
                        Space.x.t04,
                        Text(
                          workTimeLabel,
                          style: AppText.l1b.cl(
                            workTimeDone
                                ? AppTheme.c.success
                                : AppTheme.c.subText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Space.x.t08,
              ],
              Container(
                padding: Space.sym(8, 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${summary.combinedPercent}%',
                  style: AppText.l1b.cl(badgeColor),
                ),
              ),
            ],
          ),
          Space.y.t12,
          LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              final fillWidth = summary.combinedRatio <= 0.0
                  ? 0.0
                  : (maxWidth * summary.combinedRatio).clamp(6.0, maxWidth);

              return Container(
                height: 8,
                width: maxWidth,
                decoration: BoxDecoration(
                  color: AppTheme.c.emptyCell,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: AppProps.medium,
                    curve: Curves.easeOutCubic,
                    width: fillWidth,
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: summary.isUnbroken
                            ? [AppTheme.c.success, AppTheme.c.success]
                            : [AppTheme.c.accent, AppTheme.c.warning],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              );
            },
          ),
          if (totalItems == 0) ...[
            Space.y.t08,
            Text(
              'Add a task or habit to start building today\'s streak',
              style: AppText.b2.cl(AppTheme.c.subText),
            ),
          ],
          if (summary.isUnbroken) ...[
            Space.y.t12,
            _StatusStrip(
              color: AppTheme.c.success,
              text: '✨ Unbroken day locked in!',
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusStrip extends StatelessWidget {
  final Color color;
  final String text;

  const _StatusStrip({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      width: double.infinity,
      padding: Space.sym(10, 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: AppText.b2b.cl(color),
      ),
    );
  }
}

class _PlanningHeroCard extends StatelessWidget {
  final TodaySummary summary;
  final int dayEndHour;

  const _PlanningHeroCard({
    required this.summary,
    required this.dayEndHour,
  });

  String _formatDayEndHour(int hour) {
    final h = hour % 12;
    final display = h == 0 ? 12 : h;
    final suffix = hour < 12 ? 'AM' : 'PM';
    return '$display:00 $suffix';
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final taskLabel =
        '${summary.tasksTotal} ${summary.tasksTotal == 1 ? 'task' : 'tasks'} planned';
    final unlockTimeLabel = _formatDayEndHour(dayEndHour);

    return Container(
      padding: Space.a.t16,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.c.accent.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.c.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(
                Icons.nights_stay_rounded,
                size: 18,
                color: AppTheme.c.accent,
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
                  "TOMORROW'S PLAN",
                  style: AppText.l1b
                      .cl(AppTheme.c.accent)
                      .copyWith(letterSpacing: 1.0),
                ),
                Space.yf(2),
                Text(
                  '$taskLabel · Habits unlock at $unlockTimeLabel',
                  style: AppText.b2.cl(AppTheme.c.subText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
