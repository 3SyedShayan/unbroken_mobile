import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_models.dart';
import 'package:unbroken_mobile/features/core/progress/domain/progress_range.dart';
import 'package:unbroken_mobile/shared/widgets/design/charts/app_line_chart.dart';

class ProgressTrendCard extends StatelessWidget {
  final ProgressSnapshot snapshot;
  final ActivityFilter filter;
  final int? selectedIndex;
  final ValueChanged<ActivityFilter> onFilterChanged;
  final ValueChanged<int?> onSelectIndex;

  const ProgressTrendCard({
    super.key,
    required this.snapshot,
    required this.filter,
    required this.selectedIndex,
    required this.onFilterChanged,
    required this.onSelectIndex,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final activeColor =
        filter == ActivityFilter.tasks ? AppTheme.c.success : AppTheme.c.accent;

    final chartPoints = snapshot.chartPoints;
    final uiPoints = chartPoints
        .map(
          (p) => AppLineChartPoint(
            value: p.percentFor(filter).toDouble(),
            xLabel: p.label,
            hasData: p.hasEligible,
            markerCount: p.goalsCompleted,
            isOngoing: p.isOngoing,
          ),
        )
        .toList(growable: false);

    final double? averageValue = _computeAverage(chartPoints, filter);
    final selectedPoint = (selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < chartPoints.length)
        ? chartPoints[selectedIndex!]
        : null;

    return Container(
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
              Expanded(
                child: Text(
                  'MOMENTUM TREND',
                  style: AppText.l1b
                      .cl(AppTheme.c.subText)
                      .copyWith(letterSpacing: 1.2),
                ),
              ),
              _TrendFilterChips(
                selected: filter,
                onChanged: onFilterChanged,
              ),
            ],
          ),
          Space.y.t08,
          AnimatedSwitcher(
            duration: AppProps.fast,
            child: selectedPoint != null
                ? _ScrubReadoutBar(
                    key: ValueKey('scrub_${selectedPoint.detailLabel}_$filter'),
                    point: selectedPoint,
                    filter: filter,
                    accentColor: activeColor,
                    onClear: () => onSelectIndex(null),
                  )
                : _TrendDefaultSubtitle(
                    key: ValueKey('default_${snapshot.range.storageKey}_$filter'),
                    averagePercent: averageValue?.round(),
                    hasGoalMarkers: chartPoints.any((p) => p.goalsCompleted > 0),
                    isWeeklyBuckets: snapshot.range != ProgressRange.oneWeek &&
                        snapshot.range != ProgressRange.oneMonth,
                  ),
          ),
          Space.y.t08,
          AppLineChart(
            points: uiPoints,
            lineColor: activeColor,
            markerColor: AppTheme.c.warning,
            averageValue: averageValue,
            selectedIndex: selectedIndex,
            onSelectIndex: onSelectIndex,
            showPointDots: snapshot.range == ProgressRange.oneWeek,
            height: 164,
          ),
        ],
      ),
    );
  }

  double? _computeAverage(
    List<ProgressChartPoint> points,
    ActivityFilter filter,
  ) {
    final eligible = points.where((p) => p.hasEligible).toList();
    if (eligible.isEmpty) return null;
    final sum = eligible.fold<int>(
      0,
      (acc, pt) => acc + pt.percentFor(filter),
    );
    return sum / eligible.length;
  }
}

class _TrendDefaultSubtitle extends StatelessWidget {
  final int? averagePercent;
  final bool hasGoalMarkers;
  final bool isWeeklyBuckets;

  const _TrendDefaultSubtitle({
    super.key,
    required this.averagePercent,
    required this.hasGoalMarkers,
    required this.isWeeklyBuckets,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final avgText = averagePercent != null ? 'Avg $averagePercent%' : 'No data yet';
    final scopeHint = isWeeklyBuckets ? 'Weekly avg' : 'Daily momentum';

    return Row(
      children: [
        Text(avgText, style: AppText.b2b.cl(AppTheme.c.text)),
        Space.x.t08,
        Expanded(
          child: Text(
            '$scopeHint · Tap or drag to inspect',
            style: AppText.l1.cl(AppTheme.c.subText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (hasGoalMarkers) ...[
          Space.x.t08,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: 0.785398,
                child: Container(
                  width: 7,
                  height: 7,
                  color: AppTheme.c.warning,
                ),
              ),
              Space.xf(5),
              Text(
                'Goal win',
                style: AppText.l1.cl(AppTheme.c.subText).copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ScrubReadoutBar extends StatelessWidget {
  final ProgressChartPoint point;
  final ActivityFilter filter;
  final Color accentColor;
  final VoidCallback onClear;

  const _ScrubReadoutBar({
    super.key,
    required this.point,
    required this.filter,
    required this.accentColor,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final pct = point.percentFor(filter);
    final parts = <String>[];
    if (point.habitsTotal > 0) {
      parts.add('${point.habitsDone}/${point.habitsTotal} habits');
    }
    if (point.tasksTotal > 0) {
      parts.add('${point.tasksDone}/${point.tasksTotal} tasks');
    }
    if (point.goalsCompleted > 0) {
      parts.add(
        point.goalsCompleted == 1
            ? '1 goal'
            : '${point.goalsCompleted} goals',
      );
    }
    final detail = parts.isEmpty ? 'No activity logged' : parts.join(' · ');
    final readoutText = point.isOngoing
        ? '${point.detailLabel} · In progress · $detail'
        : '${point.detailLabel} · $detail';

    return Row(
      children: [
        Container(
          padding: Space.sym(7, 2),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$pct%',
            style: AppText.l1b.cl(accentColor),
          ),
        ),
        Space.x.t08,
        Expanded(
          child: Text(
            readoutText,
            style: AppText.l1.cl(AppTheme.c.text),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        GestureDetector(
          onTap: onClear,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: Space.sym(2, 2),
            child: Icon(
              Icons.close_rounded,
              size: 15,
              color: AppTheme.c.subText,
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendFilterChips extends StatelessWidget {
  final ActivityFilter selected;
  final ValueChanged<ActivityFilter> onChanged;

  const _TrendFilterChips({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < ActivityFilter.values.length; i++) ...[
          if (i > 0) Space.x.t04,
          _TrendFilterPill(
            filter: ActivityFilter.values[i],
            isSelected: ActivityFilter.values[i] == selected,
            onTap: () => onChanged(ActivityFilter.values[i]),
          ),
        ],
      ],
    );
  }
}

class _TrendFilterPill extends StatelessWidget {
  final ActivityFilter filter;
  final bool isSelected;
  final VoidCallback onTap;

  const _TrendFilterPill({
    required this.filter,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final activeColor =
        filter == ActivityFilter.tasks ? AppTheme.c.success : AppTheme.c.accent;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(9, 4),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.14)
              : AppTheme.c.subBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          filter.label,
          style: AppText.l1b.cl(isSelected ? activeColor : AppTheme.c.subText),
        ),
      ),
    );
  }
}
