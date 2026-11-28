part of '../today.dart';

class _HabitsSectionHeader extends StatelessWidget {
  final int completed;
  final int total;
  final bool isPlanningTomorrow;
  final bool canReorder;
  final VoidCallback onReorder;
  final VoidCallback onAddHabit;

  const _HabitsSectionHeader({
    required this.completed,
    required this.total,
    this.isPlanningTomorrow = false,
    required this.canReorder,
    required this.onReorder,
    required this.onAddHabit,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final title = isPlanningTomorrow
        ? 'TOMORROW\'S HABITS'
        : (total > 0 ? 'HABITS · $completed/$total' : 'HABITS');

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.2),
          ),
        ),
        if (canReorder) ...[
          GestureDetector(
            onTap: onReorder,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: Space.sym(8, 4),
              decoration: BoxDecoration(
                color: AppTheme.c.specBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.c.border, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swap_vert_rounded,
                    size: 14,
                    color: AppTheme.c.subText,
                  ),
                  Space.xf(3),
                  Text('Order', style: AppText.l1b.cl(AppTheme.c.subText)),
                ],
              ),
            ),
          ),
          Space.x.t08,
        ],
        GestureDetector(
          onTap: onAddHabit,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: Space.sym(8, 4),
            decoration: BoxDecoration(
              color: AppTheme.c.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('+ Habit', style: AppText.l1b.cl(AppTheme.c.accent)),
          ),
        ),
      ],
    );
  }
}
