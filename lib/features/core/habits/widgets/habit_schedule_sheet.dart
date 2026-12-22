import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

Future<void> showHabitScheduleSheet(
  BuildContext context, {
  required String habitName,
  String emoji = '',
  required Color accentColor,
  String? excludeHabitId,
  int? initialStartMinutes,
  int? initialEstimatedMinutes,
  bool initialReminderEnabled = false,
  bool isAlreadyScheduled = false,
  required List<UpcomingTask> dayTasks,
  required List<Habit> scheduledHabits,
  Set<String> completedHabitIds = const {},
  required DateTime now,
  required DaySettings settings,
  required void Function({
    required int startMinutes,
    int? estimatedMinutes,
    required bool reminderEnabled,
  })
  onSave,
  VoidCallback? onClearSchedule,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _HabitScheduleSheet(
      habitName: habitName,
      emoji: emoji,
      accentColor: accentColor,
      excludeHabitId: excludeHabitId,
      initialStartMinutes: initialStartMinutes,
      initialEstimatedMinutes: initialEstimatedMinutes,
      initialReminderEnabled: initialReminderEnabled,
      isAlreadyScheduled: isAlreadyScheduled,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      now: now,
      settings: settings,
      onSave: onSave,
      onClearSchedule: onClearSchedule,
    ),
  );
}

class _HabitScheduleSheet extends StatefulWidget {
  final String habitName;
  final String emoji;
  final Color accentColor;
  final String? excludeHabitId;
  final int? initialStartMinutes;
  final int? initialEstimatedMinutes;
  final bool initialReminderEnabled;
  final bool isAlreadyScheduled;
  final List<UpcomingTask> dayTasks;
  final List<Habit> scheduledHabits;
  final Set<String> completedHabitIds;
  final DateTime now;
  final DaySettings settings;
  final void Function({
    required int startMinutes,
    int? estimatedMinutes,
    required bool reminderEnabled,
  })
  onSave;
  final VoidCallback? onClearSchedule;

  const _HabitScheduleSheet({
    required this.habitName,
    required this.emoji,
    required this.accentColor,
    this.excludeHabitId,
    this.initialStartMinutes,
    this.initialEstimatedMinutes,
    required this.initialReminderEnabled,
    required this.isAlreadyScheduled,
    required this.dayTasks,
    required this.scheduledHabits,
    required this.completedHabitIds,
    required this.now,
    required this.settings,
    required this.onSave,
    this.onClearSchedule,
  });

  @override
  State<_HabitScheduleSheet> createState() => _HabitScheduleSheetState();
}

class _HabitScheduleSheetState extends State<_HabitScheduleSheet> {
  static const List<int> _durationPresets = [15, 30, 45, 60, 90];
  static const List<int> _anchorMinutes = [
    7 * 60,
    9 * 60,
    12 * 60,
    17 * 60,
    20 * 60,
  ];

  late int _startMinutes;
  int? _estimatedMinutes;
  late bool _reminderEnabled;

  @override
  void initState() {
    super.initState();
    _startMinutes =
        DaySchedulePlanner.sanitizeStartMinutes(widget.initialStartMinutes) ??
        DaySchedulePlanner.sanitizeStartMinutes(
          widget.settings.wakeTimeMinutes,
        ) ??
        8 * 60;
    _estimatedMinutes = TaskEstimate.sanitize(widget.initialEstimatedMinutes);
    _reminderEnabled = widget.isAlreadyScheduled
        ? widget.initialReminderEnabled
        : widget.settings.effectiveHabitRemindersEnabled;
  }

  int get _effectiveDuration =>
      _estimatedMinutes ?? DaySchedulePlanner.defaultBlockDurationMinutes;

  Future<void> _pickTime() async {
    final initial = TimeOfDay(
      hour: _startMinutes ~/ 60,
      minute: _startMinutes % 60,
    );
    final selected = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (pickerContext, child) {
        App.init(pickerContext);
        final colorScheme = AppTheme.isDark
            ? ColorScheme.dark(
                primary: widget.accentColor,
                onPrimary: Colors.white,
                surface: AppTheme.c.specBackground,
                onSurface: AppTheme.c.text,
              )
            : ColorScheme.light(
                primary: widget.accentColor,
                onPrimary: Colors.white,
                surface: AppTheme.c.specBackground,
                onSurface: AppTheme.c.text,
              );
        return Theme(
          data: Theme.of(pickerContext).copyWith(colorScheme: colorScheme),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (selected != null && mounted) {
      setState(() {
        _startMinutes = selected.hour * 60 + selected.minute;
      });
    }
  }

  void _toggleReminder(bool value) {
    if (!widget.settings.effectiveHabitRemindersEnabled) return;
    if (value) {
      unawaited(LocalNotificationService.ins.requestPermissions());
      unawaited(
        LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
      );
    }
    setState(() => _reminderEnabled = value);
  }

  void _save() {
    final effectiveReminder =
        widget.settings.effectiveHabitRemindersEnabled && _reminderEnabled;
    if (effectiveReminder) {
      unawaited(LocalNotificationService.ins.requestPermissions());
      unawaited(
        LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
      );
    }
    widget.onSave(
      startMinutes: _startMinutes,
      estimatedMinutes: _estimatedMinutes,
      reminderEnabled: effectiveReminder,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final timeLabel = DaySchedulePlanner.formatTimeOfDay(_startMinutes);
    final rangeLabel = DaySchedulePlanner.formatTimeRange(
      startMinutes: _startMinutes,
      estimatedMinutes: _effectiveDuration,
    );
    final conflictTitle = DaySchedulePlanner.findConflictTitle(
      dayTasks: widget.dayTasks,
      startMinutes: _startMinutes,
      durationMinutes: _effectiveDuration,
      dayEndHour: widget.settings.dayEndHour,
      scheduledHabits: widget.scheduledHabits,
      completedHabitIds: widget.completedHabitIds,
      excludeHabitId: widget.excludeHabitId,
    );
    final nextFree = conflictTitle == null
        ? null
        : DaySchedulePlanner.findNextFreeSlot(
            dayTasks: widget.dayTasks,
            fromWallMinutes: _startMinutes,
            durationMinutes: _effectiveDuration,
            now: widget.now,
            settings: widget.settings,
            isPlanningTomorrow: true,
            scheduledHabits: widget.scheduledHabits,
            completedHabitIds: widget.completedHabitIds,
            excludeHabitId: widget.excludeHabitId,
          );
    final overlapsSleep = DaySchedulePlanner.overlapsSleepTime(
      startMinutes: _startMinutes,
      durationMinutes: _effectiveDuration,
      settings: widget.settings,
    );
    final displayTitle = widget.habitName.trim().isEmpty
        ? 'Daily habit'
        : (widget.emoji.trim().isNotEmpty
              ? '${widget.emoji.trim()} ${widget.habitName.trim()}'
              : widget.habitName.trim());

    final globallyEnabled = widget.settings.effectiveHabitRemindersEnabled;
    final reminderActive = globallyEnabled && _reminderEnabled;
    final reminderSubtitle = !globallyEnabled
        ? (widget.settings.notificationsEnabled
              ? 'Scheduled habit reminders are off in Settings'
              : 'Notifications are paused in Settings')
        : 'Repeats every day';

    return AppModalBase(
      icon: Icon(LucideIcons.calendar_clock, color: widget.accentColor),
      title: 'Schedule habit',
      subtitle: displayTitle,
      scrollable: true,
      actions: [
        AppButton(
          label: 'Save schedule',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          onTap: _save,
        ),
        if (widget.isAlreadyScheduled && widget.onClearSchedule != null)
          AppButton(
            label: 'Remove schedule',
            style: .creamy,
            size: .small,
            mainAxisSize: .max,
            onTap: () {
              widget.onClearSchedule!();
              Navigator.pop(context);
            },
          ),
        AppButton(
          label: 'Cancel',
          style: .creamy,
          size: .small,
          mainAxisSize: .max,
          onTap: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _TimeSummaryTile(
            accentColor: widget.accentColor,
            timeLabel: timeLabel,
            rangeLabel: rangeLabel,
            onTap: _pickTime,
          ),
          Space.y.t12,
          Wrap(
            spacing: SpaceToken.t08,
            runSpacing: SpaceToken.t08,
            children: [
              for (final anchor in _anchorMinutes)
                _ScheduleChip(
                  label: DaySchedulePlanner.formatHourLabel(anchor ~/ 60),
                  isSelected: _startMinutes == anchor,
                  accentColor: widget.accentColor,
                  onTap: () => setState(() => _startMinutes = anchor),
                ),
            ],
          ),
          if (conflictTitle != null) ...[
            Space.y.t12,
            _ConflictBanner(
              conflictTitle: conflictTitle,
              nextFreeMinutes: nextFree,
              accentColor: widget.accentColor,
              onMoveToNextFree: nextFree == null
                  ? null
                  : () => setState(() => _startMinutes = nextFree),
            ),
          ],
          if (overlapsSleep) ...[
            Space.y.t12,
            _SleepNoticeBanner(
              sleepWindowLabel: DaySchedulePlanner.formatSleepWindow(
                widget.settings,
              ),
            ),
          ],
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
                _ScheduleChip(
                  label: TaskEstimate.format(mins),
                  isSelected: _estimatedMinutes == mins,
                  accentColor: widget.accentColor,
                  onTap: () => setState(() {
                    _estimatedMinutes = _estimatedMinutes == mins ? null : mins;
                  }),
                ),
            ],
          ),
          Space.y.t16,
          GestureDetector(
            onTap: globallyEnabled
                ? () => _toggleReminder(!_reminderEnabled)
                : null,
            behavior: HitTestBehavior.opaque,
            child: Opacity(
              opacity: globallyEnabled ? 1.0 : 0.6,
              child: Container(
                padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
                decoration: BoxDecoration(
                  color: AppTheme.c.specBackground,
                  borderRadius: AppProps.radiusLg.radius(),
                  border: Border.all(color: AppTheme.c.border, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      reminderActive
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none_rounded,
                      size: 18,
                      color: reminderActive
                          ? widget.accentColor
                          : AppTheme.c.subText,
                    ),
                    Space.x.t08,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Daily reminder at $timeLabel',
                            style: AppText.b2b.cl(AppTheme.c.text),
                          ),
                          Text(
                            reminderSubtitle,
                            style: AppText.l1.cl(AppTheme.c.subText),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: reminderActive,
                      activeTrackColor: widget.accentColor,
                      onChanged: globallyEnabled ? _toggleReminder : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeSummaryTile extends StatelessWidget {
  final Color accentColor;
  final String timeLabel;
  final String rangeLabel;
  final VoidCallback onTap;

  const _TimeSummaryTile({
    required this.accentColor,
    required this.timeLabel,
    required this.rangeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t16, SpaceToken.t12),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: AppProps.radiusLg.radius(),
          border: Border.all(color: accentColor.withValues(alpha: 0.4), width: 1.2),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 20, color: accentColor),
            Space.x.t12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(timeLabel, style: AppText.h3b.cl(AppTheme.c.text)),
                  Text(rangeLabel, style: AppText.l1.cl(AppTheme.c.subText)),
                ],
              ),
            ),
            Text('Change', style: AppText.l1b.cl(accentColor)),
          ],
        ),
      ),
    );
  }
}

class _ScheduleChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _ScheduleChip({
    required this.label,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t04),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.14)
              : AppTheme.c.specBackground,
          borderRadius: AppProps.radiusMd.radius(),
          border: Border.all(
            color: isSelected ? accentColor : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppText.l1b.cl(isSelected ? accentColor : AppTheme.c.text),
        ),
      ),
    );
  }
}

class _ConflictBanner extends StatelessWidget {
  final String conflictTitle;
  final int? nextFreeMinutes;
  final Color accentColor;
  final VoidCallback? onMoveToNextFree;

  const _ConflictBanner({
    required this.conflictTitle,
    required this.nextFreeMinutes,
    required this.accentColor,
    this.onMoveToNextFree,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
      decoration: BoxDecoration(
        color: AppTheme.c.warning.withValues(alpha: 0.12),
        borderRadius: AppProps.radiusLg.radius(),
        border: Border.all(
          color: AppTheme.c.warning.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: AppTheme.c.warning),
          Space.x.t08,
          Expanded(
            child: Text(
              'Overlaps "$conflictTitle"',
              style: AppText.b2b.cl(AppTheme.c.warning),
            ),
          ),
          if (nextFreeMinutes != null && onMoveToNextFree != null) ...[
            Space.x.t08,
            GestureDetector(
              onTap: onMoveToNextFree,
              behavior: HitTestBehavior.opaque,
              child: Text(
                'Move to ${DaySchedulePlanner.formatTimeOfDay(nextFreeMinutes!)}',
                style: AppText.l1b.cl(accentColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SleepNoticeBanner extends StatelessWidget {
  final String sleepWindowLabel;

  const _SleepNoticeBanner({required this.sleepWindowLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
      decoration: BoxDecoration(
        color: AppTheme.c.warning.withValues(alpha: 0.10),
        borderRadius: AppProps.radiusLg.radius(),
        border: Border.all(
          color: AppTheme.c.warning.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.bedtime_rounded, size: 15, color: AppTheme.c.warning),
          Space.x.t08,
          Expanded(
            child: Text(
              'Falls inside your sleep schedule ($sleepWindowLabel)',
              style: AppText.l1b.cl(AppTheme.c.warning),
            ),
          ),
        ],
      ),
    );
  }
}
