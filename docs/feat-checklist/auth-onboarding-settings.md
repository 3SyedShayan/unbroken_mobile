# Auth, Onboarding, Splash & Settings Flow

**Scope:** `lib/features/support/splash/`, `lib/features/core/auth/`, `lib/features/core/onboarding/`, `lib/features/support/settings/`

## Splash & Routing
- [ ] `SplashScreen` initializes auth/local state and routes deterministically to `AppRoutes.login`, `AppRoutes.onboarding`, or `AppRoutes.home`.
- [ ] Backwards/deep route transitions respect `lib/router/router.dart` route definitions without duplicate stack entries.

## Auth (`auth/views/login/`)
- [ ] `LoginScreen` delegates auth side effects (`toFailed`, authenticated navigation) to `listeners/_login_listener.dart`.
- [ ] Google Sign-In and email/guest auth actions show loading state on `AppButton` and map all Firebase errors to `FirebaseAuthFault` -> `AppErrorBanner` / `SnackbarService`.
- [ ] Legacy Cloud UID-to-email migration runs safely without blocking login or losing habits.

## Onboarding (`onboarding/views/onboarding/`)
- [ ] `OnboardingScreen` manages `PageController`, current page index, starter habit selection, and reminder preference inside `_ScreenState`.
- [ ] 4 slides (`_WelcomeSlide`, `_PickHabitSlide`, `_RulesSlide`, `_RemindersSlide`) advance smoothly, seed chosen starter habit cleanly, and persist onboarding completion flag.

## Settings (`support/settings/views/settings/`)
- [ ] `SettingsScreen` opens from `TodayScreen`'s header via `AppRoutes.settings` with `AppPageHeader.page` back navigation and clears the navigation stack on sign-out (`pushAndClear`).
- [ ] `_AccountCard` supports sign-in CTA or signed-in profile + sign-out confirmation via `showAppModalSheet` / `showAppAlert`.
- [ ] `_PreferencesSection` updates theme mode (`light` / `dark` / `system`) and week-start day immediately via `SettingsCubit`.
- [ ] `_DayTimingSection` updates logical day cutoff (`dayStartHour`) cleanly for Today & Progress calculations.
- [ ] `_NotificationsSection` toggles daily reminders and schedules/cancels `LocalNotificationService` alarms accurately.
- [ ] `_AppVersionFooter` displays live `PackageInfo` version metadata.

## Regression Tests
- [ ] `test/features/settings/day_settings_test.dart`
- [ ] `test/features/settings/notification_settings_test.dart`
- [ ] `test/features/settings/onboarding_persistence_test.dart`
- [ ] `test/features/settings/theme_mode_test.dart`
- [ ] `test/services/cloud_uid_to_email_migrator_test.dart`
- [ ] `test/services/local_notification_service_test.dart`
