part of '../today.dart';

class _DashboardHeader extends StatelessWidget {
  final DateTime activeDay;
  final DateTime naturalToday;
  final String greeting;
  final bool isPlanningTomorrow;
  final bool isUnbroken;
  final VoidCallback onEndDayEarly;
  final VoidCallback onReopenToday;

  const _DashboardHeader({
    required this.activeDay,
    required this.naturalToday,
    required this.greeting,
    required this.isPlanningTomorrow,
    required this.isUnbroken,
    required this.onEndDayEarly,
    required this.onReopenToday,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final dateStr = DateFormat('EEEE, MMM d').format(activeDay).toUpperCase();
    final shortToday = DateFormat('EEE').format(naturalToday);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                dateStr,
                style: AppText.l1b
                    .cl(AppTheme.c.subText)
                    .copyWith(letterSpacing: 1.0),
              ),
            ),
            _DayCycleActionPill(
              isPlanningTomorrow: isPlanningTomorrow,
              isUnbroken: isUnbroken,
              shortTodayLabel: shortToday,
              onEndDayEarly: onEndDayEarly,
              onReopenToday: onReopenToday,
            ),
          ],
        ),
        Space.y.t04,
        AppAnimatedText(text: greeting, style: AppText.h1b.cl(AppTheme.c.text)),
      ],
    );
  }
}

class _DayCycleActionPill extends StatelessWidget {
  final bool isPlanningTomorrow;
  final bool isUnbroken;
  final String shortTodayLabel;
  final VoidCallback onEndDayEarly;
  final VoidCallback onReopenToday;

  const _DayCycleActionPill({
    required this.isPlanningTomorrow,
    required this.isUnbroken,
    required this.shortTodayLabel,
    required this.onEndDayEarly,
    required this.onReopenToday,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final highlight = !isPlanningTomorrow && isUnbroken;
    final foreground = highlight ? AppTheme.c.accent : AppTheme.c.subText;

    return GestureDetector(
      onTap: isPlanningTomorrow ? onReopenToday : onEndDayEarly,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(9, 4),
        decoration: BoxDecoration(
          color: highlight
              ? AppTheme.c.accent.withValues(alpha: 0.12)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: highlight
                ? AppTheme.c.accent.withValues(alpha: 0.35)
                : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPlanningTomorrow
                  ? Icons.undo_rounded
                  : Icons.bedtime_outlined,
              size: 13,
              color: foreground,
            ),
            Space.x.t04,
            Text(
              isPlanningTomorrow ? 'Back to $shortTodayLabel' : 'End Day',
              style: AppText.l1b.cl(foreground),
            ),
          ],
        ),
      ),
    );
  }
}
