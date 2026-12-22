import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/headless/app_touch.dart';

/// Docked compact bar displayed above the bottom navigation bar whenever the
/// user has a task marked as "Currently Doing".
class ActiveTaskBanner extends StatelessWidget {
  final VoidCallback onTapBanner;
  final VoidCallback onMarkDone;

  const ActiveTaskBanner({
    super.key,
    required this.onTapBanner,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final cubit = ActiveTaskCubit.maybeOf(context);
    if (cubit == null) return const SizedBox.shrink();

    return BlocBuilder<ActiveTaskCubit, ActiveTaskState>(
      builder: (context, state) {
        final session = state.session;
        return AnimatedSwitcher(
          duration: AppProps.medium,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => SizeTransition(
            sizeFactor: animation,
            alignment: Alignment.bottomCenter,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: session == null
              ? const SizedBox.shrink(key: ValueKey('active_banner_empty'))
              : _BannerCard(
                  key: ValueKey('active_banner_${session.taskId}'),
                  session: session,
                  now: state.effectiveNow,
                  onTap: onTapBanner,
                  onTogglePause: () {
                    HapticFeedback.selectionClick();
                    if (session.isPaused) {
                      ActiveTaskCubit.c(context).resumeTimer();
                    } else {
                      ActiveTaskCubit.c(context).pauseTimer();
                    }
                  },
                  onMarkDone: () {
                    HapticFeedback.mediumImpact();
                    onMarkDone();
                  },
                ),
        );
      },
    );
  }
}

class _BannerCard extends StatelessWidget {
  final ActiveTaskSession session;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onTogglePause;
  final VoidCallback onMarkDone;

  const _BannerCard({
    super.key,
    required this.session,
    required this.now,
    required this.onTap,
    required this.onTogglePause,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final isTimed = session.isTimed;
    final accent = session.hasCompleted ? AppTheme.c.warning : AppTheme.c.accent;
    final progress = session.progress(now);
    final timeLabel = isTimed
        ? (session.hasCompleted
              ? '00:00'
              : ActiveTaskSession.formatCountdown(
                  session.remainingDuration(now),
                ))
        : ActiveTaskSession.formatElapsed(session.elapsedDuration(now));

    final statusText = session.hasCompleted
        ? 'TIME\'S UP'
        : (session.isPaused ? 'PAUSED' : 'NOW DOING');

    return Padding(
      padding: Space.only(0, SpaceToken.t12, SpaceToken.t08, SpaceToken.t12),
      child: AppTouch(
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
                child: Row(
                  children: [
                    _LiveStatusDot(
                      color: accent,
                      isPaused: session.isPaused,
                    ),
                    Space.x.t08,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                statusText,
                                style: AppText.l1b.cl(accent).copyWith(
                                  fontSize: 9.5,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              if (isTimed &&
                                  session.completionAlert ==
                                      TimerCompletionAlert.alarm) ...[
                                Space.x.t04,
                                Icon(
                                  LucideIcons.alarm_clock,
                                  size: 10,
                                  color: accent,
                                ),
                              ],
                            ],
                          ),
                          Text(
                            session.taskTitle,
                            style: AppText.b2b.cl(AppTheme.c.text),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Space.x.t08,
                    Container(
                      padding: Space.sym(SpaceToken.t08, SpaceToken.t04),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: AppProps.radiusMd.radius(),
                      ),
                      child: Text(
                        timeLabel,
                        style: AppText.l1b.cl(accent).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (isTimed && !session.hasCompleted) ...[
                      Space.x.t04,
                      _CompactBannerAction(
                        icon: session.isPaused
                            ? LucideIcons.play
                            : LucideIcons.pause,
                        tooltip: session.isPaused ? 'Resume' : 'Pause',
                        color: AppTheme.c.text,
                        background: AppTheme.c.subBackground,
                        onTap: onTogglePause,
                      ),
                    ],
                    Space.x.t04,
                    _CompactBannerAction(
                      icon: LucideIcons.check,
                      tooltip: 'Mark task done',
                      color: AppTheme.c.onAccent,
                      background: AppTheme.c.success,
                      onTap: onMarkDone,
                    ),
                  ],
                ),
              ),
              if (isTimed)
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 3,
                  backgroundColor: AppTheme.c.emptyCell,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveStatusDot extends StatelessWidget {
  final Color color;
  final bool isPaused;

  const _LiveStatusDot({required this.color, required this.isPaused});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: isPaused ? 0.1 : 0.18),
      ),
      child: Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isPaused ? color.withValues(alpha: 0.5) : color,
          ),
        ),
      ),
    );
  }
}

class _CompactBannerAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const _CompactBannerAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AppTouch(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppProps.radiusMd.radius(),
          ),
          child: Center(
            child: Icon(icon, size: 15, color: color),
          ),
        ),
      ),
    );
  }
}
