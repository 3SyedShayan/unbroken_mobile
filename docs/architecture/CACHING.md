# Caching & Bounded Sync Architecture — Unbroken Mobile

> Source of truth for client-side caching, bounded history windows, offline resilience, and sign-out cache purging in Unbroken Mobile.

---

## Guiding Principles

1. **Offline-First Firestore Persistence (`FirebaseConfig`)**:
   - `FirebaseFirestore.instance.settings` enables local SQLite persistence bounded to `FirebaseConfig.maxCacheSizeBytes` (40 MB).
   - Reads and mutations succeed immediately from local cache when offline and synchronize automatically when connectivity returns.
2. **Bounded Hot Window + On-Demand Cold Month Caching**:
   - Active daily views (`TodayScreen`, `HomeScreen` startup) observe only a recent hot window (`FirebaseConfig.hotWindowDays`) for high-volume subcollections (`entries`, `focus`) instead of streaming an entire multi-year history.
   - Deeper ranges (`ProgressScreen` 3M/6M, `HabitDetailScreen` 18-week heatmap) call `ensureHistoryWindowDays(days)` to load older monthly buckets via `HistoryWindowHelper.coldMonthsForWindow(...)`.
3. **Month-Bucket TTL & `CacheService`**:
   - Cold month buckets track their last fetch timestamp in `CacheService.ins` (`entries_month_<uid>_<monthKey>`, `focus_month_<uid>_<monthKey>`).
   - Within `FirebaseConfig.coldMonthCacheTtl`, subsequent opens read from Firestore local cache (`Source.cache` / `preferCache: true`) with **zero network reads**.
4. **Debounced Text Writes**:
   - `FocusCubit` debounces rapid task title typing (`750ms` default) before writing to Firestore and flushes pending commits automatically on `AppLifecycleState.inactive` / `paused` (`lib/app.dart`) and pre-sign-out (`SignOutCleanupRegistry`).
5. **Clean Two-Phase Sign-Out Purge**:
   - Pre-sign-out: cancel all active Firestore stream subscriptions (`HabitsCubit`, `FocusCubit`, `GoalsCubit`, `SettingsCubit`) and flush pending writes.
   - Post-sign-out: `CacheService.ins.clearAll()` clears `TtlCache`, `SharedPreferences` sync timestamps, and Firestore persistence (`clearPersistence()`).

---

## Caching Layers

| Layer | Implementation | Responsibility |
|---|---|---|
| **Tier 1: In-Memory TTL** | `TtlCache` (`lib/services/cache/ttl_cache.dart`) & Cubit `_cold*ByMonth` maps | Instant 0ms reads when switching tabs or reopening screens |
| **Tier 2: Local Metadata** | `CacheService` (`lib/services/cache/cache_service.dart`) + `SharedPreferences` | Stores `lastSearchTime` timestamps and device-level preferences (`themeMode`, `progressRange`, `hasOnboarded`) |
| **Tier 3: Bounded Disk Cache** | Firestore Native SQLite LRU (`persistenceEnabled: true`, 40 MB cap) | Offline queries, pending write queue, `Source.cache` cold bucket reads |
| **Tier 4: Cloud Firestore** | `users/{emailDocId}/*` | Authoritative cross-device source of truth shared with macOS app |

---

## Verification & Invariants

- Never open unbounded `entries` or `focus` collection streams without `windowStartKey`.
- Always check `isClosed` before emitting after async cold-month fetches.
- On sign-out, local device-level `themeMode` may persist in `SettingsRepo` while user session data, sync timestamps, and Firestore persistence are wiped.
