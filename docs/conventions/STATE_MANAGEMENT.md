# State Management — Unbroken Mobile

## Multi-Tier System, Strict Rules

Unbroken Mobile enforces a strict division of responsibility across three tiers of state management:

| | Screen Controller (`_ScreenState`) | Global & Infrastructure (`flutter_riverpod`) | Feature Cubit (`flutter_bloc`) |
|---|---|---|---|
| **Scope** | **Screen-internal** ephemeral state | **Global / Infrastructure** reactive state | **Feature / App-wide** business state |
| **File** | `lib/features/<core\|support>/<feature>/views/<screen>/_state.dart` | `lib/features/support/connectivity/` / `lib/services/...` | `lib/features/<core\|support>/<feature>/viewmodel/cubit.dart` |
| **Tool** | `ChangeNotifier` (`provider`) | `NotifierProvider` / `Notifier` (`flutter_riverpod`) | `Cubit<FeatureState>` (`flutter_bloc`) |
| **Handles** | Form controllers, focus nodes, tab/page indexes, local filters, dialog/sheet triggers | Connectivity overlay, reactive infrastructure streams | Auth, habits, daily focus, goals/folders, settings |
| **Can call Firebase/HTTP?** | **No** (delegates to Cubits) | Delegates to microservices (`ConnectivityService.ins`) | **No direct calls**; delegates to `FeatureRepo.ins` |
| **Data Layer Target** | Dispatches actions to Cubit | Listens to infrastructure streams | Interacts with `lib/features/.../repositories/` |

> 🚫 **Zero GetX Rule**: GetX (`GetxController`, `Rx`, `Get.find`, `Get.put`, `Obx`, `GetMaterialApp`) is **strictly forbidden**.

---

## 1. Screen-Internal Ephemeral State (`_state.dart` Pattern)

Used for all screen-level transient UI concerns: text controllers, form keys, focus nodes, tab/page selection, filter chips, selected calendar day, and modal/navigation dispatch.

> [!TIP]
> **When to omit `_ScreenState`:** If a screen has no local ephemeral UI state (e.g., `LoginScreen` only listens to `AuthCubit`), omit `_state.dart` and keep side effects in `listeners/_*_listener.dart`. Never write an empty pass-through `_ScreenState`.

### Pattern

```dart
// lib/features/core/goals/views/goals/_state.dart
part of 'goals.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  bool _showCompleted = false;
  bool get showCompleted => _showCompleted;

  bool _disposed = false;

  _ScreenState(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !context.mounted) return;
      final user = AuthCubit.c(context).state.user;
      final docId = user?.firestoreDocumentId ?? user?.uid;
      if (docId != null) {
        GoalsCubit.c(context).startObserving(docId);
      }
    });
  }

  void toggleShowCompleted() {
    _showCompleted = !_showCompleted;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
```

### Accessing in Screen Widgets

The screen root initializes `ChangeNotifierProvider<_ScreenState>`:

```dart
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
```

In `_Body` or subwidgets under `widgets/`:
```dart
// Read-only (dispatch methods without rebuilding)
_ScreenState.s(context).toggleShowCompleted();

// Reactive (rebuilds widget when notifyListeners() is called)
final screenState = _ScreenState.s(context, true);
```

---

## 2. Business Logic State (`FeatureCubit`)

Handles all application state, optimistic mutations, debounced writes, and repository orchestration.

Cubits live in `lib/features/<core|support>/<feature>/viewmodel/`:
- `cubit.dart`
- `state.dart` (`part of 'cubit.dart';`)

Register all app cubits in `MultiProvider` in `lib/app.dart` under `// bloc-initiate-start` / `// bloc-initiate-end`.

### `BlocState<T>` — The Unified Async State Wrapper

Every async action in a Cubit state uses `BlocState<T>` (from `lib/configs/bloc/_state.dart`). **Hand-rolled sealed state hierarchies are forbidden.**

```dart
BlocState<AuthUser>(
  action: BlocAction.loading, // enum: def | init | preparing | loading | success | failed | cancelled
  data: null,                 // T? — success payload
  fault: null,                // Fault? — error payload
  meta: null,                 // dynamic — optional extra context
)
```

**Transition methods:**
- `state.login.toLoading()`
- `state.login.toSuccess(data: user)`
- `state.login.toFailed(fault: fault)`
- `state.login.toCancelled()`
- `state.login.toDefault()`

**Boolean getters (from `BlocActionMixin`):**
- `state.login.isLoading`
- `state.login.isSuccess`
- `state.login.isFailed`
- `state.login.isDefault`
- `state.login.hasError`
- `state.login.errorMessage`

### Cubit State Class Pattern (with `.def()` Constructor)

```dart
// lib/features/core/auth/viewmodel/state.dart
part of 'cubit.dart';

class AuthState extends Equatable {
  final AuthUser? user;
  final SyncState syncState;
  final BlocState<AuthUser> login;
  final BlocState<void> signOut;

  const AuthState({
    this.user,
    this.syncState = SyncState.connecting,
    required this.login,
    required this.signOut,
  });

  AuthState.def()
      : user = null,
        syncState = SyncState.connecting,
        login = BlocState<AuthUser>(),
        signOut = BlocState<void>();

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    SyncState? syncState,
    BlocState<AuthUser>? login,
    BlocState<void>? signOut,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      syncState: syncState ?? this.syncState,
      login: login ?? this.login,
      signOut: signOut ?? this.signOut,
    );
  }

  @override
  List<Object?> get props => [user, syncState, login, signOut];
}
```

### Cubit Class Pattern

```dart
class AuthCubit extends Cubit<AuthState> {
  static AuthCubit c(BuildContext context, [bool listen = false]) =>
      BlocProvider.of<AuthCubit>(context, listen: listen);

  final AuthRepo _repo;

  AuthCubit({AuthRepo? repo})
      : _repo = repo ?? AuthRepo.ins,
        super(AuthState.def()) {
    _init();
  }
}
```

### Accessing Cubits
```dart
// Read-only — dispatch actions without rebuilding
AuthCubit.c(context).signInWithGoogle();

// Reactive — rebuilds widget when state changes
final authState = AuthCubit.c(context, true).state;
```

---

## 3. Repositories & Map-Only Boundary (ADR-013)

Repositories live in `lib/features/<core|support>/<feature>/repositories/`:
- **Standard / Tier A** (or generated via `hygen cubit nested`): `<feature>_repo.dart`, `_<feature>_provider.dart` (or `<feature>_data_provider.dart`, `<feature>_parser.dart`, `<feature>_mocks.dart`).
- **Compact / Tier B**: Single `<feature>_repo.dart` + `_<feature>_provider.dart` when logic is concise.

Every repository exposes:
- Singleton instance (`FeatureRepo.ins`)
- Test constructor (`@visibleForTesting FeatureRepo.test()`) and setter (`@visibleForTesting static set ins(...)`)
- **Map-only public boundary**: accepts/returns `Map<String, dynamic>`, `List<Map<String, dynamic>>`, `Stream<...>`, or primitives. Cubits deserialize into Freezed models via `Model.fromJson(raw)`.

---

## 4. Listeners — Reacting to Cubit State in UI

Listeners live in `views/<screen>/listeners/_<action>_listener.dart` as `part of '../<screen>.dart';` and attach to `Screen`:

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
          // start cubit streams, then navigate
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}
```

Attach via `belowBuilders` (or `overlayBuilders` when showing a loader):
```dart
Screen(
  belowBuilders: const [_LoginListener()],
  child: ...,
)
```

---

## 5. Standardized Pagination Contracts (`PaginatedList<T>`)

When implementing any paginated feature, use `PaginatedList<T>` containing `items`, `hasMore`, `cursor`, and `isLoadingMore`:
- **Cursor-based Firestore pagination** (`.startAfterDocument(cursor)`), never offset-based.
- **Invariant guards** in `loadMore()`: return early if `!hasMore || isLoadingMore || fetch.isLoading`.
- **Non-destructive errors**: `toFailedMore()` resets `isLoadingMore` without wiping existing `items`.
- **Infinite scroll trigger**: standardized at `200px` from `maxScrollExtent` inside `_ScreenState`.

---

## 6. Anti-Patterns to Avoid

```dart
// ❌ Using GetX controllers, Rx, Obx, or Get.find
class MyController extends GetxController {} // FORBIDDEN

// ❌ Using StatefulWidget for screen controllers/tabs/forms
class _Body extends StatefulWidget {} // Use _ScreenState in _state.dart instead

// ❌ _ScreenState calling Firebase directly
final snap = await FirebaseFirestore.instance.collection('x').get(); // FORBIDDEN

// ❌ Function returning widget
Widget _buildHeader() => Container(); // FORBIDDEN

// ❌ Hand-rolled sealed Cubit state hierarchy
class HabitsLoading extends HabitsState {} // FORBIDDEN — use BlocState<T>

// ❌ Deep nested layout tree inside <screen>.dart
// Decompose into widgets/_*.dart part files

// ❌ Importing via barrel files
import '.../models/models.dart'; // FORBIDDEN

// ❌ Backward compatibility shims
@deprecated
Future<void> oldFetch() => fetch(); // FORBIDDEN
```
