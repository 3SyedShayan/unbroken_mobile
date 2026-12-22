part of '../today.dart';

class _WorkTimeBreakdownSheet extends StatelessWidget {
  final TodaySummary summary;
  final VoidCallback? onOpenDayPlan;

  const _WorkTimeBreakdownSheet({
    required this.summary,
    this.onOpenDayPlan,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final allDone = summary.remainingWorkMinutes == 0;

    return AppModalBase(
      icon: Icon(
        allDone
            ? Icons.check_circle_outline_rounded
            : Icons.schedule_rounded,
        color: allDone ? AppTheme.c.success : AppTheme.c.accent,
      ),
      title: summary.isPlanningTomorrow
          ? 'Tomorrow\'s Work Time'
          : 'Today\'s Work Time',
      subtitle: allDone
          ? 'All timed habits and tasks completed (${TaskEstimate.formatTotal(summary.totalWorkMinutes)} total).'
          : '${TaskEstimate.formatTotal(summary.remainingWorkMinutes)} remaining out of ${TaskEstimate.formatTotal(summary.totalWorkMinutes)} planned.',
      actions: [
        if (onOpenDayPlan != null)
          AppButton(
            label: 'Open Day Plan',
            style: .creamy,
            size: .small,
            mainAxisSize: .max,
            onTap: () {
              Navigator.pop(context);
              onOpenDayPlan!();
            },
          ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (summary.habitWorkMinutes > 0)
            _WorkTimeBreakdownRow(
              icon: Icons.local_fire_department_rounded,
              iconColor: AppTheme.c.accent,
              label: 'Habits',
              remainingMinutes: summary.remainingHabitWorkMinutes,
              totalMinutes: summary.habitWorkMinutes,
            ),
          if (summary.habitWorkMinutes > 0 && summary.taskWorkMinutes > 0)
            Space.y.t08,
          if (summary.taskWorkMinutes > 0)
            _WorkTimeBreakdownRow(
              icon: Icons.check_circle_outline_rounded,
              iconColor: AppTheme.c.success,
              label: 'Daily tasks',
              remainingMinutes: summary.remainingTaskWorkMinutes,
              totalMinutes: summary.taskWorkMinutes,
            ),
        ],
      ),
    );
  }
}

class _WorkTimeBreakdownRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final int remainingMinutes;
  final int totalMinutes;

  const _WorkTimeBreakdownRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.remainingMinutes,
    required this.totalMinutes,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final isCleared = remainingMinutes == 0;

    return Container(
      padding: Space.sym(14, 12),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: iconColor),
          Space.x.t12,
          Expanded(
            child: Text(label, style: AppText.b1b.cl(AppTheme.c.text)),
          ),
          Text(
            isCleared
                ? 'Done · ${TaskEstimate.formatTotal(totalMinutes)}'
                : '${TaskEstimate.formatTotal(remainingMinutes)} left · ${TaskEstimate.formatTotal(totalMinutes)}',
            style: AppText.b2b.cl(
              isCleared ? AppTheme.c.success : AppTheme.c.subText,
            ),
          ),
        ],
      ),
    );
  }
}
