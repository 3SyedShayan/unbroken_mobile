# Configs Layer Reference — Unbroken Mobile

> `lib/configs/` is the UI foundation layer. Everything touching spacing, color, typography, navigation extensions, or shared Dart helpers lives here.
> Read this before writing any UI code — raw `EdgeInsets`, `SizedBox`, `TextStyle`, `Color(0xff...)`, and `Navigator.*Named` calls are replaced by these APIs.

Import the configs layer with:
```dart
import 'package:unbroken_mobile/configs/configs.dart';
```

---

## `App.init(context)`

Every `build()` method **must** call this first:

```dart
@override
Widget build(BuildContext context) {
  App.init(context); // initializes AppMedia, AppTheme, Space, AppText, AppUnit
  ...
}
```

`App.init` initializes screen utilities and resolves light/dark theme tokens. Forgetting it causes `LateInitializationError` at runtime.

---

## Navigation

Routes are plain string constants in `lib/router/routes.dart`. The `SuperString` extension (`lib/configs/extension/_string.dart`) adds concise navigation methods.

### `AppRoutes` (`lib/router/routes.dart`)

```dart
abstract class AppRoutes {
  static const splash = '/splash';
  static const home = '/home';
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const habitDetail = '/habits/detail';
  static const habitForm = '/habits/form';
  static const goalFolderForm = '/goals/folder/form';
  static const settings = '/settings';
}
```

### Navigation Methods

| Method | Underlying call |
|---|---|
| `.push(context)` | `Navigator.pushNamed` |
| `.pushReplace(context)` | `Navigator.pushReplacementNamed` |
| `.pushAndClear(context)` | `Navigator.pushNamedAndRemoveUntil(..., (r) => false)` — clears stack at session boundaries |
| `.pop(context, [result])` | `Navigator.pop` |
| `.popUntil(context)` | `Navigator.popUntil(ModalRoute.withName(this))` |
| `.sameRoute()` | `NavigationHistoryObserver` — `true` if currently on top |

```dart
AppRoutes.home.pushReplace(context);
AppRoutes.login.pushAndClear(context);
```

---

## Space System

Three cooperating layers: `SpaceToken` → `_SpaceModelWidget` / `_SpaceModelEdgeInsets` → `Space`.

### `SpaceToken` (`lib/configs/space/_tokens.dart`)

Responsive `.sp()` tokens: `t00` (0), `t04`, `t08`, `t12`, `t16`, `t20`, `t24`, `t28`, `t32`, `t60`, `t100`.
Use `SpaceToken.*` only when you need a raw `double`. For layout padding and gaps, use `Space.*`.

### `Space` (`lib/configs/space/_space.dart`)

| Property | Type | What it produces |
|---|---|---|
| `Space.x.t*` | `Widget` (`SizedBox`) | Horizontal gap in `Row` (`t04`, `t08`, `t12`, `t16`, `t20`, `t24`, `t28`, `t32`, `t60`, `t100`) |
| `Space.y.t*` | `Widget` (`SizedBox`) | Vertical gap in `Column` |
| `Space.xf(n)` / `Space.yf(n)` | `Widget` (`SizedBox`) | Arbitrary responsive gap (`n.sp()`) |
| `Space.a.t*` | `EdgeInsets` | `EdgeInsets.all(n)` |
| `Space.h.t*` | `EdgeInsets` | `EdgeInsets.symmetric(horizontal: n)` |
| `Space.v.t*` | `EdgeInsets` | `EdgeInsets.symmetric(vertical: n)` |
| `Space.t.t*` / `b` / `l` / `r` | `EdgeInsets` | Single-edge `EdgeInsets.only(...)` |
| `Space.sym([h, v])` | `EdgeInsets` | `EdgeInsets.symmetric(horizontal: h, vertical: v)` |
| `Space.only([t, r, b, l])` | `EdgeInsets` | Positional `EdgeInsets.only(top, right, bottom, left)` |
| `Space.top` / `Space.bottom` | `Widget` | Safe-area top/bottom spacer |
| `Space.z` | `EdgeInsets` | `EdgeInsets.zero` |

---

## Theme & Colors (`lib/configs/theme/`)

### `AppTheme.c` — Semantic Color Tokens

Always use `AppTheme.c.*` — never hardcode `Color(0xff...)` in UI code. Auto-resolves light (`AppColors`) and dark (`AppColorsDark`) themes:

| Token | Purpose |
|---|---|
| `AppTheme.c.primary` | Primary brand coral/flame (`#E2603A`) |
| `AppTheme.c.accent` | Active accent orange (`#F26B21`) |
| `AppTheme.c.accentWarm` / `flameAmber` | Warm amber highlights |
| `AppTheme.c.onPrimary` / `onAccent` | Foreground text/icons on primary/accent surfaces |
| `AppTheme.c.text` / `subText` | Primary and secondary typography |
| `AppTheme.c.hint` / `inkFaint` / `inkMuted` | Subtle captions and placeholders |
| `AppTheme.c.background` / `subBackground` | Main canvas and secondary surface fills |
| `AppTheme.c.specBackground` | Elevated card / input surface (white in light, warm charcoal card in dark) |
| `AppTheme.c.screenGradient` | Background vertical gradient (`bgGradientTop` → `bgGradientBottom`) |
| `AppTheme.c.border` / `divider` / `fieldBorder` / `dashedBorder` | Hairline borders and separators |
| `AppTheme.c.emptyCell` | Inactive heatmap / progress track cell |
| `AppTheme.c.success` / `error` / `warning` / `info` | Semantic feedback colors |

### `HabitPalette`

6 warm per-habit / per-folder accent hex tokens (`#E2603A`, `#E0A32E`, `#4FA96A`, `#2FA39A`, `#3E7BC4`, `#8B5C8F`) with `HabitPalette.parse(hex)` fallback.

---

## Typography (`AppText`)

Headings use **Bricolage**; body & labels use **Hanken**.

| Token | Size & Weight | Use for |
|---|---|---|
| `AppText.heroStat` | 56pt ExtraBold | Hero streak display |
| `AppText.stat` | 28pt Bold | Summary metric tiles |
| `AppText.h1` / `h1b` | 24pt Bold / ExtraBold | Screen titles & greetings |
| `AppText.h2` / `h2b` | 20pt SemiBold / Bold | Form headers & empty states |
| `AppText.h3` / `h3b` | 16pt SemiBold / Bold | Card headers & dialogs |
| `AppText.b1` / `b1b` | 14pt Regular / SemiBold | Primary body text & CTAs |
| `AppText.b2` / `b2b` | 12pt Regular / SemiBold | Subtitles, list metadata |
| `AppText.l1` / `l1b` | 11pt Medium / SemiBold | Section labels, badges, nav labels |

**Chainable modifiers** (`lib/configs/extension/_typography.dart`):
```dart
AppText.b1.cl(AppTheme.c.text)
AppText.b2b.cl(AppTheme.c.subText)
```

---

## `AppProps` (`lib/configs/_props.dart`)

### Shared Durations
```dart
AppProps.quick   // 100 ms
AppProps.fast    // 200 ms
AppProps.medium  // 300 ms
AppProps.normal  // 500 ms
```

### Radius & Decoration Helpers
- `AppProps.radiusSm` (4), `radiusMd` (8), `radiusLg` (12), `radiusXl` (16), `radiusPill` (48)
- `AppProps.softDecoration()`, `AppProps.cardDecoration()`, `AppProps.cardSpecDecoration()` (functions, not getters, so runtime theme switches stay live).

---

## Key Extensions

- `SuperInt` / `SuperDouble`: `12.radius()`, `100.milliseconds`, `4.seconds`, `.sp()`
- `SuperContext` (`BuildContext`): `.currentPath`, `.canPop`, `.dismissKeyboard()`, `.topSafe()`, `.bottomSafe()`
- `SuperString` (`String`): `.push(context)`, `.pushReplace(context)`, `.pushAndClear(context)`, `.pop(context)`, `.splitError`, `.available`
- `SuperList` / `SuperMap`: `.available`, `.isAvailable`
