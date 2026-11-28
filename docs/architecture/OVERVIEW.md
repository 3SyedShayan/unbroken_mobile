# Unbroken Mobile — System Overview

Unbroken Mobile is a cross-platform daily habit, Today's 3 focus tasks, and time-horizon goals companion app built with Flutter (iOS + Android). It shares a unified Cloud Firestore data contract and `SYNC_QUEUE.md` with the macOS Swift client (`unbroken`).

---

## System Map

```
┌────────────────────────────────────────────────────────┐
│  Flutter Mobile App (iOS + Android)                    │
│  lib/ — Views, _ScreenState, Cubits, Repos, Services   │
└──────────────────────────┬─────────────────────────────┘
                           │ Firebase SDKs + Local Prefs
┌──────────────────────────▼─────────────────────────────┐
│  Firebase & Local Persistence                          │
│  Auth (Google) · Cloud Firestore (offline LRU cache)   │
│  App Check · Crashlytics · Local Notifications         │
└────────────────────────────────────────────────────────┘
```

---

## Project Structure

```
unbroken_mobile/
├── lib/
│   ├── features/
│   │   ├── core/<feat>/     # auth, focus, goals, habits, home, onboarding, progress, splash
│   │   └── support/<feat>/  # connectivity, settings
│   ├── shared/
│   │   └── widgets/         # Reusable UI system (core, design, forms, feedback, headless, animations)
│   ├── services/            # Infrastructure (fault, firebase, cache, connectivity, http, logging, notifications)
│   ├── core/                # AppCoreBinding, bootstrap, app_env, SignOutCleanupRegistry
│   ├── configs/             # Design tokens, theme, typography, Space, BlocState
│   ├── router/              # AppRoutes + onGenerateRoutes (FadeRoute, SlideUpRoute)
│   └── app.dart             # MainMobileApp (MultiProvider + lifecycle observer + MaterialApp)
├── _templates/              # Hygen code generators (screen, cubit, provider)
├── docs/                    # Documentation Context Harness
├── SYNC_QUEUE.md            # Cross-platform sync queue (symlinked with macOS repo)
└── AGENTS.md                # Antigravity Agent Context Harness instructions
```

---

## Startup Sequence (`lib/core/bootstrap/bootstrap.dart`)

1. `WidgetsFlutterBinding.ensureInitialized()`
2. Attach `Bloc.observer = AppBlocObserver()`
3. Initialize `Env` (`AppFlavor.dev` / `AppFlavor.prod`)
4. Initialize Firebase, `FirebaseAppCheck`, Firestore (`persistenceEnabled: true`, `cacheSizeBytes: FirebaseConfig.maxCacheSizeBytes`), and `EnhancedCrashlytics.ins.init()`
5. Register `CacheService.ins.clearAll()` with `SignOutCleanupRegistry.ins.registerPostSignOut`
6. Initialize `AppText.init()` and `LocalNotificationService.ins.init()`
7. Lock portrait orientation and run `ProviderScope(child: MainMobileApp())`
8. `SplashScreen` warms up `HabitsCubit`, `FocusCubit`, `SettingsCubit` and routes to `/home`, `/onboarding`, or `/login`.

---

## Hard Architectural Rules

- Views NEVER execute raw Firebase or HTTP calls directly — they delegate to `_ScreenState` and Cubits.
- Main screen files (`<screen>.dart`) strictly compose subwidgets and register `_ScreenState` / listeners.
- Cubits NEVER import UI widgets or call Firestore SDKs directly — they call `FeatureRepo.ins`.
- All external exceptions are caught in repositories/data providers and thrown as typed `Fault` subclasses.
- Always use `Collections.*` from `lib/services/firebase/collections.dart`.
- Always use `.appLog()` instead of `print()`.
- **Zero barrel files** (`export '...'` aggregators) and **zero backward compatibility shims**.
