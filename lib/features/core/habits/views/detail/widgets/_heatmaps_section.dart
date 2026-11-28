part of '../detail.dart';

class _HeatmapsSection extends StatelessWidget {
  final Habit habit;
  final DateTime today;
  final bool weekStartsMonday;
  final Set<String> completedKeys;
  final bool Function(DateTime date) isDone;
  final ValueChanged<DateTime> onToggleDay;

  const _HeatmapsSection({
    required this.habit,
    required this.today,
    required this.weekStartsMonday,
    required this.completedKeys,
    required this.isDone,
    required this.onToggleDay,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LAST 18 WEEKS',
          style: AppText.l1b
              .cl(AppTheme.c.inkFaint)
              .copyWith(letterSpacing: 1.2),
        ),
        Space.y.t12,
        Container(
          padding: Space.a.t16,
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.c.border,
              width: 1,
            ),
          ),
          child: AppActivityHeatmap(
            baseColor: habit.color,
            today: today,
            weekStartsMonday: weekStartsMonday,
            layout: HeatmapLayout.weekColumns,
            weeks: 18,
            fitWidth: false,
            maxCellSize: 20,
            showLegend: false,
            levelForDate: (d) =>
                completedKeys.contains(DaySettings.dayKey(d)) ? 4 : 0,
          ),
        ),
        Space.y.t24,
        Text(
          DateFormat('MMMM yyyy').format(today).toUpperCase(),
          style: AppText.l1b
              .cl(AppTheme.c.inkFaint)
              .copyWith(letterSpacing: 1.2),
        ),
        Space.y.t12,
        Container(
          padding: Space.a.t16,
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.c.border,
              width: 1,
            ),
          ),
          child: MonthHeatmap(
            color: habit.color,
            today: today,
            weekStartsMonday: weekStartsMonday,
            isDone: isDone,
            onToggleDay: onToggleDay,
          ),
        ),
      ],
    );
  }
}
