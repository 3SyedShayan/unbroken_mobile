part of 'focus_list_card.dart';

class _FocusHeader extends StatelessWidget {
  final int streak;
  final bool cleared;
  final bool isPlanningTomorrow;
  final String? statusLine;
  final int done;
  final int total;
  final int scheduledCount;
  final VoidCallback? onOpenDayPlan;
  final bool showPullTasks;
  final int unpushedDueCount;
  final VoidCallback? onPullTasks;

  const _FocusHeader({
    required this.streak,
    required this.cleared,
    required this.isPlanningTomorrow,
    required this.statusLine,
    required this.done,
    required this.total,
    this.scheduledCount = 0,
    this.onOpenDayPlan,
    required this.showPullTasks,
    required this.unpushedDueCount,
    required this.onPullTasks,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final showStreakFlame = StreakCalculator.shouldShowStreakFlame(streak);
    final pullLabel =
        unpushedDueCount > 0 ? 'Pull · $unpushedDueCount' : 'Pull';
    final hasStatusLine = statusLine != null && statusLine!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      isPlanningTomorrow
                          ? "TOMORROW'S TASKS"
                          : "TODAY'S TASKS",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.l1b
                          .cl(AppTheme.c.subText)
                          .copyWith(letterSpacing: 1.1),
                    ),
                  ),
                  if (total > 0) ...[
                    Space.x.t08,
                    Text(
                      '$done/$total',
                      style: AppText.l1b.cl(
                        cleared ? AppTheme.c.success : AppTheme.c.subText,
                      ),
                    ),
                  ],
                  if (showStreakFlame) ...[
                    Space.x.t08,
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 11)),
                        Space.xf(2),
                        AnimatedSwitcher(
                          duration: AppProps.fast,
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                                scale: CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack,
                                ),
                                child: child,
                              ),
                          child: Text(
                            '$streak',
                            key: ValueKey(streak),
                            style: AppText.l1b.cl(
                              cleared ? AppTheme.c.accent : AppTheme.c.subText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (onOpenDayPlan != null) ...[
              Space.x.t08,
              Tooltip(
                message: 'Plan day timeline',
                child: GestureDetector(
                  onTap: onOpenDayPlan,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: Space.sym(8, 4),
                    decoration: BoxDecoration(
                      color: scheduledCount > 0
                          ? AppTheme.c.accent.withValues(alpha: 0.12)
                          : AppTheme.c.subBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.calendar_clock,
                          size: 12,
                          color: scheduledCount > 0
                              ? AppTheme.c.accent
                              : AppTheme.c.subText,
                        ),
                        Space.x.t04,
                        Text(
                          'Plan',
                          style: AppText.l1b.cl(
                            scheduledCount > 0
                                ? AppTheme.c.accent
                                : AppTheme.c.subText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (showPullTasks && onPullTasks != null) ...[
              Space.x.t08,
              Tooltip(
                message: 'Pull from Tasks or Goals',
                child: GestureDetector(
                  onTap: onPullTasks,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: Space.sym(8, 4),
                    decoration: BoxDecoration(
                      color: AppTheme.c.accent.withValues(
                        alpha: unpushedDueCount > 0 ? 0.16 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.upcoming_rounded,
                          size: 13,
                          color: AppTheme.c.accent,
                        ),
                        Space.x.t04,
                        Text(
                          pullLabel,
                          style: AppText.l1b.cl(AppTheme.c.accent),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (hasStatusLine) ...[
          Space.y.t04,
          AppAnimatedText(
            text: statusLine!,
            style: AppText.b2.cl(
              cleared ? AppTheme.c.accent : AppTheme.c.subText,
            ),
          ),
        ],
      ],
    );
  }
}
