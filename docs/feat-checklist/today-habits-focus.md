# Today, Habits & Focus Flow

**Scope:** `lib/features/core/home/views/today/`, `lib/features/core/habits/`, `lib/features/core/focus/`

## Screen & State Contract
- [ ] `HomeScreen` hosts the single root `Screen` + `_BottomNavBar` with lazy tab initialization (`_visitedTabs`).
- [ ] `TodayScreen` renders directly inside `HomeScreen` (zero nested `Scaffold`) with `_ScreenState` managing reorder/sheet state only.
- [ ] Loading state renders `_TodayShimmer` (`AppShimmer`) and cross-fades cleanly via `AnimatedSwitcher(duration: AppProps.medium)` with `ValueKey`s.

## Habits & Flame Check-In
- [ ] Tapping a habit flame check-in updates optimistic/synced entry state for today, animates `AppAnimatedCheckmark` / `FlameHero`, and recalculates current/longest streaks.
- [ ] Scheduled-day rules are respected (scheduled vs. unscheduled habits, archived/deleted exclusion).
- [ ] Drag/modal reorder persists `habitOrder` cleanly and preserves order across reloads.
- [ ] `HabitDetailScreen` (`habits/views/detail/`) shows flame hero, stat cards, 7-day strip, and 1M/3M/1Y `AppActivityHeatmap`s (`_ScreenState` manages selected window/month cursor).
- [ ] `HabitFormScreen` (`habits/views/form/`) validates via `_FormKeys.formKey`, dismisses keyboard cleanly (`keyboardHandler: true`), and creates/updates habits.

## Focus Sprint List & End Day
- [ ] `FocusListCard` displays pinned focus items pulled from Goals/Tasks or added ad-hoc (`_FocusRow`), supporting completion toggle, tap-to-expand inline actions (start, estimate, edit, delete), and swipe-left removal with Undo.
- [ ] Pulling goals into Focus (`pull_goal_sheet.dart`) excludes already-pinned or archived items cleanly.
- [ ] End Day (`end_day_sheet.dart`) is only available from 11:00 PM through `dayEndHour` (`DaySettings.canEndDayEarly`), summarizes completed vs. remaining habits/focus items, and transitions the active day boundary cleanly while keeping `Back to <Day>` accessible if already ended.

## Regression Tests
- [ ] `test/features/home/home_navigation_test.dart`
- [ ] `test/features/home/today_tab_test.dart`
- [ ] `test/features/home/today_summary_calculator_test.dart`
- [ ] `test/features/habits/*`
- [ ] `test/features/focus/*`
