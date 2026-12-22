part of 'app_activity_heatmap.dart';

class _WeekStripGrid extends StatelessWidget {
  final Color baseColor;
  final DateTime today;
  final int days;
  final bool showDayNumbers;
  final double maxCellSize;
  final DateTime? selectedDay;
  final int Function(DateTime date) levelForDate;
  final ValueChanged<DateTime>? onDayTap;

  const _WeekStripGrid({
    required this.baseColor,
    required this.today,
    required this.days,
    required this.showDayNumbers,
    required this.maxCellSize,
    required this.selectedDay,
    required this.levelForDate,
    required this.onDayTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final count = days.clamp(1, 7);
    final startDay = DateTime(today.year, today.month, today.day - (count - 1));
    final stripDays = [
      for (var i = 0; i < count; i++)
        DateTime(startDay.year, startDay.month, startDay.day + i),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final rawWidth = (constraints.maxWidth - gap * (count - 1)) / count;
        final cellHeight =
            rawWidth.clamp(32.0, math.max(36.0, maxCellSize + 6)).toDouble();
        const radius = 9.0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                for (var i = 0; i < stripDays.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(
                    child: Center(
                      child: Text(
                        _weekdayLetter(stripDays[i].weekday),
                        style: AppText.l1b.cl(
                          stripDays[i] == today
                              ? baseColor
                              : AppTheme.c.subText,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Space.y.t08,
            Row(
              children: [
                for (var i = 0; i < stripDays.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(
                    child: _HeatmapCell(
                      day: stripDays[i],
                      today: today,
                      selectedDay: selectedDay,
                      baseColor: baseColor,
                      height: cellHeight,
                      radius: radius,
                      showDayNumber: showDayNumbers,
                      level: levelForDate(stripDays[i]),
                      onDayTap: onDayTap,
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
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
