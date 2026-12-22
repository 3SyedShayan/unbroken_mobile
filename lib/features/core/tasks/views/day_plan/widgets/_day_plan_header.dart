part of '../day_plan.dart';

class _DayPlanHeader extends StatelessWidget {
  final bool isPlanningTomorrow;
  final int scheduledCount;
  final int totalCount;
  final int plannedMinutes;
  final bool canAutoFill;
  final VoidCallback onBack;
  final VoidCallback onAutoFill;

  const _DayPlanHeader({
    required this.isPlanningTomorrow,
    required this.scheduledCount,
    required this.totalCount,
    required this.plannedMinutes,
    required this.canAutoFill,
    required this.onBack,
    required this.onAutoFill,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final title = isPlanningTomorrow ? "Tomorrow's Plan" : "Today's Plan";
    final subtitle = totalCount == 0
        ? 'Tap any hour to block your day'
        : '$scheduledCount of $totalCount scheduled · ${TaskEstimate.formatTotal(plannedMinutes)}';

    return Padding(
      padding: Space.sym(SpaceToken.t16, SpaceToken.t12),
      child: Row(
        children: [
          AppIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back',
            onTap: onBack,
          ),
          Space.x.t12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: AppText.h3b.cl(AppTheme.c.text)),
                Text(
                  subtitle,
                  style: AppText.l1.cl(AppTheme.c.subText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (canAutoFill) ...[
            Space.x.t08,
            GestureDetector(
              onTap: onAutoFill,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
                decoration: BoxDecoration(
                  color: AppTheme.c.accent.withValues(alpha: 0.14),
                  borderRadius: AppProps.radiusMd.radius(),
                  border: Border.all(
                    color: AppTheme.c.accent.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.sparkles,
                      size: 13,
                      color: AppTheme.c.accent,
                    ),
                    Space.x.t04,
                    Text(
                      'Auto-fill',
                      style: AppText.l1b.cl(AppTheme.c.accent),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
