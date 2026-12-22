import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/habits/domain/streak_calculator.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_models.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/design/heatmap/app_activity_heatmap.dart';

class HabitProgressCard extends StatelessWidget {
  final HabitRangeSummary summary;
  final ProgressRange range;
  final DateTime today;
  final bool weekStartsMonday;

  const HabitProgressCard({
    super.key,
    required this.summary,
    required this.range,
    required this.today,
    required this.weekStartsMonday,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final habit = summary.habit;
    final emoji = habit.emoji.isEmpty ? '🔥' : habit.emoji;
    final showStreakFlame = StreakCalculator.shouldShowStreakFlame(
      summary.currentStreak,
    );

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, AppRoutes.habitDetail, arguments: habit);
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.a.t16,
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.c.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 18)),
                Space.x.t08,
                Expanded(
                  child: Text(
                    habit.name,
                    style: AppText.h3b.cl(AppTheme.c.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Space.x.t08,
                Container(
                  padding: Space.sym(7, 2),
                  decoration: BoxDecoration(
                    color: habit.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${summary.consistencyPercent}%',
                    style: AppText.l1b.cl(habit.color),
                  ),
                ),
                Space.x.t08,
                Text(
                  showStreakFlame
                      ? '🔥 ${summary.currentStreak}d'
                      : '${summary.currentStreak}d',
                  style: AppText.b2b.cl(
                    summary.currentStreak > 0
                        ? habit.color
                        : AppTheme.c.subText,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppTheme.c.subText,
                ),
              ],
            ),
            Space.y.t12,
            if (range == ProgressRange.oneWeek)
              _WeeklyHabitStrip(
                baseColor: habit.color,
                today: today,
                completedDayKeys: summary.completedDayKeys,
                completedCount: summary.completedDaysInRange,
              )
            else
              AppActivityHeatmap(
                baseColor: habit.color,
                today: today,
                weekStartsMonday: weekStartsMonday,
                layout: range.isCalendarMonthLayout
                    ? HeatmapLayout.calendarMonth
                    : HeatmapLayout.weekColumns,
                weeks: range.weeks,
                days: range.days,
                fitWidth: range != ProgressRange.sixMonths,
                maxCellSize: 20,
                showLegend: false,
                showDayNumbers: false,
                levelForDate: (date) =>
                    summary.completedDayKeys.contains(DaySettings.dayKey(date))
                    ? 4
                    : 0,
              ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyHabitStrip extends StatelessWidget {
  final Color baseColor;
  final DateTime today;
  final Set<String> completedDayKeys;
  final int completedCount;

  const _WeeklyHabitStrip({
    required this.baseColor,
    required this.today,
    required this.completedDayKeys,
    required this.completedCount,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(
          normalizedToday.year,
          normalizedToday.month,
          normalizedToday.day - i,
        ),
    ];

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) Space.x.t04,
                Expanded(
                  child: _WeeklyHabitPill(
                    day: days[i],
                    isToday: days[i] == normalizedToday,
                    isDone:
                        completedDayKeys.contains(DaySettings.dayKey(days[i])),
                    baseColor: baseColor,
                  ),
                ),
              ],
            ],
          ),
        ),
        Space.x.t12,
        Text(
          '$completedCount/7',
          style: AppText.l1b.cl(AppTheme.c.subText),
        ),
      ],
    );
  }
}

class _WeeklyHabitPill extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final bool isDone;
  final Color baseColor;

  const _WeeklyHabitPill({
    required this.day,
    required this.isToday,
    required this.isDone,
    required this.baseColor,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final letter = _weekdayLetter(day.weekday);
    return Container(
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDone ? baseColor : AppTheme.c.emptyCell,
        borderRadius: BorderRadius.circular(7),
        border: !isDone && isToday
            ? Border.all(color: baseColor.withValues(alpha: 0.75), width: 1.3)
            : null,
      ),
      child: Text(
        letter,
        style: AppText.l1b
            .cl(isDone ? AppTheme.c.onPrimary : AppTheme.c.subText)
            .copyWith(fontSize: 10.5),
      ),
    );
  }

  static String _weekdayLetter(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'M';
      case DateTime.tuesday:
        return 'T';
      case DateTime.wednesday:
        return 'W';
      case DateTime.thursday:
        return 'T';
      case DateTime.friday:
        return 'F';
      case DateTime.saturday:
        return 'S';
      case DateTime.sunday:
      default:
        return 'S';
    }
  }
}
