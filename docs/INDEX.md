# Unbroken Mobile — Documentation Index

Start here for any deep-dive. Each doc covers one concern in full detail.
For the orientation, see [README.md](../README.md) or [AGENTS.md](../AGENTS.md).

---

## Architecture

| Document | Read this when… |
|---|---|
| [architecture/OVERVIEW.md](architecture/OVERVIEW.md) | You need the system map, feature-first structure, or startup sequence |
| [architecture/FLUTTER.md](architecture/FLUTTER.md) | You're building feature modules or views and need the architecture + dependency reference |
| [architecture/SERVICES.md](architecture/SERVICES.md) | You need the services reference: Faults, AppLog, RouteLogger, Crashlytics, Collections, Cache, HTTP, Alice |
| [architecture/CACHING.md](architecture/CACHING.md) | You're designing or implementing caching, bounded history windows, TTL cache, or offline sync |
| [architecture/FIRESTORE_CONTRACT.md](architecture/FIRESTORE_CONTRACT.md) | You're working with Firestore schemas, canonical email document IDs, or cross-platform macOS sync |
| [architecture/DECISIONS.md](architecture/DECISIONS.md) | You want to understand *why* a technology or pattern was chosen (ADR log) |

---

## Conventions

| Document | Read this when… |
|---|---|
| [conventions/DART.md](conventions/DART.md) | You want the Dart style rules, 3-tier widget hierarchy, zero-barrel-file & zero-backward-compatibility rules, and checklist |
| [conventions/STATE_MANAGEMENT.md](conventions/STATE_MANAGEMENT.md) | You're writing a `_ScreenState`, a Cubit, a `BlocConsumer`, a listener, or implementing paginated lists (`PaginatedList<T>`) |
| [conventions/CONFIGS.md](conventions/CONFIGS.md) | You need design tokens — spacing (`Space.*`), colours (`AppTheme.c.*`, `HabitPalette`), typography (`AppText.*`), navigation extensions |

---

## Screens

| Document | Read this when… |
|---|---|
| [screens/FLOWS.md](screens/FLOWS.md) | You need a map of all screens and the user flows between them |
| [screens/STRUCTURE.md](screens/STRUCTURE.md) | You're building or modifying a screen and need the folder layout, part-file wiring, `_state.dart`, or router registration steps |

---

## Widgets

| Document | Read this when… |
|---|---|
| [widgets/CATALOGUE.md](widgets/CATALOGUE.md) | You need to know which shared widget to use, its API, and usage examples (`Screen`, `AppButton`, `AppFormTextInput`, `AppShimmer`, `AppActivityHeatmap`, Animations) |

---

## Tooling

| Document | Read this when… |
|---|---|
| [tooling/HYGEN.md](tooling/HYGEN.md) | You're scaffolding a screen, widget, listener, cubit, or running `build_runner` / Freezed |

---

## Testing & Checklists

| Document | Read this when… |
|---|---|
| [TESTING.md](TESTING.md) | You're writing unit or widget tests — the stack, folder layout, repo `.test()` seam, and harness patterns / gotchas |
| [feat-checklist/INDEX.md](feat-checklist/INDEX.md) | You need feature completion criteria, invariants, and regression checklists before merging |

---

## Execution Plans

Short-lived task breakdowns for larger features live in [exec-plans/](exec-plans/).
See [exec-plans/INDEX.md](exec-plans/INDEX.md) for the format.
