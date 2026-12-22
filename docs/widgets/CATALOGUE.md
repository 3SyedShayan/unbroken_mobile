# Shared UI Widgets Catalogue (`lib/shared/widgets/`)

All domain-agnostic, reusable UI components in Unbroken Mobile live under `lib/shared/widgets/` and are prefixed with `App` (with a few animation wrappers keeping descriptive names). Always reuse these widgets before building custom UI primitives.

> **Barrel File Prohibition:** Never create or import `widgets.dart` or category barrels. Always import the exact widget file path directly (e.g., `import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';`).

---

## 1. Core Layout & Navigation (`core/`)

### `Screen`
**Path:** `lib/shared/widgets/core/screen/screen.dart`

The mandatory root wrapper for every screen in `lib/features/*/views/*/*.dart`. Wraps `AnnotatedRegion<SystemUiOverlayStyle>` + `Scaffold` + `Stack(belowBuilders, body, overlayBuilders)` and optionally initializes a `FormBuilder` and `FocusHandler` keyboard dismissal.

```dart
Screen(
  scaffoldBackgroundColor: AppTheme.c.background,
  appBar: ...,
  bottomNavigationBar: _BottomNavBar(...),
  floatingActionButton: ...,
  formKey: _FormKeys.formKey,
  initialFormValue: const {'title': ''},
  keyboardHandler: true,
  resizeToAvoidBottomInset: true,
  belowBuilders: const [],
  overlayBuilders: const [],
  child: ...,
)
```

> **Single-`Scaffold` Shell Rule:** `HomeScreen` owns the single root `Screen` + `bottomNavigationBar`. Embedded tab views (`TodayScreen`, `GoalsScreen`, `ProgressScreen`) render their body directly without nesting another `Screen` or `Scaffold`.

### `AppPageHeader`
**Path:** `lib/shared/widgets/core/header/app_page_header.dart`

Unified top header for root tabs (`AppPageHeader.tab`) and pushed sub-screens (`AppPageHeader.page` with built-in `AppBackButton`).

```dart
AppPageHeader.tab(
  title: 'Goals',
  subtitle: 'Track milestones by folder',
  actions: [AppIconButton(icon: LucideIcons.plus, onTap: ...)],
)

AppPageHeader.page(
  title: 'Edit Habit',
  onBack: () => ''.pop(context),
  actions: [...],
)
```

### `AppSectionHeader`
**Path:** `lib/shared/widgets/core/header/app_section_header.dart`

Section heading with optional trailing action label and `AppSectionHeaderStyle` (`primary` or `subtle`).

```dart
AppSectionHeader(
  title: 'Today Habits',
  style: AppSectionHeaderStyle.primary,
  actionLabel: 'Reorder',
  onActionTap: ...,
)
```

### `AppButton`
**Path:** `lib/shared/widgets/core/buttons/button.dart` (uses `part '_enums.dart';`, `part '_model.dart';`, `part '_data.dart';`)

The primary interactive CTA button with scale feedback, entrance bottom animation, and theme-aware variants.

* **Styles (`AppButtonStyle`):** `.primary`, `.creamy`, `.error`, `.success`
* **Sizes (`AppButtonSize`):** `.small`, `.medium`, `.large`
* **Radius (`AppButtonRadius`):** `.normal`, `.rounded`, `.capsule`
* **States (`AppButtonState`):** `.def`, `.pressed`, `.disabled`

```dart
AppButton(
  label: 'Save Habit',
  icon: LucideIcons.check,
  style: AppButtonStyle.primary,
  size: AppButtonSize.medium,
  borderRadius: AppButtonRadius.rounded,
  state: isDisabled ? AppButtonState.disabled : AppButtonState.def,
  mainAxisSize: MainAxisSize.max,
  onTap: () => ...,
)
```

### `AppIconButton` & `AppBackButton`
* `AppIconButton` (`lib/shared/widgets/core/buttons/app_icon_button.dart`) — Circular header/toolbar icon button (`onTap`, `icon`, `isActive`, `showDot`, `tooltip`, `color`, `iconColor`, `iconSize`).
* `AppBackButton` (`lib/shared/widgets/core/buttons/app_back_button.dart`) — Circular back button matching `AppIconButton` geometry (`LucideIcons.arrow_left`, defaults `onTap` to `''.pop(context)`).

---

## 2. Design & Visual Containers (`design/`)

### `AppActivityHeatmap`
**Path:** `lib/shared/widgets/design/heatmap/app_activity_heatmap.dart`

GitHub-style multi-shade activity heatmap supporting 7-day strips (`HeatmapLayout.weekStrip`), 1-month calendar grids (`HeatmapLayout.calendarMonth`), and multi-month week-column matrices (`HeatmapLayout.weekColumns`) across 5 intensity levels (`0..4`).

```dart
AppActivityHeatmap(
  baseColor: habitColor,
  today: now,
  layout: HeatmapLayout.weekColumns,
  weeks: 13,
  weekStartsMonday: true,
  showLegend: true,
  levelForDate: (date) => level,
  onDayTap: (date) => ...,
)
```

### `AppLineChart`
**Path:** `lib/shared/widgets/design/charts/app_line_chart.dart`

Custom-painted monotone cubic line chart with area gradient fill, dashed `0%/50%/100%` grid & period average line, diamond milestone markers, and interactive tap/drag scrubbing.

```dart
AppLineChart(
  points: [AppLineChartPoint(value: 80, xLabel: 'Mon', markerCount: 1)],
  lineColor: AppTheme.c.accent,
  averageValue: 75,
  selectedIndex: selectedIdx,
  onSelectIndex: (idx) => ...,
)
```

### `AppModalBase` & `showAppModalSheet`
**Path:** `lib/shared/widgets/design/modals/app_modal_base.dart`

Standardized bottom-sheet wrapper with drag handle, optional icon badge, `title`, `subtitle`, `headerTrailing`, `scrollable` / `expanded` body, stacked `actions`, and `bottomSafe` padding.

```dart
showAppModalSheet(
  context,
  builder: (_) => AppModalBase(
    icon: const Icon(LucideIcons.log_out),
    title: 'Sign out?',
    subtitle: 'Your local habits remain safely synced when online.',
    actions: [
      AppButton(label: 'Sign out', style: AppButtonStyle.error, onTap: onConfirm, mainAxisSize: MainAxisSize.max),
      AppButton(label: 'Cancel', style: AppButtonStyle.creamy, onTap: () => ''.pop(context), mainAxisSize: MainAxisSize.max),
    ],
  ),
);
```

### `AppAlertBase` & `showAppAlert`
**Path:** `lib/shared/widgets/design/alerts/app_alert_base.dart`

Centered confirmation dialog counterpart to `AppModalBase`, driven by `AppAlertAction(label, onTap, isDestructive)`.

### `AppEmptyState`
**Path:** `lib/shared/widgets/design/misc/app_empty_state.dart`

Unified centered empty-state view with tinted circular icon badge, `title`, `subtitle`, and optional CTA (`actionLabel`, `onAction`, `actionIcon`, `actionStyle`).

### `AppBadge`
**Path:** `lib/shared/widgets/design/misc/app_badge.dart`

Compact pill status badge supporting `AppBadgeVariant` (`.primary`, `.accent`, `.success`, `.warning`, `.error`, `.neutral`), optional `icon`, `showDot`, and `customColor`.

### `AppShimmer` & `.withShimmer()`
**Path:** `lib/shared/widgets/design/shimmer/app_shimmer.dart`

Theme-aware shimmer loading container (`AppTheme.c.subBackground` base with subtle highlight). Use `AppShimmer.rectangular(...)`, `AppShimmer.circular(...)`, or `.withShimmer()` extension on layout skeletons matching the loaded UI.

**Shimmer & Motion Rules:**
1. Async screens must render an `AppShimmer` skeleton (e.g., `_TodayShimmer`, `_GoalsShimmer`, `_ProgressShimmer`) rather than blank screens or solitary spinners.
2. Wrap shimmer-to-content transitions with `AnimatedSwitcher(duration: AppProps.medium)` and distinct `ValueKey`s so content cross-fades cleanly without visual pops.

### `SafeCachedAvatar` & `DecorativeCircles`
* `SafeCachedAvatar` (`lib/shared/widgets/design/avatar/safe_cached_avatar.dart`) — Network avatar using `cached_network_image` with URL plausibility filtering (`isPlausibleImageUrl`) and clean fallback child.
* `DecorativeCircles` (`lib/shared/widgets/design/decorations/decorative_circles.dart`) — Layered translucent gradient background circles for hero/auth backdrops inside a `Stack`.

---

## 3. Forms & Inputs (`forms/`)

All form fields integrate with `flutter_form_builder` (`Screen.formKey`) and `AppFormState` (`lib/shared/widgets/forms/app_form_base.dart`).

### `AppFormTextInput`
**Path:** `lib/shared/widgets/forms/text_input/text_input.dart`

Standardized text field with optional `heading`, `subHeading`, `placeholder`, `helper`, `validators`, `prefixIcon`, `suffixIcon`, `obscureText`, `sideInput`, and `AppFormState`.

### `AppChoiceChip`
**Path:** `lib/shared/widgets/forms/chips/app_choice_chip.dart`

Theme-powered pill selection chip (`label`, `selected`, `onSelected`, `avatar`, `selectedColor`, `padding`).

### Additional Form Helpers
* `AppChipsInput<T>` (`lib/shared/widgets/forms/chips_input/chips_input.dart`) — Tag/chip multi-value input.
* `AppFormDateInput` (`lib/shared/widgets/forms/date/date_input.dart`) — FormBuilder-bound date picker field.
* `appDropdownFieldDecoration` / `AppDropdownFieldProgress` (`lib/shared/widgets/forms/dropdown/app_dropdown_field.dart`) — Dropdown styling and loading spinner.
* `AppInputDecoration` (`lib/shared/widgets/forms/decorations/app_input_decorations.dart`) — Shared `InputDecoration` builders.

---

## 4. Feedback & Overlays (`feedback/`)

### `SnackbarService` / `AppSnackbars` / `context.snackbar`
**Path:** `lib/shared/widgets/feedback/app_snackbars.dart`

Floating snackbar service keyed to `App.scaffoldMessengerKey` so feedback survives screen pops cleanly:
* `SnackbarService.instance.showSuccess(message)` / `showError(message)` / `showWarning(message)` / `showInfo(message)` / `hideCurrent()`
* Static facade: `AppSnackbars.success(...)`, `AppSnackbars.error(...)`, etc.
* Context extension: `context.snackbar.showError(...)`

### `AppErrorBanner`
**Path:** `lib/shared/widgets/feedback/app_error_banner.dart`

Inline non-blocking error banner (`message`, optional `onDismiss`) — returns `SizedBox.shrink()` when `message` is empty.

---

## 5. Headless Utilities (`headless/`)

* `AppTouch` (`lib/shared/widgets/headless/app_touch.dart`) — InkWell wrapper suppressing highlight/focus/hover flashes, with optional `hasSplash: false`.
* `FocusHandler` (`lib/shared/widgets/headless/focus_handler.dart`) — Dismisses active soft keyboard on tap outside; used automatically by `Screen(keyboardHandler: true)`.
* `KeepAlivePageView` (`lib/shared/widgets/headless/keep_alive_page_view.dart`) — Preserves tab/page subtree state with `AutomaticKeepAliveClientMixin`.
* `ScrollColumnExpandable` (`lib/shared/widgets/headless/scroll_column_expandable.dart`) — `SingleChildScrollView` + `IntrinsicHeight` `Column` allowing `Spacer`/`Expanded` inside scrollable forms/bodies.

---

## 6. Motion & Animations (`animations/`)

Prefer fluent extensions over deep manual wrapping, and always pass `AppProps.*` duration tokens rather than raw milliseconds:

| Widget / Extension | Path | Role |
|---|---|---|
| `.withBottomAnimation({Duration? delay})` | `animations/bottom_animation.dart` | Subtle auto-staggered (+100ms) vertical reveal for feed cards and buttons |
| `.withEntranceFader({delay, duration, offset})` | `animations/entrance_fader.dart` | Single fade + small translation reveal |
| `.withScaleAnimation({...})` | `animations/scale_animation.dart` | Elastic/overshoot scale emphasis (e.g., completion pop) |
| `.withLinearProgress({required value, ...})` | `animations/linear_progress.dart` | Attaches smooth animated linear progress indicator beneath child |
| `AppAnimatedText` | `animations/animated_text.dart` | Smooth directional text counter/label switcher (`up`, `down`, `fadeOnly`) |
| `AppAnimatedCheckmark` | `animations/animated_checkmark.dart` | Vector draw + scale pop checkmark for habit/goal completion |
| `AnimatedReorderList<T>` | `animations/animated_reorder_list.dart` | Smooth vertical reorder animation when list item order changes |
| `RippleEffect` | `animations/ripple_effect/ripple_effect.dart` | Pulsing concentric circle highlight |
