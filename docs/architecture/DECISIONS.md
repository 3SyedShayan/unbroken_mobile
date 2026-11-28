# Architecture Decisions — Unbroken Mobile

Lightweight ADR log recording what was chosen, why, and what it rules out.

---

## ADR-001: Feature-First Organization with Pragmatic Tiering

**Decision:** Organize code by business feature under `lib/features/core/<feature>/` (domain features) and `lib/features/support/<feature>/` (utilities), with short file names (`cubit.dart`, `state.dart`, `<feature>_repo.dart`) and pure screen composition (`views/<screen>/`).
**Why:** Keeps features modular, self-contained, and easy to navigate while avoiding artificial boilerplate on small support features.
**Rules out:** Layer-first dumping (`lib/ui/screens/`, `lib/blocs/`, `lib/repos/`), 1000-line monolithic view files, GetX controllers.

---

## ADR-002: Multi-Tier State Management (BLoC/Cubit + Riverpod + `_ScreenState`)

**Decision:**
- **Domain business state:** `flutter_bloc` (`Cubit`) with `BlocState<T>` and `.def()` constructors.
- **Global/infrastructure reactive state:** `flutter_riverpod` (`NotifierProvider`) for connectivity overlays.
- **Screen-internal ephemeral state:** `ChangeNotifier` via `_ScreenState` in `_state.dart` (`ChangeNotifierProvider<_ScreenState>` + `_ScreenState.s(context)`).
**Why:** Clear boundary between ephemeral UI state (controllers, page/tab indexes, local filters), feature business logic, and app-wide infrastructure streams.
**Rules out:** GetX (`GetxController`, `Rx`, `Obx`, `Get.find`), `StatefulWidget` screen/tab controllers, raw Firebase calls in views.

---

## ADR-003: `BlocState<T>` as the Unified Async Wrapper

**Decision:** Async actions on Cubit states are `BlocState<T>` fields (`toLoading()`, `toSuccess()`, `toFailed()`, `isLoading`, `isSuccess`, `isFailed`, `errorMessage`).
**Rules out:** Per-cubit sealed state hierarchies (`HabitsLoading`, `HabitsLoaded`, etc.).

---

## ADR-004: Private Widget Classes — Never Function Widgets

**Decision:** Every extracted widget must be a private class (`class _Header extends StatelessWidget`), never a helper method returning `Widget`.
**Why:** Participates properly in Flutter's element tree, supports `const`, and avoids subtle rebuild/key issues.

---

## ADR-005: Freezed for Immutable Domain Models

**Decision:** Domain entities (`AuthUser`, `Habit`, `Entry`, `DailyFocus`, `FocusItem`, `Goal`, `GoalFolder`, `DaySettings`) use `@freezed` + `json_serializable`.
**Why:** Immutability, deep value equality, `copyWith`, and JSON serialization from one source of truth.

---

## ADR-006: Named Routes + String Extension Navigation

**Decision:** All route names are constants in `AppRoutes` (`lib/router/routes.dart`), invoked via `String` extensions (`.push(context)`, `.pushReplace(context)`, `.pushAndClear(context)`) or `onGenerateRoutes` (`FadeRoute`, `SlideUpRoute`).
**Rules out:** Third-party routing frameworks or scattered inline route strings.

---

## ADR-007: Sealed `Fault` Hierarchy for All Errors

**Decision:** All thrown/emitted errors use subtypes of `Fault` (`lib/services/fault/faults.dart`), never raw `Exception` or string throws.

---

## ADR-008: Map-Only Repository Boundary & `.test()` Seams (ADR-013 Alignment)

**Decision:** Public repository methods accept and return `Map<String, dynamic>`, `List<Map<String, dynamic>>`, `Stream<...>`, or primitives — never domain model classes. Cubits convert raw maps via `Model.fromJson(raw)`. Every repository exposes `@visibleForTesting Repo.test()` and `@visibleForTesting static set ins(...)`.
**Rules out:** Importing `models/` inside `repositories/*_repo.dart`, returning Freezed models from repos.

---

## ADR-009: Bounded History Windows + Two-Phase Sign-Out Cleanup

**Decision:** High-volume Firestore subcollections (`entries`, `focus`) use bounded hot streams (`FirebaseConfig.hotWindowDays`) plus on-demand cold month queries cached by `CacheService` TTL. Sign-out runs pre-sign-out listener/write flushes before `FirebaseAuth.signOut()` and post-sign-out cache purge.
**Rules out:** Unbounded full-history Firestore snapshot listeners.

---

## ADR-010: Canonical Email Document IDs (`users/{email}`)

**Decision:** User documents in Cloud Firestore use normalized lowercase trimmed email (`Collections.userDocumentId(email)`) as the canonical document ID to interoperate seamlessly with the macOS Swift client (`unbroken`), with `CloudUidToEmailMigrator` handling legacy UID-keyed documents.
**Rules out:** Divergent UID-only document keys that break cross-platform sync.

---

## ADR-011: Zero Barrel Files & Zero Backward Compatibility

**Decision:** Never create or import barrel files (`export '...'` aggregators, `index.dart`, `models.dart`). Never retain `@deprecated` wrappers, legacy shims, or dual-compatibility fallbacks — migrate all call sites atomically.
