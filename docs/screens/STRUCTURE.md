# Screen Structure — Unbroken Mobile

> Never create screen files manually. Always use `hygen screen new` to generate the scaffold, then fill in the logic. See `docs/tooling/HYGEN.md` for exact commands.

---

## Choosing the Right Structure

```
Does the screen have ephemeral UI state (text input, forms, focus nodes, tab/page controllers, local filters)?
  YES → Include _state.dart (_ScreenState extends ChangeNotifier)
  NO  → Omit _state.dart (dispatch directly to FeatureCubit.c(context) from widgets)

Does the screen have text input / form fields?
  YES → With Forms (add static/_form_keys.dart, optional static/_form_data.dart)
  NO  → Without Forms

Does the screen need full-screen loading overlay, toast alerts, or cubit side effects?
  YES → Add listeners/ (part files: _<action>_listener.dart)

Is the screen small (< 100–120 lines) with only 1–2 private subwidgets?
  YES → Keep private classes directly in <screen_name>.dart (prevents file sprawl)
  NO  → Decompose subwidgets into widgets/_<widget>.dart
```

---

## Standard Screen Directory & Multi-Screen Features

A feature module (`lib/features/core/<feature_name>/` or `lib/features/support/<feature_name>/`) can contain **multiple screens** (e.g., list/hub view, detail view, creation form):

```
lib/features/core/<feature_name>/
├── views/
│   ├── <screen_name_1>/        # e.g., detail
│   │   ├── <screen_name_1>.dart # Entry: imports, part declarations, pure composition
│   │   ├── _state.dart          # _ScreenState extends ChangeNotifier (ephemeral UI state)
│   │   ├── static/              # (only if form screen: _form_keys.dart, _form_data.dart)
│   │   ├── listeners/           # (only if cubit side-effects needed: _<action>_listener.dart)
│   │   └── widgets/             # Private widget classes (part files: _header.dart, _card.dart)
│   │
│   └── <screen_name_2>/        # e.g., form
│       ├── <screen_name_2>.dart
│       ├── _state.dart
│       ├── static/
│       └── widgets/
│
└── widgets/                     # ⭐️ FEATURE-SHARED WIDGETS (reused across 2+ screens or tests)
    └── <feature>_card.dart      # Public class with own imports (not a part file)
```

All files inside `<screen_name>/widgets/` are `part of '../<screen_name>.dart'`.
Widgets placed in `<feature_name>/widgets/` are **feature-level shared widgets** (public classes, standalone imports).

---

## 🛑 Invariant: Pure Screen Composition

The main screen file (`<screen_name>.dart`) is strictly a **layout composition coordinator**. It contains:
- Library imports and `part` file declarations (`_state.dart`, `static/`, `listeners/`, `widgets/`).
- The root `StatelessWidget` (wrapping with `ChangeNotifierProvider<_ScreenState>` when `_ScreenState` is used).
- The `_Body` `StatelessWidget`, which arranges high-level child widgets (`_Header`, `_ContentCard`, `_Footer`, etc.).

**Strict Rules:**
1. **No Deep Inlined Widget Trees:** Do not nest dozens of rows, columns, containers, or buttons in `<screen_name>.dart`.
2. **Private Classes Only:** Never return widgets from helper functions (`Widget _buildHeader() => ...` is forbidden). Always create a private class (`class _Header extends StatelessWidget`).
3. **Pragmatic Extraction:** For complex or multi-section screens, extract subwidgets into `widgets/_<widget_name>.dart`. Keep each part file focused and under ~200 lines.
4. **No Direct Business Logic:** The screen never calls Firebase, repos, or external APIs directly. User actions are delegated to `_ScreenState.s(context)` (if forms/ephemeral state) or directly to `DomainCubit.c(context)`.
5. **Single `Screen` / No Nested `Scaffold`:** Use `Screen` from `lib/shared/widgets/core/screen/screen.dart` — never nest a raw `Scaffold` inside `Screen`. For embedded tab screens inside `HomeScreen`, use `Screen(scaffoldBackgroundColor: Colors.transparent, ...)`.

---

## 1. Without Forms

```dart
// lib/features/core/goals/views/goals/goals.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part '_state.dart';
part 'widgets/_goals_header.dart';
part 'widgets/_goals_shimmer.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (ctx) => _ScreenState(ctx),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return const Screen(
      scaffoldBackgroundColor: Colors.transparent,
      child: SafeArea(
        child: Column(
          children: [
            _GoalsHeader(...),
          ],
        ),
      ),
    );
  }
}
```

```dart
// lib/features/core/goals/views/goals/_state.dart
part of 'goals.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  bool _showCompleted = false;
  bool get showCompleted => _showCompleted;

  void toggleShowCompleted() {
    _showCompleted = !_showCompleted;
    notifyListeners();
  }
}
```

---

## 2. With Forms

```dart
// habit form screen
part '_state.dart';
part 'static/_form_keys.dart';
part 'widgets/_form_header.dart';
part 'widgets/_preview_tile.dart';

class HabitFormScreen extends StatelessWidget {
  final Habit? habit;
  const HabitFormScreen({super.key, this.habit});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(habit: habit),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);

    return Screen(
      keyboardHandler: true, // always true on form screens
      child: SafeArea(child: /* fields using _FormKeys.* */),
    );
  }
}
```

```dart
// static/_form_keys.dart
part of '../form.dart';

class _FormKeys {
  static const name = 'name';
}
```

```dart
// _state.dart (form screen)
part of 'form.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final nameController = TextEditingController();

  void submit(BuildContext context) {
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    context.dismissKeyboard();
    // HabitsCubit.c(context).createHabit(name: name, ...);
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }
}
```

---

## 3. Listeners and Consumers

### BlocListener (Side effects, routing, snackbars)

```dart
// lib/features/core/auth/views/login/listeners/_login_listener.dart
part of '../login.dart';

class _LoginListener extends StatelessWidget {
  const _LoginListener();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (prev, curr) =>
          prev.login.action != curr.login.action || prev.user != curr.user,
      listener: (context, state) async {
        if (state.login.isSuccess && state.user != null) {
          AppRoutes.home.pushReplace(context);
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}
```

Attach in the main screen file via `belowBuilders` (for side-effect-only listeners) or `overlayBuilders` (when rendering an overlay on top):

```dart
part 'listeners/_login_listener.dart';

// In _Body.build:
Screen(
  belowBuilders: const [_LoginListener()],
  ...
)
```

---

## 4. Private Widgets & Screen Decomposition

```bash
hygen screen _widget my_screen --feature my_feature --widgets "header,body"
```

Rules:
- All screen-specific subwidgets are **private** (`class _Header extends StatelessWidget`).
- Never extract to function widgets (`Widget _buildHeader()`) — always named classes.
- Use `part of '../<screen_name>.dart';` inside `widgets/_*.dart` and `listeners/_*.dart`.
- **Complex Screen Decomposition:** Multi-tab shells (`HomeScreen`) compose independent feature screens (`TodayScreen`, `GoalsScreen`, `ProgressScreen`, `SettingsScreen`) inside an `IndexedStack` — never dump tab subtrees into one monolithic feature directory.

---

## Screen Widget API

All screens use `Screen` (not raw `Scaffold`) from `lib/shared/widgets/core/screen/screen.dart`:

```dart
Screen(
  formKey: screenState.formKey,               // pass for FormBuilder screens
  initialFormValue: _FormData.initialValues(),
  keyboardHandler: true,                      // true on ALL form screens
  overlayBuilders: const [...],               // above content stack
  belowBuilders: const [                      // behind content stack (listeners)
    _LoginListener(),
  ],
  scaffoldBackgroundColor: Colors.transparent, // when hosted inside gradient container
  appBar: /* optional PreferredSizeWidget */,
  bottomNavigationBar: /* optional */,
  floatingActionButton: /* optional */,
  child: /* your screen body */,
)
```

---

## Adding a Screen to the Router

1. **Add route constant** in `lib/router/routes.dart`:
```dart
static const myScreen = '/my-screen';
```

2. **Register route** in `lib/router/router.dart`:
```dart
// Static route (simple push)
AppRoutes.myScreen: (_) => const MyScreen(),

// Or FadeRoute / SlideUpRoute inside onGenerateRoutes
case AppRoutes.myScreen:
  return SlideUpRoute(child: const MyScreen(), settings: settings);
```

3. **Register cubit** (if new) in `lib/app.dart` under `// bloc-initiate-start` / `// bloc-initiate-end`.

---

## Common Pitfalls

| Mistake | Fix |
|---|---|
| Creating files manually | Always use `hygen screen new` |
| Using `StatefulWidget` for screen ephemeral state | Move controllers, page indexes, and filter state to `_state.dart` |
| Inline field name strings (`'email'`) | Move to `static/_form_keys.dart` |
| Firebase/HTTP in `_ScreenState` | Move to a Cubit + Repository |
| Missing `keyboardHandler: true` on form screens | Always set it on form screens |
| Using raw `Scaffold` inside `Screen` | Use `Screen` directly (supports `bottomNavigationBar`) |
| Single-use widgets dumped into `<feature>/widgets/` | Put screen-private widgets under `views/<screen>/widgets/_*.dart` |
| Not calling `App.init(context)` at top of `build` | Always call it first |
| Using or creating barrel files for imports | Always import the concrete source file directly |
| Writing backward compatibility shims or `@deprecated` wrappers | Migrate call sites directly and keep code canonical |
