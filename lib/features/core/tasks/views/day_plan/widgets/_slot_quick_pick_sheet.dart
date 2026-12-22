part of '../day_plan.dart';

Future<void> _showSlotQuickPickSheet(
  BuildContext context, {
  required int slotMinutes,
  required List<UpcomingTask> dayTasks,
  required List<Habit> scheduledHabits,
  required Set<String> completedHabitIds,
  required List<Habit> unscheduledHabits,
  required DaySettings settings,
  required bool isSleepSlot,
  List<UpcomingTask> passedTasks = const [],
  required List<UpcomingTask> unscheduledTasks,
  required void Function(UpcomingTask task, bool notifyAtStart) onPickExisting,
  required ValueChanged<Habit> onPickHabit,
  required ValueChanged<UpcomingTask> onResolveConflictExisting,
  required ValueChanged<Habit> onResolveConflictHabit,
  required void Function(
    String title,
    int? estimatedMinutes,
    bool notifyAtStart,
  )
  onCreateNew,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _SlotQuickPickSheet(
      slotMinutes: slotMinutes,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      unscheduledHabits: unscheduledHabits,
      settings: settings,
      isSleepSlot: isSleepSlot,
      passedTasks: passedTasks,
      unscheduledTasks: unscheduledTasks,
      onPickExisting: onPickExisting,
      onPickHabit: onPickHabit,
      onResolveConflictExisting: onResolveConflictExisting,
      onResolveConflictHabit: onResolveConflictHabit,
      onCreateNew: onCreateNew,
    ),
  );
}

class _SlotQuickPickSheet extends StatefulWidget {
  final int slotMinutes;
  final List<UpcomingTask> dayTasks;
  final List<Habit> scheduledHabits;
  final Set<String> completedHabitIds;
  final List<Habit> unscheduledHabits;
  final DaySettings settings;
  final bool isSleepSlot;
  final List<UpcomingTask> passedTasks;
  final List<UpcomingTask> unscheduledTasks;
  final void Function(UpcomingTask task, bool notifyAtStart) onPickExisting;
  final ValueChanged<Habit> onPickHabit;
  final ValueChanged<UpcomingTask> onResolveConflictExisting;
  final ValueChanged<Habit> onResolveConflictHabit;
  final void Function(
    String title,
    int? estimatedMinutes,
    bool notifyAtStart,
  )
  onCreateNew;

  const _SlotQuickPickSheet({
    required this.slotMinutes,
    required this.dayTasks,
    required this.scheduledHabits,
    required this.completedHabitIds,
    required this.unscheduledHabits,
    required this.settings,
    required this.isSleepSlot,
    this.passedTasks = const [],
    required this.unscheduledTasks,
    required this.onPickExisting,
    required this.onPickHabit,
    required this.onResolveConflictExisting,
    required this.onResolveConflictHabit,
    required this.onCreateNew,
  });

  @override
  State<_SlotQuickPickSheet> createState() => _SlotQuickPickSheetState();
}

class _SlotQuickPickSheetState extends State<_SlotQuickPickSheet> {
  static const List<int> _durationPresets = [15, 30, 45, 60];

  final TextEditingController _titleController = TextEditingController();
  int? _estimatedMinutes;
  late bool _notifyAtStart;

  @override
  void initState() {
    super.initState();
    _notifyAtStart =
        widget.settings.effectiveScheduledTaskNotificationsEnabled;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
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

  void _submitNew() {
    final trimmed = _titleController.text.trim();
    if (trimmed.isEmpty) return;
    final dur =
        _estimatedMinutes ?? DaySchedulePlanner.defaultBlockDurationMinutes;
    final conflictTitle = DaySchedulePlanner.findConflictTitle(
      dayTasks: widget.dayTasks,
      scheduledHabits: widget.scheduledHabits,
      completedHabitIds: widget.completedHabitIds,
      startMinutes: widget.slotMinutes,
      durationMinutes: dur,
      dayEndHour: widget.settings.dayEndHour,
    );
    if (conflictTitle != null) return;
    if (_notifyAtStart) {
      _ensureNotificationPermissions();
    }
    widget.onCreateNew(trimmed, _estimatedMinutes, _notifyAtStart);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final timeLabel = DaySchedulePlanner.formatTimeOfDay(widget.slotMinutes);
    final selectedDur =
        _estimatedMinutes ?? DaySchedulePlanner.defaultBlockDurationMinutes;
    final newTaskConflict = DaySchedulePlanner.findConflictTitle(
      dayTasks: widget.dayTasks,
      scheduledHabits: widget.scheduledHabits,
      completedHabitIds: widget.completedHabitIds,
      startMinutes: widget.slotMinutes,
      durationMinutes: selectedDur,
      dayEndHour: widget.settings.dayEndHour,
    );
    final canAdd =
        _titleController.text.trim().isNotEmpty && newTaskConflict == null;

    return AppModalBase(
      icon: Icon(LucideIcons.calendar_clock, color: AppTheme.c.accent),
      title: 'Schedule for $timeLabel',
      subtitle:
          (widget.passedTasks.isNotEmpty ||
              widget.unscheduledTasks.isNotEmpty ||
              widget.unscheduledHabits.isNotEmpty)
          ? 'Pick an existing task, habit, or add a new task.'
          : 'Add a task to block this hour.',
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.isSleepSlot) ...[
            Container(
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
                  Icon(
                    Icons.bedtime_rounded,
                    size: 16,
                    color: AppTheme.c.warning,
                  ),
                  Space.x.t08,
                  Expanded(
                    child: Text(
                      'During your sleep schedule (${DaySchedulePlanner.formatSleepWindow(widget.settings)})',
                      style: AppText.b2b.cl(AppTheme.c.warning),
                    ),
                  ),
                ],
              ),
            ),
            Space.y.t12,
          ],
          Builder(
            builder: (context) {
              final globallyEnabled =
                  widget.settings.effectiveScheduledTaskNotificationsEnabled;
              final active = globallyEnabled && _notifyAtStart;
              final subtitle = !globallyEnabled
                  ? (widget.settings.notificationsEnabled
                        ? 'Scheduled task alerts are off in Settings'
                        : 'Notifications are paused in Settings')
                  : null;
              return GestureDetector(
                onTap: globallyEnabled
                    ? () => _toggleNotify(!_notifyAtStart)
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
                          active
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_none_rounded,
                          size: 17,
                          color: active
                              ? AppTheme.c.accent
                              : AppTheme.c.subText,
                        ),
                        Space.x.t08,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Notify me at $timeLabel',
                                style: AppText.b2b.cl(AppTheme.c.text),
                              ),
                              if (subtitle != null)
                                Text(
                                  subtitle,
                                  style: AppText.l1.cl(AppTheme.c.subText),
                                ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: active,
                          activeTrackColor: AppTheme.c.accent,
                          onChanged: globallyEnabled ? _toggleNotify : null,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (widget.passedTasks.isNotEmpty) ...[
            Space.y.t16,
            Text(
              'OVERDUE TASKS',
              style: AppText.l1b
                  .cl(AppTheme.c.error)
                  .copyWith(letterSpacing: 1.1),
            ),
            Space.y.t08,
            for (final task in widget.passedTasks)
              _UnscheduledSlotOption(
                task: task,
                overdueTimeLabel: task.scheduledStartMinutes != null
                    ? 'Missed ${DaySchedulePlanner.formatTimeOfDay(task.scheduledStartMinutes!)}'
                    : 'Overdue',
                conflictTitle: DaySchedulePlanner.findConflictTitle(
                  dayTasks: widget.dayTasks,
                  scheduledHabits: widget.scheduledHabits,
                  completedHabitIds: widget.completedHabitIds,
                  startMinutes: widget.slotMinutes,
                  durationMinutes: DaySchedulePlanner.effectiveDurationMinutes(
                    task,
                  ),
                  dayEndHour: widget.settings.dayEndHour,
                  excludeTaskId: task.id,
                ),
                onTap: (hasConflict) {
                  Navigator.pop(context);
                  if (hasConflict) {
                    widget.onResolveConflictExisting(task);
                  } else {
                    if (_notifyAtStart) {
                      _ensureNotificationPermissions();
                    }
                    widget.onPickExisting(task, _notifyAtStart);
                  }
                },
              ),
          ],
          if (widget.unscheduledTasks.isNotEmpty) ...[
            Space.y.t16,
            Text(
              'UNSCHEDULED TASKS',
              style: AppText.l1b
                  .cl(AppTheme.c.subText)
                  .copyWith(letterSpacing: 1.1),
            ),
            Space.y.t08,
            for (final task in widget.unscheduledTasks)
              _UnscheduledSlotOption(
                task: task,
                conflictTitle: DaySchedulePlanner.findConflictTitle(
                  dayTasks: widget.dayTasks,
                  scheduledHabits: widget.scheduledHabits,
                  completedHabitIds: widget.completedHabitIds,
                  startMinutes: widget.slotMinutes,
                  durationMinutes: DaySchedulePlanner.effectiveDurationMinutes(
                    task,
                  ),
                  dayEndHour: widget.settings.dayEndHour,
                  excludeTaskId: task.id,
                ),
                onTap: (hasConflict) {
                  Navigator.pop(context);
                  if (hasConflict) {
                    widget.onResolveConflictExisting(task);
                  } else {
                    if (_notifyAtStart) {
                      _ensureNotificationPermissions();
                    }
                    widget.onPickExisting(task, _notifyAtStart);
                  }
                },
              ),
          ],
          if (widget.unscheduledHabits.isNotEmpty) ...[
            Space.y.t16,
            Text(
              'UNSCHEDULED HABITS (DAILY)',
              style: AppText.l1b
                  .cl(AppTheme.c.subText)
                  .copyWith(letterSpacing: 1.1),
            ),
            Space.y.t08,
            for (final habit in widget.unscheduledHabits)
              _UnscheduledHabitSlotOption(
                habit: habit,
                conflictTitle: DaySchedulePlanner.findConflictTitle(
                  dayTasks: widget.dayTasks,
                  scheduledHabits: widget.scheduledHabits,
                  completedHabitIds: widget.completedHabitIds,
                  startMinutes: widget.slotMinutes,
                  durationMinutes:
                      DaySchedulePlanner.effectiveHabitDurationMinutes(habit),
                  dayEndHour: widget.settings.dayEndHour,
                  excludeHabitId: habit.id,
                ),
                onTap: (hasConflict) {
                  Navigator.pop(context);
                  if (hasConflict) {
                    widget.onResolveConflictHabit(habit);
                  } else {
                    widget.onPickHabit(habit);
                  }
                },
              ),
          ],
          Space.y.t12,
          Text(
            'NEW TASK FOR $timeLabel',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Container(
            padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: AppProps.radiusLg.radius(),
              border: Border.all(color: AppTheme.c.border, width: 1),
            ),
            child: TextField(
              controller: _titleController,
              maxLength: 300,
              buildCounter:
                  (_, {required currentLength, required isFocused, maxLength}) =>
                      null,
              textInputAction: TextInputAction.done,
              style: AppText.b1.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: 'What will you work on?',
                hintStyle: AppText.b1.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                contentPadding: Space.z,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submitNew(),
            ),
          ),
          Space.y.t08,
          Wrap(
            spacing: SpaceToken.t08,
            runSpacing: SpaceToken.t08,
            children: [
              for (final mins in _durationPresets)
                GestureDetector(
                  onTap: () => setState(() {
                    _estimatedMinutes = _estimatedMinutes == mins ? null : mins;
                  }),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: Space.sym(SpaceToken.t12, SpaceToken.t04),
                    decoration: BoxDecoration(
                      color: _estimatedMinutes == mins
                          ? AppTheme.c.accent.withValues(alpha: 0.14)
                          : AppTheme.c.specBackground,
                      borderRadius: AppProps.radiusMd.radius(),
                      border: Border.all(
                        color: _estimatedMinutes == mins
                            ? AppTheme.c.accent
                            : AppTheme.c.border,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      TaskEstimate.format(mins),
                      style: AppText.l1b.cl(
                        _estimatedMinutes == mins
                            ? AppTheme.c.accent
                            : AppTheme.c.text,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (newTaskConflict != null) ...[
            Space.y.t08,
            Text(
              'Overlaps with "$newTaskConflict" — pick a shorter duration.',
              style: AppText.l1b.cl(AppTheme.c.error),
            ),
          ],
          Space.y.t12,
          AppButton(
            label: 'Add & Schedule',
            style: .primary,
            size: .medium,
            mainAxisSize: .max,
            state: canAdd ? .def : .disabled,
            onTap: _submitNew,
          ),
        ],
      ),
    );
  }
}

class _UnscheduledSlotOption extends StatelessWidget {
  final UpcomingTask task;
  final String? overdueTimeLabel;
  final String? conflictTitle;
  final ValueChanged<bool> onTap;

  const _UnscheduledSlotOption({
    required this.task,
    this.overdueTimeLabel,
    required this.conflictTitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final est = TaskEstimate.sanitize(task.estimatedMinutes);
    final hasConflict = conflictTitle != null;
    final isOverdue = overdueTimeLabel != null;
    final error = AppTheme.c.error;
    return GestureDetector(
      onTap: () => onTap(hasConflict),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t12),
        margin: Space.b.t08,
        decoration: BoxDecoration(
          color: isOverdue
              ? error.withValues(alpha: 0.06)
              : AppTheme.c.specBackground,
          borderRadius: AppProps.radiusLg.radius(),
          border: Border.all(
            color: isOverdue
                ? error.withValues(alpha: 0.35)
                : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(task.title, style: AppText.b2b.cl(AppTheme.c.text)),
                  if (hasConflict) ...[
                    Space.yf(2),
                    Text(
                      'Overlaps "$conflictTitle" · Tap to adjust',
                      style: AppText.l1.cl(AppTheme.c.warning),
                    ),
                  ] else if (isOverdue) ...[
                    Space.yf(2),
                    Text(
                      overdueTimeLabel!,
                      style: AppText.l1b.cl(error),
                    ),
                  ],
                ],
              ),
            ),
            if (est != null) ...[
              Space.x.t08,
              Text(
                TaskEstimate.format(est),
                style: AppText.l1.cl(AppTheme.c.subText),
              ),
            ],
            Space.x.t08,
            Icon(
              hasConflict
                  ? Icons.tune_rounded
                  : (isOverdue
                        ? LucideIcons.calendar_clock
                        : Icons.add_circle_outline_rounded),
              size: 18,
              color: hasConflict
                  ? AppTheme.c.warning
                  : (isOverdue ? error : AppTheme.c.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnscheduledHabitSlotOption extends StatelessWidget {
  final Habit habit;
  final String? conflictTitle;
  final ValueChanged<bool> onTap;

  const _UnscheduledHabitSlotOption({
    required this.habit,
    required this.conflictTitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final est = TaskEstimate.sanitize(habit.estimatedMinutes);
    final hasConflict = conflictTitle != null;
    final color = habit.color;
    return GestureDetector(
      onTap: () => onTap(hasConflict),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t12),
        margin: Space.b.t08,
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: AppProps.radiusLg.radius(),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Text(
              habit.emoji.isEmpty ? '🔥' : habit.emoji,
              style: const TextStyle(fontSize: 16),
            ),
            Space.x.t08,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(habit.name, style: AppText.b2b.cl(AppTheme.c.text)),
                  if (hasConflict) ...[
                    Space.yf(2),
                    Text(
                      'Overlaps "$conflictTitle" · Tap to adjust',
                      style: AppText.l1.cl(AppTheme.c.warning),
                    ),
                  ],
                ],
              ),
            ),
            if (est != null) ...[
              Space.x.t08,
              Text(
                TaskEstimate.format(est),
                style: AppText.l1.cl(AppTheme.c.subText),
              ),
            ],
            Space.x.t08,
            Icon(
              hasConflict
                  ? Icons.tune_rounded
                  : Icons.add_circle_outline_rounded,
              size: 18,
              color: hasConflict ? AppTheme.c.warning : color,
            ),
          ],
        ),
      ),
    );
  }
}
