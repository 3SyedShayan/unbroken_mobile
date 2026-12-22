import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/domain/unfinished_tasks_action.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:unbroken_mobile/shared/widgets/core/header/app_page_header.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_account_card.dart';
part 'widgets/_app_version_footer.dart';
part 'widgets/_day_timing_section.dart';
part 'widgets/_notification_tiles.dart';
part 'widgets/_notifications_section.dart';
part 'widgets/_preferences_section.dart';
part 'widgets/_theme_mode_tile.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context);

    return Screen(
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              const AppPageHeader.page(title: 'Settings'),
              Expanded(
                child: BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, authState) {
                    final user = authState.user;
                    final docId = user?.firestoreDocumentId ?? user?.uid;

                    return BlocBuilder<SettingsCubit, SettingsState>(
                      builder: (context, settingsState) {
                        final settings = settingsState.settings;

                        return ListView(
                          padding: Space.h.t20,
                          children: [
                            Space.y.t08,
                            _AccountCard(
                              userEmail: user?.email,
                              displayName: user?.displayName,
                              photoUrl: user?.photoUrl,
                              syncState: authState.syncState,
                              onSignOut: () => screenState.signOut(context),
                            ),
                            Space.y.t20,
                            _ThemeModeSection(
                              themeMode: settings.themeMode,
                              onChanged: (mode) =>
                                  SettingsCubit.c(context).setThemeMode(mode),
                            ),
                            Space.y.t20,
                            _DayTimingSection(
                              dayEndHour: settings.dayEndHour,
                              atRiskHours: settings.atRiskWindowHours,
                              sleepTimeMinutes: settings.sleepTimeMinutes,
                              wakeTimeMinutes: settings.wakeTimeMinutes,
                              onDayEndChanged: (hour) => SettingsCubit.c(
                                context,
                              ).setDayEndHour(hour, docId),
                              onAtRiskChanged: (hours) => SettingsCubit.c(
                                context,
                              ).setAtRiskWindowHours(hours, docId),
                              onSleepTimeChanged: (mins) => SettingsCubit.c(
                                context,
                              ).setSleepTimeMinutes(mins, docId),
                              onWakeTimeChanged: (mins) => SettingsCubit.c(
                                context,
                              ).setWakeTimeMinutes(mins, docId),
                            ),
                            Space.y.t20,
                            _NotificationsSection(settings: settings),
                            Space.y.t20,
                            _PreferencesSection(
                              settings: settings,
                              docId: docId,
                            ),
                            Space.y.t24,
                            const Center(child: _AppVersionFooter()),
                            Space.y.t24,
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
