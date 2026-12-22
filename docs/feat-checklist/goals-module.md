# Goals & Horizons Flow

**Scope:** `lib/features/core/goals/views/goals/`, `lib/features/core/goals/views/horizon_detail/`, `lib/features/core/goals/viewmodel/`, `lib/features/core/goals/domain/`

## Screen & State Contract
- [ ] `GoalsScreen` renders inside `HomeScreen` without a nested `Scaffold`, showing built-in `This Week` & `This Month` rows, `MY HORIZONS` custom horizons, and a collapsible `Completed` dropdown.
- [ ] Loading state renders `_GoalsShimmer` (`AppShimmer`) transitioning smoothly once `GoalsCubit.observeGoals` emits.
- [ ] Tapping any horizon row pushes `GoalHorizonDetailScreen` (`/goals/horizon`) with `GoalHorizonRef`.

## Custom Horizon & Category Management
- [ ] `showCustomHorizonSheet` creates/edits `CustomGoalHorizon` (`name`, start/end timeline + presets, curated vector `iconKey`, `colorHex`), and deleting a horizon with goals prompts to move them to `This Month` or delete both.
- [ ] `GoalCategory` is user-created only and stored separately from `TaskCategory` (`savedGoalCategories` + `goal_items.category`).

## Goal CRUD, Decomposition & Task Sync
- [ ] `_QuickAddGoalBar` in `GoalHorizonDetailScreen` validates empty/whitespace input, supports optional Goal Category and Target Date, dispatches creation to `GoalsCubit`, and clears cleanly on submission.
- [ ] `GoalTile` toggles completion with `AppAnimatedCheckmark`, expands inline subtasks when decomposed, and opens `showGoalFormSheet` for renaming, switching horizons, categorizing, dividing into `sourceGoalId`-linked tasks, pushing steps to Today, notes, target date, or deletion.
- [ ] Tasks linked to a goal (`sourceGoalId`) render `GoalOriginBanner` on Today (`FocusListCard`) and `TasksScreen` (`UpcomingTaskTile`), and `_GoalTaskSyncListener` automatically updates parent goal completion when linked subtasks finish or reopen.
- [ ] Deleting a goal surfaces Undo feedback via `SnackbarService.instance` positioned cleanly above `HomeScreen._BottomNavBar`.

## Regression Tests
- [ ] `test/features/goals/goals_tab_test.dart`
- [ ] `test/features/goals/goals_test.dart`
- [ ] `test/features/goals/goal_progress_calculator_test.dart`
