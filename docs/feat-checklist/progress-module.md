# Progress & Momentum Flow

**Scope:** `lib/features/core/progress/views/progress/`, `lib/features/core/progress/utils/progress_aggregator.dart`

## Screen & State Contract
- [ ] `ProgressScreen` renders inside `HomeScreen` without a nested `Scaffold`.
- [ ] `_ScreenState` tracks the selected time range (`week`, `month`, `quarter`, `year`), selected habit filter, and local view toggles.
- [ ] `listeners/_progress_range_listener.dart` listens to `HabitsCubit` / range-fetch failures and surfaces `SnackbarService.instance.showError(...)` without wiping cached range data.

## Metrics, Heatmaps & Empty States
- [ ] Loading range data displays `_ProgressShimmer` (`AppShimmer`) transitioning via `AnimatedSwitcher` to `_MomentumSummaryRow`, `ActivityOverviewCard`, and per-habit `HabitProgressCard`s.
- [ ] `ProgressAggregator` computes adherence rate, streaks, and activity buckets matching `dayStartHour` / `weekStartsMonday` user settings.
- [ ] When no active habits exist, `_ProgressEmptyBody` renders `AppEmptyState` cleanly.
- [ ] Delta-synced entries update heatmaps and completion totals without redundant full-collection Firestore reads.

## Regression Tests
- [ ] `test/features/progress/progress_aggregator_test.dart`
- [ ] `test/features/progress/progress_tab_test.dart`
