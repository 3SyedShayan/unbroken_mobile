import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:navigation_history_observer/navigation_history_observer.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/core/bindings/app_core_binding.dart';
// bloc-imports-start
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
// bloc-imports-end
import 'package:unbroken_mobile/features/support/connectivity/views/widgets/network_connectivity_overlay.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/services/logging/route_logger.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class MainMobileApp extends StatelessWidget {
  const MainMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ...AppCoreBinding.providers,
        // bloc-initiate-start
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
        BlocProvider<SettingsCubit>(create: (_) => SettingsCubit()),
        BlocProvider<HabitsCubit>(create: (_) => HabitsCubit()),
        BlocProvider<FocusCubit>(create: (_) => FocusCubit()),
        BlocProvider<TasksCubit>(create: (_) => TasksCubit()),
        BlocProvider<GoalsCubit>(create: (_) => GoalsCubit()),
        BlocProvider<ActiveTaskCubit>(create: (_) => ActiveTaskCubit()),
        // bloc-initiate-end
      ],
      child: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> with WidgetsBindingObserver {
  final RouteLogger _routeLogger = RouteLogger();
  Timer? _dayBoundaryTimer;
  StreamSubscription<NotificationResponse>? _notificationTapSub;
  bool _isReconciling = false;
  bool _needsReconcileAgain = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notificationTapSub = LocalNotificationService.ins.responses.listen(
      _handleNotificationTap,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = SettingsCubit.c(context).state.settings;
      unawaited(TasksCubit.c(context).syncNotificationPreferences(settings));
      unawaited(HabitsCubit.c(context).syncNotificationPreferences(settings));
      unawaited(ActiveTaskCubit.c(context).syncNotificationPreferences(settings));
      unawaited(ActiveTaskCubit.c(context).restoreSession());
      unawaited(_checkLaunchNotification());
      _scheduleNextDayBoundary(settings);
    });
  }

  Future<void> _checkLaunchNotification() async {
    final response = await LocalNotificationService.ins
        .getLaunchNotificationResponse();
    if (!mounted || response == null) return;
    _handleNotificationTap(response);
  }

  void _handleNotificationTap(NotificationResponse response) {
    if (!mounted) return;
    if (response.actionId != null && response.actionId!.isNotEmpty) return;
    final payload = response.payload ?? '';
    if (!payload.startsWith(LocalNotificationService.habitPayloadPrefix)) {
      return;
    }
    final habitId = payload
        .substring(LocalNotificationService.habitPayloadPrefix.length)
        .trim()
        .toLowerCase();
    if (habitId.isEmpty) return;
    Habit? match;
    try {
      for (final h in HabitsCubit.c(context).state.habits) {
        if (h.id.toLowerCase() == habitId) {
          match = h;
          break;
        }
      }
    } catch (_) {
      return;
    }
    if (match != null) {
      navigator.currentState?.pushNamed(
        AppRoutes.habitDetail,
        arguments: match,
      );
    }
  }

  @override
  void dispose() {
    _dayBoundaryTimer?.cancel();
    _dayBoundaryTimer = null;
    unawaited(_notificationTapSub?.cancel());
    _notificationTapSub = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleNextDayBoundary(DaySettings settings) {
    _dayBoundaryTimer?.cancel();
    final now = DateTime.now();
    final logical = settings.logicalDay(now);
    final nextBoundary = settings.endOfLogicalDay(logical);
    var delay = nextBoundary.difference(now) + const Duration(seconds: 1);
    if (delay < const Duration(seconds: 1)) {
      delay = const Duration(seconds: 1);
    }
    _dayBoundaryTimer = Timer(delay, () {
      if (!mounted) return;
      try {
        final settingsCubit = SettingsCubit.c(context);
        settingsCubit.refreshLogicalDay();
        _reconcileTasksAndFocus(context);
        _scheduleNextDayBoundary(settingsCubit.state.settings);
      } catch (_) {}
    });
  }

  void _reconcileTasksAndFocus(BuildContext context) {
    if (_isReconciling) {
      _needsReconcileAgain = true;
      return;
    }
    try {
      final tasksCubit = TasksCubit.c(context);
      final focusCubit = FocusCubit.c(context);
      final settingsCubit = SettingsCubit.c(context);
      if (!tasksCubit.hasInitialSnapshot ||
          !focusCubit.hasInitialSnapshot ||
          !settingsCubit.hasInitialSnapshot) {
        return;
      }

      _isReconciling = true;
      unawaited(_runReconcileLoop(context));
    } catch (_) {}
  }

  Future<void> _runReconcileLoop(BuildContext context) async {
    try {
      do {
        _needsReconcileAgain = false;
        if (!context.mounted) break;
        final tasksCubit = TasksCubit.c(context);
        final focusCubit = FocusCubit.c(context);
        final settingsCubit = SettingsCubit.c(context);
        if (!tasksCubit.hasInitialSnapshot ||
            !focusCubit.hasInitialSnapshot ||
            !settingsCubit.hasInitialSnapshot) {
          break;
        }
        final settings = settingsCubit.state.settings;
        final now = DateTime.now();
        final naturalToday = settings.logicalDay(now);
        final naturalTodayKey = DaySettings.dayKey(naturalToday);
        final tomorrow = DateTime(
          naturalToday.year,
          naturalToday.month,
          naturalToday.day + 1,
        );
        final tomorrowKey = DaySettings.dayKey(tomorrow);

        await tasksCubit.migrateLegacyFocusTasks(
          focusList: focusCubit.state.focusList,
          targetDayKeys: [naturalTodayKey, tomorrowKey],
        );
        if (!context.mounted) break;
        await tasksCubit.applyDailyRollover(
          asOf: now,
          settings: settings,
          onSnapshotDayBeforeRollover: (fromDayKey, dayTasks) =>
              focusCubit.finalizeDay(
                dayKey: fromDayKey,
                tasks: dayTasks,
              ),
        );
        if (!context.mounted) break;
        // Re-read fresh settings/time after async work so an in-flight End Day
        // or 3:00 AM boundary transition cannot overwrite a locked day.
        final freshSettings = settingsCubit.state.settings;
        final freshNow = DateTime.now();
        final freshNaturalTodayKey = freshSettings.logicalDayKey(freshNow);
        final freshActiveDayKey = freshSettings.activeDayKey(freshNow);

        final activeCubit = ActiveTaskCubit.maybeOf(context);
        final activeSession = activeCubit?.state.session;
        if (activeSession != null &&
            (activeSession.dayKey == freshSettings.earlyEndedDayKey ||
                activeSession.dayKey.compareTo(freshNaturalTodayKey) < 0)) {
          unawaited(activeCubit!.stopSession());
        }
        final isFinalized =
            focusCubit.state.focusForDay(freshActiveDayKey).isFinalized;
        if (freshActiveDayKey != freshSettings.earlyEndedDayKey &&
            freshActiveDayKey.compareTo(freshNaturalTodayKey) >= 0 &&
            !isFinalized) {
          await focusCubit.syncDerivedDay(
            dayKey: freshActiveDayKey,
            tasks: tasksCubit.state.tasksForDay(freshActiveDayKey),
          );
        }
      } while (_needsReconcileAgain && context.mounted);
    } catch (_) {
    } finally {
      _isReconciling = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      try {
        unawaited(TasksCubit.c(context).flushPendingCommits());
        ActiveTaskCubit.c(context).onAppPaused();
      } catch (_) {}
      return;
    }
    if (state == AppLifecycleState.resumed) {
      // Re-trigger date / active day check on resume (e.g. overnight 3:00 AM rollover)
      setState(() {});
      try {
        SettingsCubit.c(context).onAppResumed();
        HabitsCubit.c(context).onAppResumed();
        FocusCubit.c(context).onAppResumed();
        TasksCubit.c(context).onAppResumed();
        GoalsCubit.c(context).onAppResumed();
        unawaited(ActiveTaskCubit.c(context).onAppResumed());
        _scheduleNextDayBoundary(SettingsCubit.c(context).state.settings);
        _reconcileTasksAndFocus(context);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SettingsCubit, SettingsState, ThemeMode>(
      selector: (state) => AppTheme.parseMode(state.settings.themeMode),
      builder: (context, themeMode) {
        return MaterialApp(
          title: 'Unbroken',
          debugShowCheckedModeBanner: false,
          theme: materialLightTheme,
          darkTheme: materialDarkTheme,
          themeMode: themeMode,
          navigatorKey: navigator,
          scaffoldMessengerKey: scaffoldMessengerKey,
          routes: appRoutes,
          onGenerateRoute: onGenerateRoutes,
          initialRoute: AppRoutes.splash,
          navigatorObservers: [_routeLogger, NavigationHistoryObserver()],
          builder: (context, child) {
            App.init(context);
            return MultiBlocListener(
              listeners: [
                BlocListener<ActiveTaskCubit, ActiveTaskState>(
                  listenWhen: (prev, curr) =>
                      !prev.shouldShowAlarmScreen && curr.shouldShowAlarmScreen,
                  listener: (context, state) {
                    if (!AppRoutes.taskAlarm.sameRoute()) {
                      navigator.currentState?.pushNamed(AppRoutes.taskAlarm);
                    }
                  },
                ),
                BlocListener<ActiveTaskCubit, ActiveTaskState>(
                  listenWhen: (prev, curr) =>
                      prev.pendingExternalCompletion !=
                          curr.pendingExternalCompletion &&
                      curr.pendingExternalCompletion != null,
                  listener: (context, state) {
                    final pending = state.pendingExternalCompletion;
                    if (pending == null) return;
                    final settings = SettingsCubit.c(context).state.settings;
                    unawaited(
                      TasksCubit.c(context).completeTaskById(
                        taskId: pending.taskId,
                        settings: settings,
                        activeDayKey: pending.dayKey,
                      ),
                    );
                    ActiveTaskCubit.c(context).clearPendingExternalCompletion();
                  },
                ),
                BlocListener<TasksCubit, TasksState>(
                  listenWhen: (prev, curr) =>
                      prev.tasks != curr.tasks || prev.fetch != curr.fetch,
                  listener: (context, tasksState) {
                    final activeCubit = ActiveTaskCubit.c(context);
                    final session = activeCubit.state.session;
                    if (session != null) {
                      activeCubit.syncWithTasks(
                        dayKey: session.dayKey,
                        tasks: tasksState.tasksForDay(session.dayKey),
                      );
                    }
                    _reconcileTasksAndFocus(context);
                  },
                ),
                BlocListener<FocusCubit, FocusState>(
                  listenWhen: (prev, curr) =>
                      prev.focusList != curr.focusList ||
                      prev.fetch != curr.fetch,
                  listener: (context, _) => _reconcileTasksAndFocus(context),
                ),
                BlocListener<SettingsCubit, SettingsState>(
                  listenWhen: (prev, curr) =>
                      prev.settings != curr.settings ||
                      prev.currentDayKey != curr.currentDayKey,
                  listener: (context, settingsState) {
                    unawaited(
                      TasksCubit.c(context).syncNotificationPreferences(
                        settingsState.settings,
                      ),
                    );
                    unawaited(
                      HabitsCubit.c(context).syncNotificationPreferences(
                        settingsState.settings,
                      ),
                    );
                    unawaited(
                      ActiveTaskCubit.c(context).syncNotificationPreferences(
                        settingsState.settings,
                      ),
                    );
                    _scheduleNextDayBoundary(settingsState.settings);
                    _reconcileTasksAndFocus(context);
                  },
                ),
              ],
              child: NetworkConnectivityOverlay(
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }
}
