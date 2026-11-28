# Tooling, Hygen Generators & Code-Gen (`_templates/` & `build_runner`)

Unbroken Mobile uses **Hygen** (`_templates/`) to scaffold feature-first screens, subwidgets, listeners, Cubits, and repositories aligned with `lib/features/core/<feature>/`, plus **`build_runner`** for Freezed / JSON Serializable code generation.

---

## 1. Prerequisites
Verify Hygen is available globally or via `npx`:
```bash
npx hygen --version
```

Prompts and parameter parsers live in `_templates/js/inputs.js` and `_templates/*/index.js`.

---

## 2. Screen Generators (`_templates/screen/`)

### Create a New Screen (`hygen screen new`)
Scaffolds a full composition screen under `lib/features/core/<feature>/views/<screen>/`:

```bash
npx hygen screen new --name habit_detail --feature habits
```

Generated files and injections:
* `lib/features/core/<feature>/views/<screen>/<screen>.dart` — Screen entry point using `Screen` from `lib/shared/widgets/core/screen/screen.dart`, `part '_state.dart'`, and `ChangeNotifierProvider`.
* `lib/features/core/<feature>/views/<screen>/_state.dart` — Ephemeral `_ScreenState extends ChangeNotifier` (`part of '<screen>.dart'`). Delete it and convert to a stateless widget if the screen has no local controllers/focus/tab state.
* Optional `static/_form_keys.dart` and `static/_form_data.dart` when form scaffolding is enabled.
* Route constant injection in `lib/router/routes.dart` (`abstract class AppRoutes`).
* Route import + `GoRoute` entry in `lib/router/router.dart` (uses the `// imports` anchor).
* Automatically runs `dart format`.

### Generate Screen Part-File Widgets (`hygen screen _widget`)
Creates `widgets/_<widget>.dart` (`part of '../<screen>.dart'`) and injects `part 'widgets/_<widget>.dart';` into `<screen>.dart`:

```bash
npx hygen screen _widget --name goals --feature goals
```

### Generate BlocListener / BlocConsumer Side-Effect Handlers
* **`hygen screen listener`** — Scaffolds `listeners/_<state>.dart` with a `BlocListener<Cubit, State>` (handles `toSuccess`, `toFailed`, `SnackbarService.instance`) and injects the `part` + required imports into `<screen>.dart`.
* **`hygen screen consumer`** — Same as `listener`, using `BlocConsumer` when a widget rebuilds and triggers side effects in the same subtree.

---

## 3. Cubit & Repository Generators (`_templates/cubit/`)

### Create a Feature Cubit + 4-Part Repository (`hygen cubit nested`)
Scaffolds `viewmodel/` and `repositories/` under `lib/features/core/<feature>/`:

```bash
npx hygen cubit nested --name habits
```

Generated files and injections:
* `lib/features/core/<name>/viewmodel/cubit.dart`
* `lib/features/core/<name>/viewmodel/state.dart` (with `.def()` constructor and `BlocState<T>` modules)
* `lib/features/core/<name>/repositories/<name>_repo.dart`
* `lib/features/core/<name>/repositories/<name>_data_provider.dart`
* `lib/features/core/<name>/repositories/<name>_parser.dart`
* `lib/features/core/<name>/repositories/<name>_mocks.dart` (for Tier A features; remove if unused)
* Injects Cubit import + `BlocProvider(create: (_) => ...)` into `lib/app.dart` between `// bloc-imports-start`/`// bloc-imports-end` and `// bloc-initiate-start`/`// bloc-initiate-end`.

> **Tier B Compression:** For simple support utilities (under ~150 lines of data logic), collapse `_data_provider.dart` and `_parser.dart` directly into `<feature>_repo.dart` and remove unused `_mocks.dart`.

### Add Action State & Repo Method (`hygen cubit update`)
Injects a new `BlocState<T>` field into an existing `viewmodel/state.dart` (updating constructor, `.def()`, `copyWith`, and `props`) plus corresponding stub methods in `cubit.dart` and `repositories/`.

---

## 4. Provider Generator (`_templates/provider/`)

`hygen provider new` injects global `ChangeNotifierProvider` wiring into `lib/app.dart`. For new global infrastructure or reactive cross-feature state in Unbroken Mobile, prefer **Riverpod** (`lib/services/` / `ProviderScope`) per [STATE_MANAGEMENT.md](../conventions/STATE_MANAGEMENT.md).

---

## 5. Freezed & JSON Serializable Code Generation (`build_runner`)

Whenever you add or modify any `@freezed` model or `@JsonSerializable` class under `lib/**/models/`:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Always commit updated `*.freezed.dart` and `*.g.dart` files alongside model changes, then verify:

```bash
flutter analyze --no-pub
```
