# Flutter Architecture — Unbroken Mobile

> For configs & design tokens, see **[docs/conventions/CONFIGS.md](../conventions/CONFIGS.md)**.
> For state management rules, see **[docs/conventions/STATE_MANAGEMENT.md](../conventions/STATE_MANAGEMENT.md)**.
> For screen wiring and part files, see **[docs/screens/STRUCTURE.md](../screens/STRUCTURE.md)**.

---

## 🏛️ Guiding Architectural Principles

1. **Clear Separation of Concerns**: Presentation (`views/<screen>/`) → Screen Controller (`_ScreenState` in `_state.dart`) → Business Logic (`Cubit`) → Repository Facade (`*Repo.ins`) → Data Provider (`_*Provider`).
2. **Strict Unidirectional Data Flow**: Views never touch repositories or Firebase directly.
3. **Pragmatic Feature-First Tiering**:
   - **Tier A (Core Domain Features — `auth`, `habits`, `focus`, `goals`, `progress`, `home`, `onboarding`, `splash`)**: Separate `views/<screen>/` directories with `_state.dart`, `widgets/` part files, `listeners/`, `static/`, `viewmodel/`, `repositories/`, `models/` (Freezed), and pure `domain/` calculators.
   - **Tier B (Support & Utility Features — `connectivity`, `settings`)**: Compact data layer when logic is concise, Riverpod notifiers for infrastructure overlays, Cubits for persisted preferences.
4. **Pure Screen Composition**: `<screen>.dart` only declares imports/parts, registers `ChangeNotifierProvider<_ScreenState>`, and composes `_Body`.
5. **Direct Source Imports (Zero Barrel Files)** & **Canonical Modern Code (Zero Backward Compatibility)**.

---

## 🗺️ Directory Map

```
lib/
├── features/
│   ├── core/
│   │   ├── auth/            # Google auth, AuthCubit, AuthRepo, LoginScreen
│   │   ├── focus/           # Daily Focus 3, FocusCubit, FocusRepo, shared FocusListCard
│   │   ├── goals/           # Horizons & goals, GoalsScreen, GoalHorizonDetailScreen
│   │   ├── habits/          # Habits & check-ins, HabitDetailScreen, HabitFormScreen
│   │   ├── home/            # HomeScreen shell, TodayScreen, TodaySummaryCalculator
│   │   ├── onboarding/      # OnboardingScreen (4-slide setup)
│   │   ├── progress/        # ProgressScreen, ProgressAggregator
│   │   └── splash/          # SplashScreen + warmup _ScreenState
│   └── support/
│       ├── connectivity/    # Riverpod NetworkConnectivityNotifier + overlay
│       └── settings/        # SettingsScreen, SettingsCubit, DaySettings
├── shared/widgets/          # App-wide design system ('App' prefix, zero domain logic)
├── services/                # Fault, Firebase, Cache, Connectivity, HTTP, Logging, Notifications
├── configs/                 # Space, AppTheme, AppText, AppProps, BlocState, extensions
├── core/                    # AppCoreBinding, bootstrap, env, SignOutCleanupRegistry
├── router/                  # AppRoutes & onGenerateRoutes
└── app.dart                 # MainMobileApp
```

---

## 🔄 Strict Unidirectional Data Flow

```
1. UI Presentation (views/<screen>/widgets/_*.dart)
     │ dispatches interaction
     ▼
2. Screen Controller (_ScreenState in views/<screen>/_state.dart)
     │ validates / formats UI input & calls Cubit
     ▼
3. Business Logic (<Feature>Cubit in viewmodel/cubit.dart)
     │ emits toLoading(), calls <Feature>Repo.ins
     ▼
4. Repository Facade (<feature>_repo.dart) — Map-only boundary (ADR-013)
     │ delegates to _<Feature>Provider (throws typed Fault)
     ▼
5. Cubit Resolution
     │ parses Map via Model.fromJson(raw), emits toSuccess / toFailed
     ▼
6. UI Listeners & Builders (listeners/_*_listener.dart & widgets/_*.dart)
```

---

## 📦 Repository Pattern & Test Seam

Every repository exposes a singleton `.ins` and a `@visibleForTesting` `.test()` constructor + `ins=` setter:

```dart
class GoalsRepo {
  static GoalsRepo _instance = GoalsRepo._();
  GoalsRepo._();
  factory GoalsRepo() => _instance;

  @visibleForTesting
  GoalsRepo.test();

  static GoalsRepo get ins => _instance;

  @visibleForTesting
  static set ins(GoalsRepo repo) => _instance = repo;
  ...
}
```

Unit and widget tests subclass `GoalsRepo` via `super.test()` or inject a fake into `GoalsCubit(repo: fakeRepo)` without touching Firebase.

---

## 🧱 The 3-Tier Widget Scope System

```
Tier 3: App-Wide Design System (lib/shared/widgets/)
        - Domain-agnostic, prefixed with 'App' (AppButton, AppShimmer, AppActivityHeatmap)
  ▲
Tier 2: Feature-Level Shared Widgets (lib/features/<core|support>/<feat>/widgets/)
        - Public classes reused across 2+ screens or targeted directly in widget tests
  ▲
Tier 1: Screen-Private Widgets (lib/features/<core|support>/<feat>/views/<scr>/widgets/_*.dart)
        - Private classes with `part of '../<screen>.dart';`
```
