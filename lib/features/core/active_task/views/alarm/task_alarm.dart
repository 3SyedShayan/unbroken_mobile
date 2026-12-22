import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/services/audio/alarm_audio_service.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/misc/app_badge.dart';

/// Full-screen alarm takeover presented when an Alarm-mode active task timer
/// completes. Plays a continuous native alarm loop until the user completes
/// the task, snoozes +5 min, or stops the alarm.
class TaskAlarmScreen extends StatefulWidget {
  const TaskAlarmScreen({super.key});

  @override
  State<TaskAlarmScreen> createState() => _TaskAlarmScreenState();
}

class _TaskAlarmScreenState extends State<TaskAlarmScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final activeCubit = ActiveTaskCubit.maybeOf(context);
      if (activeCubit != null) {
        unawaited(activeCubit.startAlarmAudioIfRinging());
      }
    });
  }

  @override
  void dispose() {
    unawaited(AlarmAudioService.ins.stopAlarmLoop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Screen(
      scaffoldBackgroundColor: AppTheme.c.background,
      child: BlocBuilder<ActiveTaskCubit, ActiveTaskState>(
        builder: (context, state) {
          final session = state.session;
          final title = session?.taskTitle ?? 'Your active task';

          return SafeArea(
            child: Padding(
              padding: Space.h.t24,
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  _AlarmHeroBadge(),
                  Space.y.t24,
                  const AppBadge(
                    label: 'TIME\'S UP',
                    variant: AppBadgeVariant.accent,
                    showDot: true,
                  ),
                  Space.y.t16,
                  Text(
                    title,
                    style: AppText.h1b.cl(AppTheme.c.text),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Space.y.t08,
                  Text(
                    'Your task timer has finished. Ready to check it off?',
                    style: AppText.b1.cl(AppTheme.c.subText),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(flex: 3),
                  AppButton(
                    label: 'Mark Task Done',
                    icon: LucideIcons.check,
                    style: .success,
                    size: .large,
                    borderRadius: .rounded,
                    mainAxisSize: .max,
                    onTap: () async {
                      HapticFeedback.heavyImpact();
                      final active = ActiveTaskCubit.c(context).state.session;
                      final tasksCubit = TasksCubit.maybeOf(context);
                      final settings = SettingsCubit.c(context).state.settings;
                      ActiveTaskCubit.c(context).stopAlarm();
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                      if (active != null) {
                        await tasksCubit?.completeTaskById(
                          taskId: active.taskId,
                          settings: settings,
                          activeDayKey: active.dayKey,
                        );
                      }
                    },
                  ),
                  Space.y.t12,
                  AppButton(
                    label: 'Snooze +5 min',
                    icon: LucideIcons.alarm_clock,
                    style: .primary,
                    size: .medium,
                    borderRadius: .rounded,
                    mainAxisSize: .max,
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      ActiveTaskCubit.c(context).extendTimer(
                        const Duration(minutes: 5),
                      );
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  Space.y.t12,
                  AppButton(
                    label: 'Stop Alarm',
                    icon: LucideIcons.bell_off,
                    style: .creamy,
                    size: .medium,
                    borderRadius: .rounded,
                    mainAxisSize: .max,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      ActiveTaskCubit.c(context).stopAlarm();
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  Space.y.t24,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AlarmHeroBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accent.withValues(alpha: 0.12),
      ),
      child: Center(
        child: Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.22),
          ),
          child: Center(
            child: Icon(
              LucideIcons.alarm_clock,
              size: 38,
              color: accent,
            ),
          ),
        ),
      ),
    );
  }
}
