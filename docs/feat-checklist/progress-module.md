# Progress & Momentum Flow

**Scope:** `lib/features/core/progress/views/progress/`, `lib/features/core/progress/domain/`, `lib/features/core/progress/widgets/`

## Screen & State Contract
- [ ] `ProgressScreen` renders inside `HomeScreen` without a nested `Scaffold`.
- [ ] `_ScreenState` tracks the selected time range (`1W`, `1M`, `3M`, `6M`), shared `All | Habits | Tasks` filter, `selectedDay`, and chart `scrubbedChartIndex`.
- [ ] `listeners/_progress_range_listener.dart` expands habit/focus history windows when `progressRange` changes without wiping cached range data.

## Metrics, Charts, Goals & Heatmaps
- [ ] Loading range data displays `_ProgressShimmer` (`AppShimmer`) transitioning via `AnimatedSwitcher` to `_MomentumSummaryRow`, `ProgressTrendCard` (`AppLineChart`), optional `GoalsProgressStrip`, `ActivityOverviewCard`, and per-habit `HabitProgressCard`s.
- [ ] `ProgressAggregator` computes adherence rate, streaks, `ProgressChartPoint` series (daily for `1W`/`1M`, 7-day average buckets for `3M`/`6M`), `GoalsRangeSummary` (Weekly, Monthly & Custom horizons), and per-day `goalsCompleted`.
- [ ] `1W` renders a 7-day `HeatmapLayout.weekStrip` in `ActivityOverviewCard` and 7-day inline pills in `HabitProgressCard`.
- [ ] `GoalsProgressStrip` renders as a compact 1-row strip when `goalsSummary.hasAnyData` is true (hidden completely when 0 goals exist) and jumps to `GoalsScreen` on tap.
- [ ] When no habits, tracked task days, or goal activity exist, `_ProgressEmptyBody` renders `AppEmptyState` cleanly.

## Regression Tests
- [ ] `test/features/progress/progress_aggregator_test.dart`
- [ ] `test/features/progress/progress_tab_test.dart`
- [ ] `test/shared/widgets/app_line_chart_test.dart`
