# Infrastructure Services & Telemetry — Unbroken Mobile

> Source of truth for app-wide infrastructure services living in `lib/services/` and `lib/core/`.

---

## 🧭 Services Directory Map

```
lib/
├── services/
│   ├── cache/
│   │   ├── cache_service.dart            # Persistent sync timestamps & Firestore cache clear
│   │   └── ttl_cache.dart                # Generic in-memory TTL cache
│   ├── connectivity/
│   │   ├── connectivity_service.dart     # Network reachability stream & active probes
│   │   └── connectivity_status.dart      # ConnectivityStatus enum
│   ├── fault/
│   │   └── faults.dart                   # Sealed Fault hierarchy (Firebase, HTTP, Exception, Unknown)
│   ├── firebase/
│   │   ├── collections.dart              # Centralized Firestore collection & canonical email doc ID builders
│   │   ├── firebase_config.dart          # Hot window days, cold cache TTL, max cache bytes
│   │   ├── firestore_write_helper.dart   # Retry/telemetry wrapper for Firestore writes
│   │   ├── history_window_helper.dart    # Bounded hot/cold month bucket math
│   │   ├── sync_status_tracker.dart      # Live FirestoreSyncStatus (connecting/synced/offline)
│   │   ├── cloud_uid_to_email_migrator.dart # Legacy UID -> canonical email doc migration
│   │   └── crash/
│   │       ├── crashlytics.dart          # EnhancedCrashlytics singleton
│   │       └── _exts.dart                # .flog(), .trackUserAction() extensions
│   ├── http/
│   │   ├── api.dart                      # BaseApi HTTP client
│   │   ├── urls.dart                     # Endpoint constants
│   │   ├── alice.dart                    # AppAlice network inspector
│   │   └── interceptors/                 # Alice & retry HTTP client wrappers
│   ├── logging/
│   │   ├── app_bloc_observer.dart        # Global Cubit/BLoC transition & error observer
│   │   ├── app_log.dart                  # .appLog() tagged console + Crashlytics logger
│   │   └── route_logger.dart             # NavigatorObserver recording route stack
│   └── notifications/
│       └── local_notification_service.dart # Morning/night daily reminders (flutter_local_notifications)
└── core/
    ├── bindings/app_core_binding.dart    # Root Provider registration (SnackbarService, etc.)
    ├── bootstrap/bootstrap.dart          # Startup initialization sequence
    ├── env/app_env.dart                  # AppFlavor (dev / prod)
    └── lifecycle/sign_out_cleanup_registry.dart # Ordered pre/post sign-out cleanup hooks
```

---

## 1. Universal Error Handling (`lib/services/fault/faults.dart`)

Views and Cubits never handle raw SDK exceptions directly. Providers catch external errors and emit typed `Fault` subtypes:

| Fault Subtype | Origin |
|---|---|
| `FirebaseAuthFault` | Firebase Auth (`fromFirebaseAuthException`) |
| `FirebaseFault` | Cloud Firestore (`fromFirebase`) |
| `HttpFault` | `package:http` (`fromResponse`, `fromClientException`) |
| `ExceptionFault` | `Exception` / `PlatformException` (extracts trimmed human-readable message) |
| `ErrorFault` | Dart `Error` |
| `UnknownFault` | Uncategorized fallback |

Use `Fault.fromObjectAndStackTrace(e, st)` as the catch-all fallback in Cubits when an unknown exception slips past a provider.

---

## 2. Firestore Collections Registry (`lib/services/firebase/collections.dart`)

**Rule: NEVER hardcode Firestore collection strings.** Always use `Collections.*`:
- `Collections.users` (`'users'`)
- `Collections.habits`, `Collections.entries`, `Collections.focus`, `Collections.goalFolders`, `Collections.goals`, `Collections.settings`
- `Collections.userDocumentId(email)` — normalizes authenticated email to lowercase trimmed canonical document ID (see [FIRESTORE_CONTRACT.md](FIRESTORE_CONTRACT.md)).
- Path helpers: `userDocPath`, `habitsCollectionPath`, `habitDocPath`, `entriesCollectionPath`, `entryDocPath`, `focusCollectionPath`, `focusDocPath`, `goalFoldersCollectionPath`, `goalFolderDocPath`, `goalsCollectionPath`, `goalDocPath`.

---

## 3. Crashlytics, Logging & BLoC Observation

- **`.appLog()`** (`lib/services/logging/app_log.dart`): Tagged, leveled console logging (`debug`, `info`, `warning`, `error`, `success`). Never use `print()`.
- **`RouteLogger`** (`lib/services/logging/route_logger.dart`): Attached to `MaterialApp.navigatorObservers`; tracks route pushes/pops for crash breadcrumbs.
- **`AppBlocObserver`** (`lib/services/logging/app_bloc_observer.dart`): Observes all Cubit errors globally and forwards uncaught failures to `EnhancedCrashlytics`.
- **`EnhancedCrashlytics`** (`lib/services/firebase/crash/crashlytics.dart`): Records non-fatal/fatal events and binds/clears `userId` on auth transitions; safe no-op when uninitialized in unit tests.

---

## 4. Sync Tracking, Write Helper & Sign-Out Cleanup

- **`SyncStatusTracker.ins`**: Tracks Firestore snapshot metadata (`hasPendingWrites`, `isFromCache`) and connection errors to drive the Settings account sync indicator (`Connecting…`, `Synced to cloud`, `Offline (local cache)`).
- **`FirestoreWriteHelper`**: Standardizes Firestore writes with consistent logging and error mapping.
- **`SignOutCleanupRegistry.ins`**: Two-phase cleanup on sign-out:
  1. **Pre-sign-out**: Cubits flush pending debounced writes (e.g., `FocusCubit`), cancel Firestore listeners, and emit `.def()` states.
  2. **Post-sign-out**: `CacheService.ins.clearAll()` purges local sync metadata and Firestore persistence after `FirebaseAuth.signOut()`.

---

## 5. Local Notifications (`LocalNotificationService`)

- Singleton (`LocalNotificationService.ins`) with `@visibleForTesting` `.test()` seam.
- Schedules daily morning task reminders (`09:00` default) and night habit reminders (`21:00` default) using `timezone` / `flutter_timezone`, gracefully falling back from exact alarms to inexact alarms when OS permission is restricted.
