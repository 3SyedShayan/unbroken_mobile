# Screens & User Flows — Unbroken Mobile

## All Screens

| Screen | Feature Path | Purpose |
|---|---|---|
| `SplashScreen` | `lib/features/core/splash/views/splash/splash.dart` | App bootstrap, auth check, stream warmup, launch routing |
| `LoginScreen` | `lib/features/core/auth/views/login/login.dart` | Google Sign-In + `_LoginListener` post-auth routing |
| `OnboardingScreen` | `lib/features/core/onboarding/views/onboarding/onboarding.dart` | 4-slide first-run flow (welcome, starter habit, rules, reminders) |
| `HomeScreen` | `lib/features/core/home/views/home/home.dart` | Thin 4-tab shell (`IndexedStack` + lazy tab mounting + `_BottomNavBar`) |
| `TodayScreen` | `lib/features/core/home/views/today/today.dart` | Tab 0: Clean date/greeting header + Settings, slim single-bar progress summary (tappable work time), Today's Tasks (`FocusListCard` with all active tasks, collapsible `Completed (N)`, inline `Up next` highlight, 1-tap `Start doing`, `Plan`, `Pull`, unified `TaskDetailSheet`), daily habit check-ins (single `+ Habit` header, icon reorder), contextual bottom `End Day` footer card |
| `TasksScreen` | `lib/features/core/tasks/views/tasks/tasks.dart` | Tab 1: Header with Filter sheet button, single-line expandable quick-add bar (reveals date/duration/category chips on focus), 4 clear buckets (slim `Today` summary card jumping to Tab 0, `Needs Attention` with `Move all to Today`, `Upcoming`, `Someday`) + collapsible `Completed (N)`, calm 2-line `UpcomingTaskTile` rows, unified `TaskDetailSheet` |
| `DayPlanScreen` | `lib/features/core/tasks/views/day_plan/day_plan.dart` | Pushed from `TodayScreen` (`Plan` pill, `Up Next` strip, or Work Time sheet; route `/day-plan`): 24-hour logical day timeline with unscheduled task tray, 1-tap `Auto-fill`, and optional start notifications |
| `GoalsScreen` | `lib/features/core/goals/views/goals/goals.dart` | Tab 2: Vertical horizon list (`This Week`, `This Month`, custom horizons), collapsible `Completed` dropdown, quick-create Goal & Custom Horizon |
| `GoalHorizonDetailScreen` | `lib/features/core/goals/views/horizon_detail/horizon_detail.dart` | Pushed from `GoalsScreen` (`/goals/horizon`): quick-add bar, Goal Category filter pills, `GoalTile` cards with expandable linked Tasks, push to Today, collapsible `Completed` |
| `ProgressScreen` | `lib/features/core/progress/views/progress/progress.dart` | Tab 3: 1W/1M/3M/6M trend line graph, slim 1-row `GoalsProgressStrip` (when goals exist), activity strip/heatmaps, per-habit progress cards |
| `SettingsScreen` | `lib/features/support/settings/views/settings/settings.dart` | Pushed from Today header (`/settings`): Account sync badge, theme mode, day timing, reminders, preferences |
| `HabitDetailScreen` | `lib/features/core/habits/views/detail/detail.dart` | Streak hero, stats, 7-day ring, 18-week & month backfill heatmaps |
| `HabitFormScreen` | `lib/features/core/habits/views/form/form.dart` | Create / edit / delete habit (emoji & palette picker) |

---

## Core User Flows

### 1. Cold Boot & Session Restore (`SplashScreen`)
```
splash ─┬─ authenticated & hasOnboarded == true  → /home
        ├─ authenticated & hasOnboarded == false → /onboarding
        └─ unauthenticated                       → /login
```
`SplashScreen` (`_ScreenState`) starts `HabitsCubit`, `FocusCubit`, `TasksCubit`, and `SettingsCubit` observation concurrently with the 1.2s splash delay (`SettingsCubit.startObserving` capped at 2s timeout for offline cold start).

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
  ├── Tab 0: TodayScreen     (/settings, /day-plan, /habits/detail, /habits/form, EndDaySheet, PullTaskSheet)
  ├── Tab 1: TasksScreen     (lazily mounted on first tap; upcoming tasks & reminders)
  ├── Tab 2: GoalsScreen     (lazily mounted on first tap; /goals/horizon)
  └── Tab 3: ProgressScreen  (lazily mounted on first tap; expands history windows)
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

### Form Screens (`HabitFormScreen`)
```
<screen>/
├── <screen>.dart         # Screen(keyboardHandler: true, ...)
├── _state.dart           # TextEditingControllers, field state, submit/confirmDelete
├── static/
│   └── _form_keys.dart   # Field key constants + presets
└── widgets/
    └── _*.dart           # Private part-file sections
```

### Stateful View / Tab Screens (`HomeScreen`, `TodayScreen`, `TasksScreen`, `GoalsScreen`, `ProgressScreen`, `SettingsScreen`, `OnboardingScreen`, `HabitDetailScreen`)
```
<screen>/
├── <screen>.dart         # ChangeNotifierProvider<_ScreenState> + _Body
├── _state.dart           # Ephemeral UI state, post-frame init, modal/route triggers
├── listeners/            # (optional) BlocListener / BlocConsumer part files
└── widgets/
    └── _*.dart           # Private part-file sections
```
