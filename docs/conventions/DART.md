# Dart Code Conventions — Unbroken Mobile

Follow these rules for every file you touch.

---

## Widgets

### Private Widget Classes — Always, No Exceptions

Never return a widget from a function. Always create a private class:

```dart
// WRONG
Widget _buildHeader() => Text('Hello');

// CORRECT
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Text('Hello');
}
```

### File Organization

Split large screens into subwidget `part` files within the feature view:

```
lib/features/core/<feature>/views/<screen>/
  <screen>.dart          — composes layout; connects _ScreenState + listeners
  _state.dart            — _ScreenState extends ChangeNotifier
  listeners/
    _<action>_listener.dart
  static/
    _form_keys.dart      — form field keys & presets
  widgets/
    _<section>.dart      — private widget classes (part of '../<screen>.dart')
```

### Widget Extraction Threshold & The 3-Tier Hierarchy

The "always a private class" rule governs HOW to extract, not WHEN. Don't extract trivial one-line rows/containers that aren't worth extracting.

Extract a widget according to the **3-Tier Hierarchy**:

1. **Tier 1 — Screen-Private Widget** (`views/<screen>/widgets/_<name>.dart`):
   - Extract if subtree has **≥5 child widgets**, OR
   - Subtree is **≥30 lines** of build code, OR
   - Represents a distinct logical section, tab, or modal sheet belonging to one screen.
   - Defined as a private class with `part of '../<screen>.dart';`.

2. **Tier 2 — Feature-Level Shared Widget** (`features/<core|support>/<feature>/widgets/<name>.dart`):
   - When a widget is reused across **≥2 screens within the same feature** (or exported across features/tests), and depends on domain models (e.g., `FlameHero`, `FocusListCard`, `HabitRowCard`, `GoalTile`).
   - Defined as a public class with its own standalone file and imports (not a part file).

3. **Tier 3 — App-Wide Design System Widget** (`lib/shared/widgets/<category>/`):
   - When a widget is generic across the entire application and has **zero domain knowledge** (knows nothing about `Habit`, `DailyFocus`, or `Goal`).
   - Must use the **`App` prefix** (`AppButton`, `AppBadge`, `AppShimmer`, `AppActivityHeatmap`, `AppEmptyState`, `AppModalBase`).

---

## Motion, Shimmer & Animation Invariants

1. **Skeleton Loading First (`AppShimmer`)**:
   - Every asynchronous loading screen or tab must render an `AppShimmer` skeleton approximating the destination content (`_TodayShimmer`, `_GoalsShimmer`, `_ProgressShimmer`).
   - Do not display blank screens or solitary spinner wheels for primary screen loading.

2. **Decent & Tasteful Motion**:
   - Keep motion purposeful (guiding focus, spatial continuity, feedback).
   - Keep displacement offsets small (10–20px); avoid jarring bounces.
   - Never stack multiple competing animations on the same widget.

3. **Duration Tokens from `AppProps`**:
   - Zero raw milliseconds in standard UI transitions. Always use:
     - `AppProps.quick` (100ms) — micro-interactions, selection changes.
     - `AppProps.fast` (200ms) — icons, badge toggles, expand/collapse trays.
     - `AppProps.medium` (300ms) — state transitions, card cascades.
     - `AppProps.normal` (500ms) — modal dialogues and sheet entrances.

4. **Smooth State Transitions (`AnimatedSwitcher`)**:
   - Wrap transitions between `AppShimmer` skeletons and loaded content in `AnimatedSwitcher(duration: AppProps.medium)` with distinct `ValueKey`s.

5. **Fluent Animation Extensions**:
   - Prefer fluent chained extensions (`.withBottomAnimation()`, `.withEntranceFader()`, `.withScaleAnimation()`, `.withRippleEffect()`, `.withShimmer()`, `.withLinearProgress()`, `.withAnimatedOpacity()`, `.withAnimatedSize()`) over deeply nested widget wrappers.

---

## File Size Limits

| File type | Max lines | Action if exceeded |
|---|---|---|
| UI / screen / widget files | 150–250 | Split into `part` files or extract private widget classes |
| Functions / methods | 30–50 | Refactor into smaller helpers or private methods |

---

## Dart Style

### Always Use
- **Trailing commas**: Always include trailing commas for auto-formatting.
- **`const`**: Use `const` wherever possible.
- **Arrow syntax**: For simple single-expression getters/methods.
- **Getters**: Prefer getters over zero-arg `getFoo()` methods.
- **Dot Shorthands**: Use leading-dot shorthand (`.primary`, `.medium`, `.disabled`, `.def`, `.large`, `.max`) when enum type is inferred from context:

| Enum | Values |
|---|---|
| `AppButtonStyle` | `.primary`, `.secondary`, `.creamy`, `.error`, `.warning` |
| `AppButtonSize` | `.small`, `.medium`, `.large` |
| `AppButtonState` | `.def`, `.disabled`, `.pressed` |
| `AppButtonRadius` | `.normal`, `.round` |
| `AppFormState` | `.def`, `.focused`, `.disabled` |
| `BlocAction` | `.def`, `.init`, `.preparing`, `.loading`, `.success`, `.failed`, `.cancelled` |

### Never Use
- `color.withOpacity(0.5)` — deprecated. Always use `color.withValues(alpha: 0.5)`.
- Raw `EdgeInsets.*` (other than `EdgeInsets.zero`) or raw `SizedBox(height:/width:)` spacing gaps in feature UI — use `Space.*` (`Space.h.t20`, `Space.sym(h, v)`, `Space.x.t08`, `Space.yf(2)`, `Space.xf(3)`).
- Raw `TextStyle(fontFamily: ...)` in feature UI — use `AppText.*` with `.cl(...)` / `.copyWith(...)`.
- Helper functions returning `Widget` (`Widget _buildFoo()`).

---

## Imports & Modularity: Zero Barrel Files

Unbroken Mobile strictly prohibits **barrel files** (`index.dart`, `models.dart`, `<feature>.dart` re-exporting internal files with `export '...'`).

1. **Direct Imports Only**: Every file must import only the exact file declaring the symbols it requires.
2. **No Aggregator Files**: Never create `index.dart` or `<folder>.dart` files whose sole purpose is re-exporting.
3. **No Re-exporting External Packages**.

```dart
// WRONG — importing via a barrel file
import 'package:unbroken_mobile/features/core/goals/models/models.dart';

// CORRECT — importing directly from the source file
import 'package:unbroken_mobile/features/core/goals/models/goal_folder.dart';
```

---

## Code Evolution: Zero Backward Compatibility

Unbroken Mobile does not maintain **backward compatibility layers**, legacy wrappers, `@deprecated` shims, or compatibility aliases.

1. **Atomic Upgrades**: Update all call sites directly and delete obsolete code immediately.
2. **Canonical Modern APIs**: Always use canonical Flutter/Dart APIs (`withValues(alpha:)`, dot shorthands, switch expressions).
3. **Clean Schemas**: Keep models and parsers aligned with `docs/architecture/FIRESTORE_CONTRACT.md`.

---

## Logging & Errors

- Never use `print()`. Use `.appLog()` from `lib/services/logging/app_log.dart`.
- Always catch and convert external SDK exceptions to typed `Fault` subclasses (`lib/services/fault/faults.dart`).
- Never hardcode Firestore collection names — use `Collections.*` from `lib/services/firebase/collections.dart`.
- Always call `App.init(context)` at the top of every widget's `build()` method.

---

## Iteration & Lists

- Prefer `.map()` / collection expressions over imperative widget-building helper functions.
- Use `ListView.builder` / `ListView.separated` for dynamic or long lists.
- All BLoC/Cubit states must extend `Equatable` with a complete `props` list and provide a `.def()` named constructor.

---

## Pre-Completion Checklist

Before marking any task done:

- [ ] `flutter analyze --no-pub` passes — zero errors or warnings
- [ ] `flutter test --no-pub` passes — zero regressions
- [ ] No functions returning widgets (private widget classes only)
- [ ] Screen ephemeral state lives in `_state.dart`, never ad-hoc `StatefulWidget` screens/tabs
- [ ] No `print()` statements — use `.appLog()`
- [ ] No hardcoded Firestore collections — use `Collections.*`
- [ ] No raw `EdgeInsets` / `SizedBox` gaps / hex colors / raw durations in feature widgets (use `Space.*`, `AppTheme.c.*`, `AppText.*`, `AppProps.*`)
- [ ] `color.withValues(alpha:)` instead of `withOpacity()`
- [ ] Enum parameters use dot shorthands (`.primary`, `.medium`)
- [ ] All BLoC states have complete `props` lists and `.def()` constructors
- [ ] `App.init(context)` is called at the top of every `build()` method
- [ ] Loading states use `AppShimmer` skeletons + `AnimatedSwitcher(duration: AppProps.medium)`
- [ ] Zero barrel files (`export '...'`) and zero backward compatibility shims
