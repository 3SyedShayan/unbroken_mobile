# Testing, Seams & Verification (`test/`)

Unbroken Mobile maintains fast, deterministic unit and widget test coverage with zero live Firebase/network calls in CI.

---

## 1. Test Environment & Dependencies
* Uses `flutter_test` from the Flutter SDK (`test/`).
* Uses **`@visibleForTesting` fake repository subclasses (`Repo.test()`)** rather than external mocking packages — keep tests self-contained, fast, and explicit.
* Run the full suite cleanly without hitting pub:

```bash
flutter analyze --no-pub
flutter test --no-pub
```

---

## 2. Test Seams Pattern (`super.test()` + `Repo.ins` / Constructor Injection)

Every repository exposes a test-safe seam so unit and widget tests never initialize Firebase or touch Firestore/Auth:

```dart
class HabitsRepo {
  static HabitsRepo _instance = HabitsRepo._();
  final bool _isTest;

  HabitsRepo._() : _isTest = false;
  factory HabitsRepo() => _instance;

  @visibleForTesting
  HabitsRepo.test() : _isTest = true;

  static HabitsRepo get ins => _instance;

  @visibleForTesting
  static set ins(HabitsRepo repo) => _instance = repo;
  ...
}
```

* Guard real provider calls when `_isTest` is `true` if a fake doesn't override a helper, and override the methods under test in `_FakeHabitsRepo extends HabitsRepo` (`super.test()`).
* Inject fakes either via `Cubit(repo: fakeRepo)` or by assigning `HabitsRepo.ins = fakeRepo` in `setUp()` and restoring cleanly in `tearDown()`.

---

## 3. Widget Test Harness Patterns

### Single Screen / Tab Tests
See [goals_tab_test.dart](../../test/features/goals/goals_tab_test.dart) and [progress_tab_test.dart](../../test/features/progress/progress_tab_test.dart):
* Wrap the widget under test with `MaterialApp` (passing `scaffoldMessengerKey: App.scaffoldMessengerKey`), `ProviderScope` (if Riverpod is read), and `MultiBlocProvider` supplying seeded Cubits.
* Call `App.init(context)` (or render inside `Screen` / `Builder` that initializes `App.init`) so `AppTheme.c`, `Space.*`, and `AppText.*` resolve correctly.
* Pump frames explicitly when `FloatingActionButton` or transient snackbars appear on a single `Scaffold` (e.g., dismiss transient `SnackbarService.instance.hideCurrent()` before tapping widgets anchored near the bottom bar).

### Continuous Animations (`FlameHero` / Pulsing Widgets)
Widgets with repeating `AnimationController`s never settle cleanly with `tester.pumpAndSettle()` — use explicit finite `await tester.pump(const Duration(milliseconds: ...))` steps instead. See [today_tab_test.dart](../../test/features/home/today_tab_test.dart) and [home_navigation_test.dart](../../test/features/home/home_navigation_test.dart).

---

## 4. Current Test Suite Map (`test/`)

| Suite | Covers |
|---|---|
| `test/features/home/` | `HomeScreen` shell tab switching & lazy indexing (`home_navigation_test.dart`), `TodayScreen` rendering (`today_tab_test.dart`), `TodaySummaryCalculator` (`today_summary_calculator_test.dart`) |
| `test/features/habits/` | Entries & flame button (`entry_and_flame_button_test.dart`), `HabitDetailScreen` check-in (`habit_detail_checkin_test.dart`), ordering & `HabitsState` (`habit_order_and_state_test.dart`), `MiniGrid` & `HabitRowCard` (`mini_grid_and_habit_row_card_test.dart`), `StreakCalculator` (`streak_calculator_test.dart`) |
| `test/features/focus/` | `FocusListCard` (`focus_list_card_test.dart`), `FocusCubit` & focus flow (`focus_test.dart`) |
| `test/features/goals/` | `GoalsScreen` & folder CRUD (`goals_tab_test.dart`), `GoalsCubit` & parser (`goals_test.dart`) |
| `test/features/progress/` | `ProgressAggregator` (`progress_aggregator_test.dart`), `ProgressScreen` (`progress_tab_test.dart`) |
| `test/features/settings/` | Day timing (`day_settings_test.dart`), notifications (`notification_settings_test.dart`), onboarding persistence (`onboarding_persistence_test.dart`), theme mode (`theme_mode_test.dart`) |
| `test/services/` | `AppBlocObserver`, UID-to-email migrator, `Collections` & seams, Crashlytics resilience, `Fault` mapping, Firebase optimization, local notifications |
| `test/shared/widgets/` | `AppAnimatedCheckmark`, `AnimatedReorderList`, `AppAnimatedText`, `AppActivityHeatmap` |

---

## 5. Pre-PR Verification Checklist
1. `flutter analyze --no-pub` reports **0 issues**.
2. `flutter test --no-pub` passes all suites with zero skipped/relaxed assertions.
3. No production `Scaffold(` calls remain inside `lib/features/` (only `Screen` inside `lib/shared/widgets/core/screen/screen.dart`).
4. Zero barrel files (`export '...'`) under `lib/`.
5. Any shared model/schema/token change includes a corresponding entry in [SYNC_QUEUE.md](../../SYNC_QUEUE.md).
