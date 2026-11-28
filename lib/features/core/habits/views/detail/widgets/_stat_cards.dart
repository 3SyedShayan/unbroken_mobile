part of '../detail.dart';

class _StatCards extends StatelessWidget {
  final HabitMetrics metrics;

  const _StatCards({required this.metrics});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      children: [
        Expanded(
          child: _StatTile(value: '${metrics.stats.best}', label: 'Longest'),
        ),
        Space.x.t08,
        Expanded(
          child: _StatTile(
            value: '${metrics.consistency}%',
            label: 'Consistency',
          ),
        ),
        Space.x.t08,
        Expanded(
          child: _StatTile(value: '${metrics.totalDays}', label: 'Total days'),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(12, 14),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        children: [
          Text(value, style: AppText.stat.cl(AppTheme.c.text)),
          Space.y.t04,
          Text(label, style: AppText.l1.cl(AppTheme.c.inkFaint)),
        ],
      ),
    );
  }
}
