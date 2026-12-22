part of '../detail.dart';

class _HeroFlameBlock extends StatelessWidget {
  final Habit habit;
  final int currentStreak;
  final bool isDone;
  final VoidCallback onToggle;
  final VoidCallback onDurationTap;
  final VoidCallback onScheduleTap;

  const _HeroFlameBlock({
    required this.habit,
    required this.currentStreak,
    required this.isDone,
    required this.onToggle,
    required this.onDurationTap,
    required this.onScheduleTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final estimatedMinutes = TaskEstimate.sanitize(habit.estimatedMinutes);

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
          Space.y.t12,
          Wrap(
            spacing: SpaceToken.t08,
            runSpacing: SpaceToken.t08,
            alignment: WrapAlignment.center,
            children: [
              GestureDetector(
                onTap: onDurationTap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: Space.sym(10, 4),
                  decoration: BoxDecoration(
                    color: estimatedMinutes != null
                        ? habit.color.withValues(alpha: 0.12)
                        : AppTheme.c.subBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: estimatedMinutes != null
                          ? habit.color.withValues(alpha: 0.3)
                          : AppTheme.c.border,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: estimatedMinutes != null
                            ? habit.color
                            : AppTheme.c.subText,
                      ),
                      Space.x.t04,
                      Text(
                        estimatedMinutes != null
                            ? TaskEstimate.format(estimatedMinutes)
                            : 'Set time',
                        style: AppText.l1b.cl(
                          estimatedMinutes != null
                              ? habit.color
                              : AppTheme.c.subText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: onScheduleTap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: Space.sym(10, 4),
                  decoration: BoxDecoration(
                    color: habit.isScheduled
                        ? habit.color.withValues(alpha: 0.12)
                        : AppTheme.c.subBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: habit.isScheduled
                          ? habit.color.withValues(alpha: 0.3)
                          : AppTheme.c.border,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        habit.isScheduled && habit.reminderEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.calendar_today_rounded,
                        size: 13,
                        color: habit.isScheduled
                            ? habit.color
                            : AppTheme.c.subText,
                      ),
                      Space.x.t04,
                      Text(
                        habit.isScheduled
                            ? DaySchedulePlanner.formatTimeOfDay(
                                habit.scheduledStartMinutes!,
                              )
                            : 'Schedule',
                        style: AppText.l1b.cl(
                          habit.isScheduled ? habit.color : AppTheme.c.subText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
