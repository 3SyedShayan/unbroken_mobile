import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/repositories/auth_repo.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/month_heatmap.dart';
import 'package:unbroken_mobile/features/core/home/views/home/home.dart';
import 'package:unbroken_mobile/features/core/tasks/repositories/tasks_repo.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';

class _FakeAuthRepo extends AuthRepo {
  _FakeAuthRepo() : super.test();

  @override
  Map<String, dynamic>? get currentUser => {
        'uid': 'test_user',
        'email': 'test@example.com',
      };

  @override
  Stream<Map<String, dynamic>?> authStateChanges() =>
      Stream.value({'uid': 'test_user', 'email': 'test@example.com'});
}

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo({Map<String, dynamic>? initialLocal}) : super.test() {
    if (initialLocal != null) {
      localStore.addAll(initialLocal);
    }
  }

  Map<String, dynamic> localStore = {
    'themeMode': 'system',
  };

  Map<String, dynamic>? lastRemotePayload;

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async =>
      Map<String, dynamic>.from(localStore);

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {
    localStore.addAll(prefs);
  }

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) =>
      const Stream.empty();

  @override
  Future<void> updateSettings(
    String uid,
    Map<String, dynamic> settingsData,
  ) async {
    lastRemotePayload = Map<String, dynamic>.from(settingsData);
  }

  @override
  Future<void> clearLocalPreferences() async {
    // Mirrors _SettingsProvider.clearLocalPreferences: keeps device-level themeMode.
    localStore.remove('hasOnboarded');
    localStore.remove('didCheckInOnce');
  }
}

class _FakeHabitsRepo extends HabitsRepo {
  _FakeHabitsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) =>
      const Stream.empty();

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) =>
      const Stream.empty();
}

class _FakeFocusRepo extends FocusRepo {
  _FakeFocusRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeFocus(
    String uid, {
    String? windowStartKey,
  }) =>
      const Stream.empty();
}

class _FakeTasksRepo extends TasksRepo {
  _FakeTasksRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeTasks(String uid) =>
      Stream.value(const []);
}

class _FakeNotifications extends LocalNotificationService {
  _FakeNotifications() : super.test();
}

class _FakeGoalsRepo extends GoalsRepo {
  _FakeGoalsRepo() : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) =>
      const Stream.empty();

  @override
  Stream<List<Map<String, dynamic>>> observeGoals(String uid) =>
      const Stream.empty();
}

void main() {
  group('Theme Mode & Dark Theme Tokens', () {
    test('DaySettings defaults themeMode to system and roundtrips JSON', () {
      const defaults = DaySettings();
      expect(defaults.themeMode, 'system');

      const dark = DaySettings(themeMode: 'dark');
      final recoveredDark = DaySettings.fromJson(dark.toJson());
      expect(recoveredDark.themeMode, 'dark');

      const light = DaySettings(themeMode: 'light');
      final recoveredLight = DaySettings.fromJson(light.toJson());
      expect(recoveredLight.themeMode, 'light');
    });

    test('AppTheme.parseMode maps strings accurately', () {
      expect(AppTheme.parseMode('light'), ThemeMode.light);
      expect(AppTheme.parseMode('dark'), ThemeMode.dark);
      expect(AppTheme.parseMode('system'), ThemeMode.system);
      expect(AppTheme.parseMode('unknown'), ThemeMode.system);
    });

    test('Dark palette tokens maintain distinct elevation and contrast', () {
      expect(
        AppColorsDark.emptyCell,
        isNot(equals(AppColorsDark.specBackground)),
      );
      expect(
        AppColorsDark.background,
        isNot(equals(AppColorsDark.specBackground)),
      );
      expect(AppColorsDark.text, isNot(equals(AppColorsDark.background)));
      expect(AppColorsDark.border, isNot(equals(AppColorsDark.specBackground)));
    });

    test('SettingsCubit.setThemeMode updates state, persists locally, and normalizes invalid input',
        () async {
      final repo = _FakeSettingsRepo();
      final cubit = SettingsCubit(repo: repo);

      await cubit.setThemeMode('dark');
      expect(cubit.state.settings.themeMode, 'dark');
      expect(repo.localStore['themeMode'], 'dark');
      expect(repo.lastRemotePayload, isNull);

      await cubit.setThemeMode('light');
      expect(cubit.state.settings.themeMode, 'light');
      expect(repo.localStore['themeMode'], 'light');

      await cubit.setThemeMode('bogus');
      expect(cubit.state.settings.themeMode, 'system');
      expect(repo.localStore['themeMode'], 'system');

      await repo.updateLocalPreferences({'themeMode': 'dark'});
      await repo.clearLocalPreferences();
      expect(repo.localStore['themeMode'], 'dark');

      await cubit.close();
    });
  });

  group('Dark Theme Widget Integration', () {
    testWidgets(
      'Settings Appearance switcher toggles Dark, Light, and System modes and renders all tabs in dark mode',
      (tester) async {
        final authRepo = _FakeAuthRepo();
        final settingsRepo = _FakeSettingsRepo();
        final habitsRepo = _FakeHabitsRepo();
        final focusRepo = _FakeFocusRepo();
        final tasksRepo = _FakeTasksRepo();
        final goalsRepo = _FakeGoalsRepo();
        final notifications = _FakeNotifications();
        final settingsCubit = SettingsCubit(repo: settingsRepo);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthCubit>(create: (_) => AuthCubit(repo: authRepo)),
              BlocProvider<SettingsCubit>.value(value: settingsCubit),
              BlocProvider<HabitsCubit>(
                create: (_) => HabitsCubit(repo: habitsRepo),
              ),
              BlocProvider<FocusCubit>(
                create: (_) => FocusCubit(repo: focusRepo),
              ),
              BlocProvider<TasksCubit>(
                create: (_) => TasksCubit(
                  repo: tasksRepo,
                  notifications: notifications,
                ),
              ),
              BlocProvider<GoalsCubit>(
                create: (_) => GoalsCubit(repo: goalsRepo),
              ),
            ],
            child: BlocSelector<SettingsCubit, SettingsState, ThemeMode>(
              selector: (state) => AppTheme.parseMode(state.settings.themeMode),
              builder: (context, themeMode) {
                return MaterialApp(
                  theme: materialLightTheme,
                  darkTheme: materialDarkTheme,
                  themeMode: themeMode,
                  onGenerateRoute: onGenerateRoutes,
                  builder: (context, child) {
                    App.init(context);
                    return child ?? const SizedBox.shrink();
                  },
                  home: const HomeScreen(),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Navigate to Settings from Today's header.
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();

        expect(find.text('APPEARANCE'), findsOneWidget);
        expect(find.text('Theme'), findsOneWidget);

        // Switch to Dark mode.
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();

        expect(settingsCubit.state.settings.themeMode, 'dark');
        expect(AppTheme.isDark, isTrue);
        expect(AppTheme.c.background, AppColorsDark.background);
        expect(AppTheme.c.specBackground, AppColorsDark.specBackground);
        expect(AppTheme.c.emptyCell, AppColorsDark.emptyCell);

        final darkCtx = tester.element(find.text('APPEARANCE'));
        expect(Theme.of(darkCtx).brightness, Brightness.dark);

        // Pop back to HomeScreen and render Today, Tasks, Goals, and Progress tabs in dark mode.
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tasks'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Goals'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Progress'));
        await tester.pumpAndSettle();

        // Return to Today, open Settings, and switch to Light mode.
        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();

        expect(settingsCubit.state.settings.themeMode, 'light');
        expect(AppTheme.isDark, isFalse);
        expect(AppTheme.c.background, AppColors.background);

        final lightCtx = tester.element(find.text('APPEARANCE'));
        expect(Theme.of(lightCtx).brightness, Brightness.light);

        // Switch back to System mode.
        await tester.tap(find.text('System'));
        await tester.pumpAndSettle();
        expect(settingsCubit.state.settings.themeMode, 'system');

        await settingsCubit.close();
      },
    );

    testWidgets('MonthHeatmap renders cleanly in dark mode', (tester) async {
      final today = DateTime(2026, 11, 25);

      await tester.pumpWidget(
        MaterialApp(
          theme: materialLightTheme,
          darkTheme: materialDarkTheme,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: MonthHeatmap(
              color: HabitPalette.parse(HabitPalette.defaultColor),
              today: today,
              isDone: (d) => d.day == today.day,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(AppTheme.isDark, isTrue);
      expect(find.text('25'), findsOneWidget);
    });
  });
}
