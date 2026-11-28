part of '../detail.dart';

class _HeroFlameBlock extends StatelessWidget {
  final Habit habit;
  final int currentStreak;
  final bool isDone;
  final VoidCallback onToggle;

  const _HeroFlameBlock({
    required this.habit,
    required this.currentStreak,
    required this.isDone,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Container(
      width: double.infinity,
      padding: Space.v.t24,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        children: [
          FlameHero(size: 56, emoji: habit.emoji.isEmpty ? '🔥' : habit.emoji),
          Space.y.t08,
          Text(
            '$currentStreak',
            style: AppText.heroStat.copyWith(
              fontSize: 64,
              color: habit.color,
              height: 1.0,
            ),
          ),
          Space.y.t04,
          Text(
            'DAY STREAK',
            style: AppText.l1b
                .cl(AppTheme.c.inkFaint)
                .copyWith(letterSpacing: 2.0),
          ),
          Space.y.t16,
          GestureDetector(
            onTap: onToggle,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: Space.sym(24, 12),
              decoration: BoxDecoration(
                color: isDone
                    ? habit.color.withValues(alpha: 0.14)
                    : habit.color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                isDone ? '✓ Done today' : 'Mark done today',
                style: AppText.b1b.cl(isDone ? habit.color : Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
