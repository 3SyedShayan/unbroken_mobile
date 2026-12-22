part of '../horizon_detail.dart';

class _HorizonDetailHeader extends StatelessWidget {
  final GoalHorizonRef horizonRef;
  final CustomGoalHorizon? customHorizon;
  final HorizonGoalProgress progress;
  final DateTime today;
  final VoidCallback onBack;
  final VoidCallback? onEditCustomHorizon;
  final VoidCallback onAddGoal;

  const _HorizonDetailHeader({
    required this.horizonRef,
    this.customHorizon,
    required this.progress,
    required this.today,
    required this.onBack,
    this.onEditCustomHorizon,
    required this.onAddGoal,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = switch (horizonRef.type) {
      GoalHorizonType.weekly =>
        GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex),
      GoalHorizonType.monthly =>
        GoalHorizonStyle.colorForHex(GoalHorizonStyle.monthlyColorHex),
      GoalHorizonType.custom =>
        GoalHorizonStyle.colorForHex(customHorizon?.colorHex),
    };

    final String subtitle;
    if (customHorizon != null) {
      final summary = GoalPeriodHelper.customTimelineSummary(
        customHorizon!,
        today,
      );
      subtitle = [
        if (summary.rangeLabel.isNotEmpty) summary.rangeLabel,
        if (summary.countdownLabel.isNotEmpty) summary.countdownLabel,
      ].join(' · ');
    } else {
      subtitle = progress.totalGoals > 0
          ? '${progress.completedGoals} of ${progress.totalGoals} done · ${progress.countdownLabel}'
          : progress.countdownLabel;
    }

    return Padding(
      padding: Space.sym(20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: onBack,
              ),
              Space.x.t12,
              GoalHorizonBadge.forHorizon(
                type: horizonRef.type,
                customHorizon: customHorizon,
                size: 32,
              ),
              Space.x.t08,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      progress.title,
                      style: AppText.h3b.cl(AppTheme.c.text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: AppText.l1.cl(AppTheme.c.subText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (onEditCustomHorizon != null) ...[
                Space.x.t04,
                AppIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: 'Edit horizon',
                  onTap: onEditCustomHorizon!,
                ),
              ],
              Space.x.t04,
              AppIconButton(
                icon: Icons.add_rounded,
                tooltip: 'New goal',
                onTap: onAddGoal,
              ),
            ],
          ),
          if (progress.totalGoals > 0) ...[
            Space.y.t12,
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: TweenAnimationBuilder<double>(
                      duration: AppProps.medium,
                      curve: Curves.easeOutCubic,
                      tween: Tween<double>(end: progress.ratio),
                      builder: (_, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 4,
                        backgroundColor: AppTheme.c.border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          progress.isComplete ? AppTheme.c.success : color,
                        ),
                      ),
                    ),
                  ),
                ),
                Space.x.t12,
                Text(
                  '${progress.completedGoals}/${progress.totalGoals} · ${progress.percent}%',
                  style: AppText.l1b.cl(
                    progress.isComplete ? AppTheme.c.success : color,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
