import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/misc/app_badge.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';
import 'package:unbroken_mobile/shared/widgets/forms/chips/app_choice_chip.dart';

/// Opens the expanded live controls sheet for the currently active task.
Future<void> showActiveTaskControlsSheet(
  BuildContext context, {
  required VoidCallback onMarkDone,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _ActiveTaskControlsBody(onMarkDone: onMarkDone),
  );
}

class _ActiveTaskControlsBody extends StatelessWidget {
  final VoidCallback onMarkDone;

  const _ActiveTaskControlsBody({required this.onMarkDone});

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return BlocBuilder<ActiveTaskCubit, ActiveTaskState>(
      builder: (context, state) {
        final session = state.session;
        if (session == null) {
          return AppModalBase(
            title: 'No active task',
            actions: [
              AppButton(
                label: 'Close',
                style: .creamy,
                borderRadius: .rounded,
                mainAxisSize: .max,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          );
        }

        final now = state.effectiveNow;
        final isTimed = session.isTimed;
        final progress = session.progress(now);
        final timeDisplay = isTimed
            ? ActiveTaskSession.formatCountdown(session.remainingDuration(now))
            : ActiveTaskSession.formatElapsed(session.elapsedDuration(now));

        final String statusLabel;
        final AppBadgeVariant badgeVariant;
        if (session.hasCompleted) {
          statusLabel = 'TIME\'S UP';
          badgeVariant = AppBadgeVariant.warning;
        } else if (session.isPaused) {
          statusLabel = 'PAUSED';
          badgeVariant = AppBadgeVariant.neutral;
        } else {
          statusLabel = 'NOW DOING';
          badgeVariant = AppBadgeVariant.accent;
        }

        final String subtitleLine;
        if (session.hasCompleted) {
          subtitleLine = 'Timer completed — mark done or add more time';
        } else if (isTimed && session.isPaused) {
          subtitleLine = 'Countdown paused';
        } else if (isTimed && session.targetEndAt != null) {
          subtitleLine =
              'Ends at ${DateFormat('h:mm a').format(session.targetEndAt!)}';
        } else {
          subtitleLine = 'Elapsed since ${DateFormat('h:mm a').format(session.startedAt)}';
        }

        return AppModalBase(
          icon: Icon(
            isTimed ? LucideIcons.timer : LucideIcons.play,
            color: AppTheme.c.accent,
          ),
          title: session.taskTitle,
          subtitle: subtitleLine,
          headerTrailing: AppBadge(
            label: statusLabel,
            variant: badgeVariant,
            showDot: !session.isPaused && !session.hasCompleted,
          ),
          scrollable: true,
          actions: [
            AppButton(
              label: 'Mark Task Done',
              icon: LucideIcons.check,
              style: .success,
              size: .medium,
              borderRadius: .rounded,
              mainAxisSize: .max,
              onTap: () {
                HapticFeedback.mediumImpact();
                Navigator.of(context).pop();
                onMarkDone();
              },
            ),
            AppButton(
              label: 'Stop Doing',
              icon: LucideIcons.square,
              style: .creamy,
              size: .medium,
              borderRadius: .rounded,
              mainAxisSize: .max,
              onTap: () {
                HapticFeedback.lightImpact();
                ActiveTaskCubit.c(context).stopSession();
                Navigator.of(context).pop();
              },
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _TimerDisplayCard(
                timeDisplay: timeDisplay,
                isTimed: isTimed,
                progress: progress,
                hasCompleted: session.hasCompleted,
              ),
              Space.y.t16,
              if (isTimed) ...[
                _TimedQuickControls(
                  isPaused: session.isPaused,
                  hasCompleted: session.hasCompleted,
                  onTogglePause: () {
                    HapticFeedback.selectionClick();
                    final cubit = ActiveTaskCubit.c(context);
                    if (session.isPaused) {
                      cubit.resumeTimer();
                    } else {
                      cubit.pauseTimer();
                    }
                  },
                  onExtend: (mins) {
                    HapticFeedback.selectionClick();
                    ActiveTaskCubit.c(context).extendTimer(
                      Duration(minutes: mins),
                    );
                  },
                ),
                Space.y.t16,
                Text(
                  'ON TIMER COMPLETE',
                  style: AppText.l1b.cl(AppTheme.c.subText).copyWith(
                    letterSpacing: 0.7,
                  ),
                ),
                Space.y.t08,
                Wrap(
                  spacing: SpaceToken.t08,
                  runSpacing: SpaceToken.t08,
                  children: [
                    AppChoiceChip(
                      avatar: const Icon(LucideIcons.bell),
                      label: const Text('Notification'),
                      selected:
                          session.completionAlert ==
                          TimerCompletionAlert.notification,
                      selectedColor: AppTheme.c.accent,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        ActiveTaskCubit.c(context).updateCompletionAlert(
                          TimerCompletionAlert.notification,
                        );
                      },
                    ),
                    AppChoiceChip(
                      avatar: const Icon(LucideIcons.alarm_clock),
                      label: const Text('Alarm'),
                      selected:
                          session.completionAlert == TimerCompletionAlert.alarm,
                      selectedColor: AppTheme.c.accent,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        ActiveTaskCubit.c(context).updateCompletionAlert(
                          TimerCompletionAlert.alarm,
                        );
                      },
                    ),
                  ],
                ),
              ] else ...[
                Text(
                  'ADD A TIMER',
                  style: AppText.l1b.cl(AppTheme.c.subText).copyWith(
                    letterSpacing: 0.7,
                  ),
                ),
                Space.y.t08,
                Wrap(
                  spacing: SpaceToken.t08,
                  runSpacing: SpaceToken.t08,
                  children: [
                    for (final mins in const [15, 25, 30, 45, 60])
                      AppChoiceChip(
                        label: Text('+${mins}m'),
                        selected: false,
                        selectedColor: AppTheme.c.accent,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          ActiveTaskCubit.c(context).extendTimer(
                            Duration(minutes: mins),
                          );
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TimerDisplayCard extends StatelessWidget {
  final String timeDisplay;
  final bool isTimed;
  final double progress;
  final bool hasCompleted;

  const _TimerDisplayCard({
    required this.timeDisplay,
    required this.isTimed,
    required this.progress,
    required this.hasCompleted,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = hasCompleted ? AppTheme.c.warning : AppTheme.c.accent;
    return Container(
      padding: Space.sym(SpaceToken.t20, SpaceToken.t20),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: AppProps.radiusXl.radius(),
        border: Border.all(color: AppTheme.c.border),
      ),
      child: Column(
        children: [
          Text(
            timeDisplay,
            style: AppText.heroStat.cl(AppTheme.c.text).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Space.y.t04,
          Text(
            isTimed
                ? (hasCompleted ? 'Timer finished' : 'remaining')
                : 'elapsed',
            style: AppText.b2.cl(AppTheme.c.subText),
          ),
          if (isTimed) ...[
            Space.y.t16,
            ClipRRect(
              borderRadius: AppProps.radiusPill.radius(),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppTheme.c.emptyCell,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimedQuickControls extends StatelessWidget {
  final bool isPaused;
  final bool hasCompleted;
  final VoidCallback onTogglePause;
  final ValueChanged<int> onExtend;

  const _TimedQuickControls({
    required this.isPaused,
    required this.hasCompleted,
    required this.onTogglePause,
    required this.onExtend,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Wrap(
      spacing: SpaceToken.t08,
      runSpacing: SpaceToken.t08,
      children: [
        if (!hasCompleted)
          AppChoiceChip(
            avatar: Icon(isPaused ? LucideIcons.play : LucideIcons.pause),
            label: Text(isPaused ? 'Resume' : 'Pause'),
            selected: isPaused,
            selectedColor: AppTheme.c.accent,
            onSelected: (_) => onTogglePause(),
          ),
        AppChoiceChip(
          avatar: const Icon(LucideIcons.plus),
          label: const Text('5m'),
          selected: false,
          selectedColor: AppTheme.c.accent,
          onSelected: (_) => onExtend(5),
        ),
        AppChoiceChip(
          avatar: const Icon(LucideIcons.plus),
          label: const Text('15m'),
          selected: false,
          selectedColor: AppTheme.c.accent,
          onSelected: (_) => onExtend(15),
        ),
      ],
    );
  }
}
