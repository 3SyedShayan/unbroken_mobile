import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

Future<void> showTaskScheduleSheet(
  BuildContext context, {
  required UpcomingTask task,
  required List<UpcomingTask> dayTasks,
  required String dayKey,
  required DateTime now,
  required DaySettings settings,
  required bool isPlanningTomorrow,
  int? initialStartMinutes,
  required void Function({
    required int startMinutes,
    int? estimatedMinutes,
    required bool notifyAtStart,
  })
  onSave,
  void Function({
    required int startMinutes,
    int? estimatedMinutes,
    required bool notifyAtStart,
    required List<AutoFillAssignment> shifts,
  })?
  onSaveWithShift,
  VoidCallback? onClearSchedule,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _TaskScheduleSheet(
      task: task,
      dayTasks: dayTasks,
      dayKey: dayKey,
      now: now,
      settings: settings,
      isPlanningTomorrow: isPlanningTomorrow,
      initialStartMinutes: initialStartMinutes,
      onSave: onSave,
      onSaveWithShift: onSaveWithShift,
      onClearSchedule: onClearSchedule,
    ),
  );
}

class _TaskScheduleSheet extends StatefulWidget {
  final UpcomingTask task;
  final List<UpcomingTask> dayTasks;
  final String dayKey;
  final DateTime now;
  final DaySettings settings;
  final bool isPlanningTomorrow;
  final int? initialStartMinutes;
  final void Function({
    required int startMinutes,
    int? estimatedMinutes,
    required bool notifyAtStart,
  })
  onSave;
  final void Function({
    required int startMinutes,
    int? estimatedMinutes,
    required bool notifyAtStart,
    required List<AutoFillAssignment> shifts,
  })?
  onSaveWithShift;
  final VoidCallback? onClearSchedule;

  const _TaskScheduleSheet({
    required this.task,
    required this.dayTasks,
    required this.dayKey,
    required this.now,
    required this.settings,
    required this.isPlanningTomorrow,
    this.initialStartMinutes,
    required this.onSave,
    this.onSaveWithShift,
    this.onClearSchedule,
  });

  @override
  State<_TaskScheduleSheet> createState() => _TaskScheduleSheetState();
}

class _TaskScheduleSheetState extends State<_TaskScheduleSheet> {
  static const List<int> _durationPresets = [15, 30, 45, 60, 90, 120];
  static const List<int> _anchorMinutes = [
    9 * 60,
    12 * 60,
    14 * 60,
    17 * 60,
    20 * 60,
  ];

  late int _startMinutes;
  int? _estimatedMinutes;
  late bool _notifyAtStart;
  late final bool _isReschedulingPassed;
  int? _previousStartMinutes;

  @override
  void initState() {
    super.initState();
    _previousStartMinutes = DaySchedulePlanner.sanitizeStartMinutes(
      widget.task.scheduledStartMinutes,
    );
    _isReschedulingPassed = DaySchedulePlanner.isBlockPassed(
      task: widget.task,
      now: widget.now,
      settings: widget.settings,
      isPlanningTomorrow: widget.isPlanningTomorrow,
    );
    final preferred =
        DaySchedulePlanner.sanitizeStartMinutes(widget.initialStartMinutes) ??
        _previousStartMinutes ??
        DaySchedulePlanner.nextQuickSlotMinutes(
          now: widget.now,
          isPlanningTomorrow: widget.isPlanningTomorrow,
          tomorrowDefaultStartMinutes: widget.settings.wakeTimeMinutes,
        );
    final isAlreadyScheduled = _previousStartMinutes != null;
    final globalEnabled =
        widget.settings.effectiveScheduledTaskNotificationsEnabled;
    _estimatedMinutes = TaskEstimate.sanitize(widget.task.estimatedMinutes);
    _notifyAtStart = !globalEnabled
        ? false
        : ((isAlreadyScheduled && !_isReschedulingPassed)
            ? widget.task.reminderAt != null
            : true);

    final dur =
        _estimatedMinutes ?? DaySchedulePlanner.defaultBlockDurationMinutes;
    if (_isReschedulingPassed && widget.initialStartMinutes == null) {
      final nextQuick = DaySchedulePlanner.nextQuickSlotMinutes(
        now: widget.now,
        isPlanningTomorrow: false,
      );
      _startMinutes =
          DaySchedulePlanner.findNextFreeSlot(
            dayTasks: widget.dayTasks,
            fromWallMinutes: nextQuick,
            durationMinutes: dur,
            now: widget.now,
            settings: widget.settings,
            isPlanningTomorrow: false,
            excludeTaskId: widget.task.id,
            respectSleepLimit: true,
          ) ??
          DaySchedulePlanner.findNextFreeSlot(
            dayTasks: widget.dayTasks,
            fromWallMinutes: nextQuick,
            durationMinutes: dur,
            now: widget.now,
            settings: widget.settings,
            isPlanningTomorrow: false,
            excludeTaskId: widget.task.id,
          ) ??
          preferred;
    } else if (widget.initialStartMinutes == null && !isAlreadyScheduled) {
      _startMinutes =
          DaySchedulePlanner.findNextFreeSlot(
            dayTasks: widget.dayTasks,
            fromWallMinutes: preferred,
            durationMinutes: dur,
            now: widget.now,
            settings: widget.settings,
            isPlanningTomorrow: widget.isPlanningTomorrow,
            excludeTaskId: widget.task.id,
          ) ??
          preferred;
    } else {
      _startMinutes = preferred;
    }
  }

  List<({int minutes, String label})> get _startTimePresets {
    final seen = <int>{};
    final result = <({int minutes, String label})>[];

    void addPreset(int minutes, String label) {
      final safe = DaySchedulePlanner.sanitizeStartMinutes(minutes);
      if (safe == null || !seen.add(safe)) return;
      if (DaySchedulePlanner.isInPast(
        startMinutes: safe,
        now: widget.now,
        settings: widget.settings,
        isPlanningTomorrow: widget.isPlanningTomorrow,
      )) {
        return;
      }
      result.add((minutes: safe, label: label));
    }

    final nextSlot = DaySchedulePlanner.nextQuickSlotMinutes(
      now: widget.now,
      isPlanningTomorrow: widget.isPlanningTomorrow,
      tomorrowDefaultStartMinutes: widget.settings.wakeTimeMinutes,
    );
    addPreset(nextSlot, 'Next · ${DaySchedulePlanner.formatTimeOfDay(nextSlot)}');

    final nextHour = (((widget.now.hour + 1) % 24) * 60);
    if (!widget.isPlanningTomorrow) {
      addPreset(nextHour, DaySchedulePlanner.formatTimeOfDay(nextHour));
    }

    for (final anchor in _anchorMinutes) {
      addPreset(anchor, DaySchedulePlanner.formatTimeOfDay(anchor));
    }

    return result;
  }

  Future<void> _pickCustomTime() async {
    final initial = TimeOfDay(
      hour: _startMinutes ~/ 60,
      minute: _startMinutes % 60,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null && mounted) {
      setState(() {
        _startMinutes = (picked.hour * 60) + picked.minute;
      });
    }
  }

  void _ensureNotificationPermissions() {
    unawaited(LocalNotificationService.ins.requestPermissions());
    unawaited(
      LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
    );
  }

  void _toggleNotify(bool value) {
    if (!widget.settings.effectiveScheduledTaskNotificationsEnabled) return;
    if (value) {
      _ensureNotificationPermissions();
    }
    setState(() => _notifyAtStart = value);
  }

  void _submit() {
    if (_notifyAtStart) {
      _ensureNotificationPermissions();
    }
    widget.onSave(
      startMinutes: _startMinutes,
      estimatedMinutes: _estimatedMinutes,
      notifyAtStart: _notifyAtStart,
    );
    Navigator.pop(context);
  }

  void _submitWithShift(ShiftChainResult chain) {
    if (widget.onSaveWithShift == null) return;
    if (_notifyAtStart) {
      _ensureNotificationPermissions();
    }
    widget.onSaveWithShift!(
      startMinutes: _startMinutes,
      estimatedMinutes: _estimatedMinutes,
      notifyAtStart: _notifyAtStart,
      shifts: chain.shifts,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final presets = _startTimePresets;
    final isPresetSelected = presets.any((p) => p.minutes == _startMinutes);
    final hasExistingSchedule =
        DaySchedulePlanner.sanitizeStartMinutes(
          widget.task.scheduledStartMinutes,
        ) !=
        null;
    final previewRange = DaySchedulePlanner.formatTimeRange(
      startMinutes: _startMinutes,
      estimatedMinutes: _estimatedMinutes,
    );
    final startLabel = DaySchedulePlanner.formatTimeOfDay(_startMinutes);

    final effectiveDur =
        _estimatedMinutes ?? DaySchedulePlanner.defaultBlockDurationMinutes;
    final isPast = DaySchedulePlanner.isInPast(
      startMinutes: _startMinutes,
      now: widget.now,
      settings: widget.settings,
      isPlanningTomorrow: widget.isPlanningTomorrow,
    );
    final conflict = isPast
        ? null
        : DaySchedulePlanner.findConflict(
            dayTasks: widget.dayTasks,
            startMinutes: _startMinutes,
            durationMinutes: effectiveDur,
            dayEndHour: widget.settings.dayEndHour,
            excludeTaskId: widget.task.id,
          );
    final nextFree = (isPast || conflict != null)
        ? DaySchedulePlanner.findNextFreeSlot(
            dayTasks: widget.dayTasks,
            fromWallMinutes: isPast
                ? DaySchedulePlanner.nextQuickSlotMinutes(
                    now: widget.now,
                    isPlanningTomorrow: false,
                  )
                : _startMinutes,
            durationMinutes: effectiveDur,
            now: widget.now,
            settings: widget.settings,
            isPlanningTomorrow: widget.isPlanningTomorrow,
            excludeTaskId: widget.task.id,
          )
        : null;
    final shiftChain = (conflict != null && widget.onSaveWithShift != null)
        ? DaySchedulePlanner.computeShiftChain(
            dayTasks: widget.dayTasks,
            anchorTaskId: widget.task.id,
            newStartMinutes: _startMinutes,
            newDurationMinutes: effectiveDur,
            settings: widget.settings,
          )
        : null;
    final isSleepZone =
        !isPast &&
        conflict == null &&
        DaySchedulePlanner.overlapsSleepTime(
          startMinutes: _startMinutes,
          durationMinutes: effectiveDur,
          settings: widget.settings,
        );
    final canSave = !isPast && conflict == null;

    return AppModalBase(
      icon: Icon(LucideIcons.calendar_clock, color: AppTheme.c.accent),
      title: _isReschedulingPassed ? 'Reschedule Task' : 'Schedule Task',
      subtitle: widget.task.title,
      scrollable: true,
      actions: [
        AppButton(
          label: _isReschedulingPassed ? 'Reschedule Task' : 'Save Schedule',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          state: canSave ? .def : .disabled,
          onTap: _submit,
        ),
        if (hasExistingSchedule && widget.onClearSchedule != null)
          AppButton(
            label: 'Remove from timeline',
            style: .creamy,
            size: .small,
            mainAxisSize: .max,
            onTap: () {
              widget.onClearSchedule!();
              Navigator.pop(context);
            },
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _PreviewBanner(
            rangeLabel: previewRange,
            estimatedMinutes: _estimatedMinutes,
            onTapTime: _pickCustomTime,
          ),
          if (_isReschedulingPassed &&
              _previousStartMinutes != null &&
              !isPast &&
              conflict == null) ...[
            Space.y.t12,
            _MissedScheduleBanner(
              previousRange: DaySchedulePlanner.formatTimeRange(
                startMinutes: _previousStartMinutes!,
                estimatedMinutes: widget.task.estimatedMinutes,
              ),
            ),
          ],
          if (isPast || conflict != null || isSleepZone) ...[
            Space.y.t12,
            _ScheduleStatusBanner(
              isPast: isPast,
              conflict: conflict,
              isSleepZone: isSleepZone,
              sleepWindowLabel: DaySchedulePlanner.formatSleepWindow(
                widget.settings,
              ),
              nextFreeMinutes: nextFree,
              shiftChain: shiftChain,
              onMoveToNextFree: nextFree == null
                  ? null
                  : () => setState(() => _startMinutes = nextFree),
              onShiftLater: shiftChain == null
                  ? null
                  : () => _submitWithShift(shiftChain),
            ),
          ],
          Space.y.t16,
          Text(
            'START TIME',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Wrap(
            spacing: SpaceToken.t08,
            runSpacing: SpaceToken.t08,
            children: [
              for (final preset in presets)
                _ChoiceChip(
                  label: preset.label,
                  isSelected: _startMinutes == preset.minutes,
                  onTap: () => setState(() => _startMinutes = preset.minutes),
                ),
              _ChoiceChip(
                label: !isPresetSelected ? 'Custom · $startLabel' : 'Custom…',
                icon: Icons.access_time_rounded,
                isSelected: !isPresetSelected,
                onTap: _pickCustomTime,
              ),
            ],
          ),
          Space.y.t16,
          Text(
            'DURATION (OPTIONAL)',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Wrap(
            spacing: SpaceToken.t08,
            runSpacing: SpaceToken.t08,
            children: [
              for (final mins in _durationPresets)
                _ChoiceChip(
                  label: TaskEstimate.format(mins),
                  isSelected: _estimatedMinutes == mins,
                  onTap: () => setState(() {
                    _estimatedMinutes = _estimatedMinutes == mins ? null : mins;
                  }),
                ),
            ],
          ),
          Space.y.t16,
          _NotifyToggleCard(
            enabled: _notifyAtStart,
            globallyEnabled:
                widget.settings.effectiveScheduledTaskNotificationsEnabled,
            masterEnabled: widget.settings.notificationsEnabled,
            startTimeLabel: startLabel,
            onChanged: _toggleNotify,
          ),
        ],
      ),
    );
  }
}

class _MissedScheduleBanner extends StatelessWidget {
  final String previousRange;

  const _MissedScheduleBanner({required this.previousRange});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final tone = AppTheme.c.error;
    return Container(
      width: double.infinity,
      padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: AppProps.radiusLg.radius(),
        border: Border.all(color: tone.withValues(alpha: 0.35), width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.history_rounded, size: 16, color: tone),
          Space.x.t08,
          Expanded(
            child: Text(
              'Missed $previousRange · Pick a new time',
              style: AppText.b2b.cl(tone),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleStatusBanner extends StatelessWidget {
  final bool isPast;
  final UpcomingTask? conflict;
  final bool isSleepZone;
  final String sleepWindowLabel;
  final int? nextFreeMinutes;
  final ShiftChainResult? shiftChain;
  final VoidCallback? onMoveToNextFree;
  final VoidCallback? onShiftLater;

  const _ScheduleStatusBanner({
    required this.isPast,
    required this.conflict,
    required this.isSleepZone,
    required this.sleepWindowLabel,
    required this.nextFreeMinutes,
    required this.shiftChain,
    required this.onMoveToNextFree,
    required this.onShiftLater,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final isError = isPast || conflict != null;
    final tone = isError ? AppTheme.c.error : AppTheme.c.warning;
    final IconData icon;
    final String message;

    if (isPast) {
      icon = Icons.history_rounded;
      message = 'That time has already passed today.';
    } else if (conflict != null) {
      icon = Icons.event_busy_rounded;
      final range = DaySchedulePlanner.formatTimeRange(
        startMinutes: conflict!.scheduledStartMinutes!,
        estimatedMinutes: conflict!.estimatedMinutes,
      );
      message = 'Overlaps with "${conflict!.title}" ($range)';
    } else {
      icon = Icons.bedtime_rounded;
      message =
          'During your sleep schedule ($sleepWindowLabel) — you can still schedule it.';
    }

    return Container(
      width: double.infinity,
      padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: AppProps.radiusLg.radius(),
        border: Border.all(color: tone.withValues(alpha: 0.35), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: tone),
              Space.x.t08,
              Expanded(
                child: Text(message, style: AppText.b2b.cl(tone)),
              ),
            ],
          ),
          if (onMoveToNextFree != null || onShiftLater != null) ...[
            Space.y.t08,
            Wrap(
              spacing: SpaceToken.t08,
              runSpacing: SpaceToken.t08,
              children: [
                if (onMoveToNextFree != null && nextFreeMinutes != null)
                  _ResolutionActionPill(
                    label: isPast
                        ? 'Use ${DaySchedulePlanner.formatTimeOfDay(nextFreeMinutes!)}'
                        : 'Move to ${DaySchedulePlanner.formatTimeOfDay(nextFreeMinutes!)}',
                    color: AppTheme.c.accent,
                    onTap: onMoveToNextFree!,
                  ),
                if (onShiftLater != null && shiftChain != null)
                  _ResolutionActionPill(
                    label:
                        'Shift later (+${TaskEstimate.format(shiftChain!.deltaMinutes)})',
                    color: AppTheme.c.text,
                    onTap: onShiftLater!,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ResolutionActionPill extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ResolutionActionPill({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t08, SpaceToken.t04),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: AppProps.radiusMd.radius(),
          border: Border.all(color: color.withValues(alpha: 0.45), width: 1),
        ),
        child: Text(label, style: AppText.l1b.cl(color)),
      ),
    );
  }
}

class _PreviewBanner extends StatelessWidget {
  final String rangeLabel;
  final int? estimatedMinutes;
  final VoidCallback onTapTime;

  const _PreviewBanner({
    required this.rangeLabel,
    required this.estimatedMinutes,
    required this.onTapTime,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;
    return GestureDetector(
      onTap: onTapTime,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: AppProps.radiusLg.radius(),
          border: Border.all(
            color: accent.withValues(alpha: 0.30),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.calendar_clock, size: 18, color: accent),
            Space.x.t12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(rangeLabel, style: AppText.b1b.cl(AppTheme.c.text)),
                  Text(
                    estimatedMinutes != null
                        ? '${TaskEstimate.format(estimatedMinutes!)} block · Tap to change time'
                        : 'Tap to pick exact time',
                    style: AppText.l1.cl(AppTheme.c.subText),
                  ),
                ],
              ),
            ),
            Icon(Icons.edit_outlined, size: 16, color: accent),
          ],
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChoiceChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.c.accent.withValues(alpha: 0.14)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.c.accent : AppTheme.c.border,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: isSelected ? AppTheme.c.accent : AppTheme.c.subText,
              ),
              Space.x.t04,
            ],
            Text(
              label,
              style: (isSelected ? AppText.b2b : AppText.b2).cl(
                isSelected ? AppTheme.c.accent : AppTheme.c.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifyToggleCard extends StatelessWidget {
  final bool enabled;
  final bool globallyEnabled;
  final bool masterEnabled;
  final String startTimeLabel;
  final ValueChanged<bool> onChanged;

  const _NotifyToggleCard({
    required this.enabled,
    required this.globallyEnabled,
    required this.masterEnabled,
    required this.startTimeLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;
    final active = globallyEnabled && enabled;
    final subtitle = !globallyEnabled
        ? (masterEnabled
              ? 'Scheduled task alerts are off in Settings'
              : 'Notifications are paused in Settings')
        : (enabled ? 'Exact alert at $startTimeLabel' : 'Visual plan only');

    return GestureDetector(
      onTap: globallyEnabled ? () => onChanged(!enabled) : null,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: globallyEnabled ? 1.0 : 0.6,
        child: Container(
          padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: AppProps.radiusLg.radius(),
            border: Border.all(
              color: active ? accent.withValues(alpha: 0.35) : AppTheme.c.border,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                active
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_rounded,
                size: 18,
                color: active ? accent : AppTheme.c.subText,
              ),
              Space.x.t12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Notify me at start',
                      style: AppText.b2b.cl(AppTheme.c.text),
                    ),
                    Text(subtitle, style: AppText.l1.cl(AppTheme.c.subText)),
                  ],
                ),
              ),
              Switch.adaptive(
                value: active,
                activeTrackColor: accent,
                onChanged: globallyEnabled ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
