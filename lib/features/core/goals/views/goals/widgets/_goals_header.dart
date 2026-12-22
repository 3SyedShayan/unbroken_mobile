part of '../goals.dart';

class _GoalsHeader extends StatelessWidget {
  final int activeCount;
  final int completedCount;
  final VoidCallback onAddGoal;

  const _GoalsHeader({
    required this.activeCount,
    required this.completedCount,
    required this.onAddGoal,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final String subtitle;
    if (activeCount == 0 && completedCount == 0) {
      subtitle = 'Weekly, monthly & custom horizons';
    } else if (completedCount > 0) {
      subtitle = '$activeCount active · $completedCount done';
    } else {
      subtitle = activeCount == 1 ? '1 active goal' : '$activeCount active goals';
    }

    return Padding(
      padding: Space.sym(20, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Goals', style: AppText.h1b.cl(AppTheme.c.text)),
                Space.y.t04,
                AppAnimatedText(
                  text: subtitle,
                  style: AppText.b2.cl(AppTheme.c.subText),
                ),
              ],
            ),
          ),
          Space.x.t12,
          GestureDetector(
            onTap: onAddGoal,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: Space.sym(12, 8),
              decoration: BoxDecoration(
                color: AppTheme.c.specBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.c.border, width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.track_changes_rounded,
                    size: 18,
                    color: AppTheme.c.accent,
                  ),
                  Space.x.t08,
                  Text(
                    '+ Goal',
                    style: AppText.b2b.cl(AppTheme.c.accent),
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
