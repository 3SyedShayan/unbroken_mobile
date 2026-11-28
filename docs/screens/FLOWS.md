# Screens & User Flows — Unbroken Mobile

## All Screens

| Screen | Feature Path | Purpose |
|---|---|---|
| `SplashScreen` | `lib/features/core/splash/views/splash/splash.dart` | App bootstrap, auth check, stream warmup, launch routing |
| `LoginScreen` | `lib/features/core/auth/views/login/login.dart` | Google Sign-In + `_LoginListener` post-auth routing |
| `OnboardingScreen` | `lib/features/core/onboarding/views/onboarding/onboarding.dart` | 4-slide first-run flow (welcome, starter habit, rules, reminders) |
| `HomeScreen` | `lib/features/core/home/views/home/home.dart` | Thin 4-tab shell (`IndexedStack` + lazy tab mounting + `_BottomNavBar`) |
| `TodayScreen` | `lib/features/core/home/views/today/today.dart` | Tab 0: Today's momentum hero, Focus 3 tasks, habit check-ins, End Day Early |
| `GoalsScreen` | `lib/features/core/goals/views/goals/goals.dart` | Tab 1: Goal folders carousel, quick-add goals, push to Today, archive |
| `ProgressScreen` | `lib/features/core/progress/views/progress/progress.dart` | Tab 2: 1M/3M/6M heatmaps, momentum stats, per-habit progress cards |
| `SettingsScreen` | `lib/features/support/settings/views/settings/settings.dart` | Tab 3: Account sync badge, theme mode, day timing, reminders, preferences |
| `HabitDetailScreen` | `lib/features/core/habits/views/detail/detail.dart` | Streak hero, stats, 7-day ring, 18-week & month backfill heatmaps |
| `HabitFormScreen` | `lib/features/core/habits/views/form/form.dart` | Create / edit / delete habit (emoji & palette picker) |
| `FolderFormScreen` | `lib/features/core/goals/views/folder_form/folder_form.dart` | Create / edit / archive / delete goal folder (cadence, emoji, color) |

---

## Core User Flows

### 1. Cold Boot & Session Restore (`SplashScreen`)
```
splash ─┬─ authenticated & hasOnboarded == true  → /home
        ├─ authenticated & hasOnboarded == false → /onboarding
        └─ unauthenticated                       → /login
```
`SplashScreen` (`_ScreenState`) starts `HabitsCubit`, `FocusCubit`, and `SettingsCubit` observation concurrently with the 1.2s splash delay (`SettingsCubit.startObserving` capped at 2s timeout for offline cold start).

### 2. Google Sign-In (`LoginScreen`)
```
login → AuthCubit.signInWithGoogle() → _LoginListener ─┬─ !hasOnboarded → /onboarding
                                                       └─ hasOnboarded  → /home
```

### 3. First-Run Onboarding (`OnboardingScreen`)
```
Slide 0 (Welcome) → Slide 1 (Pick starter habit or push /habits/form)
                  → Slide 2 (How streaks work + 3 AM mercy)
                  → Slide 3 (Enable/skip 8 PM reminders) → /home
```

### 4. Main App Shell (`HomeScreen`)
```
HomeScreen (IndexedStack + lazy _visitedTabs)
  ├── Tab 0: TodayScreen     (/habits/detail, /habits/form, EndDaySheet, PullGoalSheet)
  ├── Tab 1: GoalsScreen     (lazily mounted on first tap; /goals/folder/form)
  ├── Tab 2: ProgressScreen  (lazily mounted on first tap; expands history windows)
  └── Tab 3: SettingsScreen  (lazily mounted on first tap; Sign Out → /login)
```

---

## Listeners — Siblings Inside `Screen`, Never Wrappers

`BlocConsumer` / `BlocListener` widgets live in `listeners/_<action>_listener.dart` `part` files and are attached via `Screen`:
- `belowBuilders:` — pure side-effect listeners (navigation, cubit window sync, snackbars) returning `const SizedBox.shrink()`.
- `overlayBuilders:` — listeners that render a loading overlay above content.

```dart
// WRONG
return BlocListener<AuthCubit, AuthState>(
  listener: ...,
  child: Screen(child: ...),
);

// CORRECT
return Screen(
  belowBuilders: const [_LoginListener()],
  child: ...,
);
```

---

## Screen File Requirements

### Form Screens (`HabitFormScreen`, `FolderFormScreen`)
```
<screen>/
├── <screen>.dart         # Screen(keyboardHandler: true, ...)
├── _state.dart           # TextEditingControllers, field state, submit/confirmDelete
├── static/
│   └── _form_keys.dart   # Field key constants + presets
└── widgets/
    └── _*.dart           # Private part-file sections
```

### Stateful View / Tab Screens (`HomeScreen`, `TodayScreen`, `GoalsScreen`, `ProgressScreen`, `SettingsScreen`, `OnboardingScreen`, `HabitDetailScreen`)
```
<screen>/
├── <screen>.dart         # ChangeNotifierProvider<_ScreenState> + _Body
├── _state.dart           # Ephemeral UI state, post-frame init, modal/route triggers
├── listeners/            # (optional) BlocListener / BlocConsumer part files
└── widgets/
    └── _*.dart           # Private part-file sections
```
