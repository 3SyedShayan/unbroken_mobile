# Goals & Folders Flow

**Scope:** `lib/features/core/goals/views/goals/`, `lib/features/core/goals/views/folder_form/`, `lib/features/core/goals/viewmodel/`

## Screen & State Contract
- [ ] `GoalsScreen` renders inside `HomeScreen` without a nested `Scaffold` and coordinates selection/filter ephemeral state via `_ScreenState` (selected folder index, filter, archived sheet toggle).
- [ ] Loading state renders `_GoalsShimmer` (`AppShimmer`) transitioning smoothly to loaded folders or `_EmptyFoldersView`.

## Folder Management
- [ ] Horizontal `_FolderCarousel` lets users switch active folder and highlights the active banner (`_FolderBannerCard`).
- [ ] `GoalFolderFormScreen` (`goals/views/folder_form/`) supports creating/editing folders with `_FormKeys.formKey`, cadence selector (`_CadenceSelector`), emoji picker, and color picker.
- [ ] Archiving a folder moves it into `_ArchivedFoldersSheet` with one-tap restore and delete actions, updating Firestore & `GoalsState` cleanly.

## Goal CRUD & Quick-Add
- [ ] `_QuickAddGoalBar` validates empty/whitespace input, dispatches creation to `GoalsCubit`, and clears input cleanly on submission.
- [ ] `GoalTile` toggles completion with `AppAnimatedCheckmark` and opens `_GoalEditSheet` for renaming, priority/cadence/notes, or deletion.
- [ ] Deleting a goal or folder surfaces clear feedback via `SnackbarService.instance` positioned cleanly above `HomeScreen._BottomNavBar`.

## Regression Tests
- [ ] `test/features/goals/goals_tab_test.dart`
- [ ] `test/features/goals/goals_test.dart`
