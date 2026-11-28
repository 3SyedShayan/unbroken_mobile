part of '../detail.dart';

class _ThisWeekSection extends StatelessWidget {
  final Habit habit;
  final DateTime today;
  final bool weekStartsMonday;
  final bool Function(DateTime date) isDone;
  final ValueChanged<DateTime> onToggleDay;

  const _ThisWeekSection({
    required this.habit,
    required this.today,
    required this.weekStartsMonday,
    required this.isDone,
    required this.onToggleDay,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final days = _buildWeekDays();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'THIS WEEK',
          style: AppText.l1b
              .cl(AppTheme.c.inkFaint)
              .copyWith(letterSpacing: 1.2),
        ),
        Space.y.t12,
        Container(
          padding: Space.sym(12, 16),
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.c.border, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final day in days)
                _WeekDayRing(
                  day: day,
                  today: today,
                  color: habit.color,
                  isDone: isDone(day),
                  onTap: () => onToggleDay(day),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<DateTime> _buildWeekDays() {
    final firstWeekday = weekStartsMonday ? DateTime.monday : DateTime.sunday;
    final weekdayOfToday = today.weekday;
    final rowOfToday = (weekdayOfToday - firstWeekday + 7) % 7;
    final weekStart = DateTime(today.year, today.month, today.day - rowOfToday);

    return List.generate(
      7,
      (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i),
    );
  }
}

class _WeekDayRing extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final Color color;
  final bool isDone;
  final VoidCallback onTap;

  const _WeekDayRing({
    required this.day,
    required this.today,
    required this.color,
    required this.isDone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;
    final isFuture = day.isAfter(today);
    final letter = DateFormat('E').format(day).substring(0, 1);

    return GestureDetector(
      onTap: isFuture ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone ? color : Colors.transparent,
              border: Border.all(
                color: isToday
                    ? color.withValues(alpha: 0.8)
                    : (isDone ? Colors.transparent : AppTheme.c.fieldBorder),
                width: isToday ? 2.0 : 1.0,
              ),
            ),
            child: isDone
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : null,
          ),
          Space.y.t04,
          Text(
            letter,
            style: (isToday ? AppText.l1b : AppText.l1).cl(
              isToday ? color : AppTheme.c.hint,
            ),
          ),
        ],
      ),
    );
  }
}
