part of '../day_plan.dart';

class _TimelineGrid extends StatelessWidget {
  static const double hourHeight = 96.0;
  static const double gutterWidth = 54.0;
  static const double minBlockHeight = 28.0;

  final ScrollController controller;
  final List<UpcomingTask> dayTasks;
  final List<Habit> scheduledHabits;
  final Set<String> completedHabitIds;
  final DateTime now;
  final DaySettings settings;
  final bool isPlanningTomorrow;
  final bool showEarlierHours;
  final VoidCallback onToggleEarlierHours;
  final String? activeTaskId;
  final UpcomingTask? selectedTask;
  final Habit? selectedHabit;
  final void Function(int hourWallMinutes, int preferredOffset) onTapSlot;
  final ValueChanged<UpcomingTask> onTapBlock;
  final ValueChanged<UpcomingTask> onToggleBlock;
  final ValueChanged<Habit> onTapHabitBlock;
  final ValueChanged<Habit> onToggleHabitBlock;
  final ValueChanged<UpcomingTask>? onStartDoing;
  final VoidCallback onTapActiveDoing;

  const _TimelineGrid({
    required this.controller,
    required this.dayTasks,
    required this.scheduledHabits,
    required this.completedHabitIds,
    required this.now,
    required this.settings,
    required this.isPlanningTomorrow,
    required this.showEarlierHours,
    required this.onToggleEarlierHours,
    required this.activeTaskId,
    required this.selectedTask,
    required this.selectedHabit,
    required this.onTapSlot,
    required this.onTapBlock,
    required this.onToggleBlock,
    required this.onTapHabitBlock,
    required this.onToggleHabitBlock,
    required this.onStartDoing,
    required this.onTapActiveDoing,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final blocks = DaySchedulePlanner.layoutBlocks(
      dayTasks: dayTasks,
      dayEndHour: settings.dayEndHour,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
    );
    final habitBlocks = DaySchedulePlanner.layoutHabitBlocks(
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      dayTasks: dayTasks,
      dayEndHour: settings.dayEndHour,
    );
    final nowWallMinutes = now.hour * 60 + now.minute;
    final nowLogicalOffset = DaySchedulePlanner.logicalOffsetMinutes(
      nowWallMinutes,
      dayEndHour: settings.dayEndHour,
    );
    final currentLogicalHour = isPlanningTomorrow
        ? 0
        : (nowLogicalOffset ~/ 60);
    final collapsedStartHour = isPlanningTomorrow
        ? 0
        : (currentLogicalHour - 1).clamp(0, 22);
    final startHourIndex = showEarlierHours ? 0 : collapsedStartHour;
    final visibleHourCount = 24 - startHourIndex;
    final visibleStartOffsetMinutes = startHourIndex * 60;
    final totalHeight = visibleHourCount * hourHeight;

    final sleepIntervals = DaySchedulePlanner.sleepLogicalIntervals(settings);
    final hasSleepZone = sleepIntervals.isNotEmpty;
    final sleepOffset = DaySchedulePlanner.sleepLogicalOffsetMinutes(settings);
    final wakeOffset = DaySchedulePlanner.wakeLogicalOffsetMinutes(settings);
    final sleepTop =
        ((sleepOffset - visibleStartOffsetMinutes) / 60.0) * hourHeight;
    final wakeTop =
        ((wakeOffset - visibleStartOffsetMinutes) / 60.0) * hourHeight;
    final pastHeight = isPlanningTomorrow
        ? 0.0
        : (((nowLogicalOffset - visibleStartOffsetMinutes) / 60.0) * hourHeight)
              .clamp(0.0, totalHeight);
    final nowTop =
        ((nowLogicalOffset - visibleStartOffsetMinutes) / 60.0) * hourHeight;

    final earlierTaskBlocks = blocks
        .where((b) => b.logicalStartOffsetMinutes < collapsedStartHour * 60);
    final earlierTaskCount =
        earlierTaskBlocks.length +
        habitBlocks
            .where((b) => b.logicalStartOffsetMinutes < collapsedStartHour * 60)
            .length;
    final earlierOverdueCount = earlierTaskBlocks
        .where(
          (b) => DaySchedulePlanner.isBlockPassed(
            task: b.task,
            now: now,
            settings: settings,
            isPlanningTomorrow: isPlanningTomorrow,
          ),
        )
        .length;
    final isPlacingAny = selectedTask != null || selectedHabit != null;

    return SingleChildScrollView(
      controller: controller,
      padding: Space.h.t16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isPlanningTomorrow && collapsedStartHour > 0) ...[
            _EarlierHoursToggle(
              isExpanded: showEarlierHours,
              startHour24: settings.dayEndHour,
              endHour24: (settings.dayEndHour + collapsedStartHour) % 24,
              earlierTaskCount: earlierTaskCount,
              earlierOverdueCount: earlierOverdueCount,
              onTap: onToggleEarlierHours,
            ),
            Space.y.t12,
          ],
          SizedBox(
            height: totalHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  children: [
                    for (var i = startHourIndex; i < 24; i++)
                      _HourSlotRow(
                        wallHour: (settings.dayEndHour + i) % 24,
                        isPlacingMode: isPlacingAny,
                        isDimmed:
                            (!isPlanningTomorrow &&
                                (i + 1) * 60 <= nowLogicalOffset) ||
                            sleepIntervals.any(
                              (iv) =>
                                  i * 60 >= iv.start && (i + 1) * 60 <= iv.end,
                            ),
                        onTapHalf: (halfOffset) => onTapSlot(
                          ((settings.dayEndHour + i) % 24) * 60,
                          halfOffset,
                        ),
                      ),
                  ],
                ),
                if (!isPlanningTomorrow && pastHeight > 0)
                  Positioned(
                    top: 0,
                    left: gutterWidth + 4,
                    right: 0,
                    height: pastHeight,
                    child: _CrossedOutOverlay(
                      color: AppTheme.c.hint.withValues(alpha: 0.22),
                      fillColor: AppTheme.c.subBackground.withValues(alpha: 0.35),
                    ),
                  ),
                for (final iv in sleepIntervals)
                  if (iv.end > visibleStartOffsetMinutes)
                    Positioned(
                      top:
                          (((iv.start < visibleStartOffsetMinutes
                                      ? visibleStartOffsetMinutes
                                      : iv.start) -
                                  visibleStartOffsetMinutes) /
                              60.0) *
                          hourHeight,
                      left: gutterWidth + 4,
                      right: 0,
                      height:
                          ((iv.end -
                                  (iv.start < visibleStartOffsetMinutes
                                      ? visibleStartOffsetMinutes
                                      : iv.start)) /
                              60.0) *
                          hourHeight,
                      child: _CrossedOutOverlay(
                        color: AppTheme.c.warning.withValues(alpha: 0.20),
                        fillColor: AppTheme.c.subBackground.withValues(
                          alpha: 0.30,
                        ),
                      ),
                    ),
                for (final block in blocks)
                  if (block.logicalStartOffsetMinutes +
                          block.displayDurationMinutes >
                      visibleStartOffsetMinutes)
                    _PositionedTimelineBlock(
                      block: block,
                      visibleStartOffsetMinutes: visibleStartOffsetMinutes,
                      totalHeight: totalHeight,
                      isPassed: DaySchedulePlanner.isBlockPassed(
                        task: block.task,
                        now: now,
                        settings: settings,
                        isPlanningTomorrow: isPlanningTomorrow,
                      ),
                      isDoing:
                          !isPlanningTomorrow &&
                          activeTaskId != null &&
                          activeTaskId == block.task.id &&
                          !block.task.isCompleted,
                      onTap: () => onTapBlock(block.task),
                      onToggle: () => onToggleBlock(block.task),
                      onStartDoing:
                          !isPlanningTomorrow &&
                              !block.task.isCompleted &&
                              activeTaskId != block.task.id &&
                              onStartDoing != null
                          ? () => onStartDoing!(block.task)
                          : null,
                      onTapDoing: onTapActiveDoing,
                    ),
                for (final habitBlock in habitBlocks)
                  if (habitBlock.logicalStartOffsetMinutes +
                          habitBlock.displayDurationMinutes >
                      visibleStartOffsetMinutes)
                    _PositionedHabitBlock(
                      block: habitBlock,
                      visibleStartOffsetMinutes: visibleStartOffsetMinutes,
                      totalHeight: totalHeight,
                      isReadOnly: isPlanningTomorrow,
                      onTap: () => onTapHabitBlock(habitBlock.habit),
                      onToggle: () => onToggleHabitBlock(habitBlock.habit),
                    ),
                if (hasSleepZone &&
                    sleepOffset >= visibleStartOffsetMinutes &&
                    sleepOffset < 1440 &&
                    sleepTop < totalHeight)
                  Positioned(
                    top: (sleepTop - 10).clamp(0.0, totalHeight - 20),
                    left: gutterWidth + 4,
                    right: 0,
                    child: _SleepBoundaryLine(
                      icon: Icons.bedtime_rounded,
                      label:
                          'Sleep · ${DaySchedulePlanner.formatTimeOfDay(settings.sleepTimeMinutes)}',
                    ),
                  ),
                if (hasSleepZone &&
                    wakeOffset > visibleStartOffsetMinutes &&
                    wakeOffset < 1440 &&
                    wakeTop < totalHeight)
                  Positioned(
                    top: (wakeTop - 10).clamp(0.0, totalHeight - 20),
                    left: gutterWidth + 4,
                    right: 0,
                    child: _SleepBoundaryLine(
                      icon: Icons.wb_sunny_rounded,
                      label:
                          'Wake · ${DaySchedulePlanner.formatTimeOfDay(settings.wakeTimeMinutes)}',
                    ),
                  ),
                if (!isPlanningTomorrow && nowTop >= 0)
                  Positioned(
                    top: nowTop.clamp(0.0, totalHeight - 8),
                    left: gutterWidth - 4,
                    right: 0,
                    child: const _NowIndicatorLine(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EarlierHoursToggle extends StatelessWidget {
  final bool isExpanded;
  final int startHour24;
  final int endHour24;
  final int earlierTaskCount;
  final int earlierOverdueCount;
  final VoidCallback onTap;

  const _EarlierHoursToggle({
    required this.isExpanded,
    required this.startHour24,
    required this.endHour24,
    required this.earlierTaskCount,
    this.earlierOverdueCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final range =
        '${DaySchedulePlanner.formatHourLabel(startHour24)} – ${DaySchedulePlanner.formatHourLabel(endHour24)}';
    final hasOverdue = !isExpanded && earlierOverdueCount > 0;
    final label = isExpanded
        ? 'Hide earlier hours ($range)'
        : hasOverdue
        ? (earlierTaskCount > earlierOverdueCount
              ? 'Earlier today ($range) · $earlierTaskCount tasks ($earlierOverdueCount overdue)'
              : 'Earlier today ($range) · $earlierOverdueCount overdue')
        : earlierTaskCount > 0
        ? 'Earlier today ($range) · $earlierTaskCount ${earlierTaskCount == 1 ? 'task' : 'tasks'}'
        : 'Earlier today ($range)';
    final fgColor = hasOverdue ? AppTheme.c.error : AppTheme.c.subText;
    final borderColor = hasOverdue
        ? AppTheme.c.error.withValues(alpha: 0.40)
        : AppTheme.c.border;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
        decoration: BoxDecoration(
          color: hasOverdue
              ? AppTheme.c.error.withValues(alpha: 0.06)
              : AppTheme.c.specBackground,
          borderRadius: AppProps.radiusMd.radius(),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          children: [
            Icon(Icons.history_rounded, size: 15, color: fgColor),
            Space.x.t08,
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1b.cl(fgColor),
              ),
            ),
            Icon(
              isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: fgColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _HourSlotRow extends StatelessWidget {
  final int wallHour;
  final bool isPlacingMode;
  final bool isDimmed;
  final ValueChanged<int> onTapHalf;

  const _HourSlotRow({
    required this.wallHour,
    required this.isPlacingMode,
    required this.isDimmed,
    required this.onTapHalf,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    const halfHeight = _TimelineGrid.hourHeight / 2;

    return SizedBox(
      height: _TimelineGrid.hourHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _TimelineGrid.gutterWidth,
            child: Transform.translate(
              offset: const Offset(0, -6),
              child: Text(
                DaySchedulePlanner.formatHourLabel(wallHour),
                style: AppText.l1.cl(
                  isDimmed ? AppTheme.c.hint : AppTheme.c.subText,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => onTapHalf(0),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: halfHeight,
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: isPlacingMode && !isDimmed
                              ? AppTheme.c.accent.withValues(alpha: 0.35)
                              : AppTheme.c.border,
                          width: 1,
                        ),
                      ),
                    ),
                    alignment: Alignment.topRight,
                    padding: Space.only(4, 6, 0, 0),
                    child: isPlacingMode && !isDimmed
                        ? Text(
                            'Tap to place',
                            style: AppText.l1
                                .cl(AppTheme.c.accent.withValues(alpha: 0.65))
                                .copyWith(fontSize: 10),
                          )
                        : null,
                  ),
                ),
                GestureDetector(
                  onTap: () => onTapHalf(30),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    height: halfHeight,
                    width: double.infinity,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: CustomPaint(
                        size: const Size(double.infinity, 1),
                        painter: _DashedLinePainter(
                          color: AppTheme.c.border.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CrossedOutOverlay extends StatelessWidget {
  final Color color;
  final Color fillColor;

  const _CrossedOutOverlay({
    required this.color,
    required this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _DiagonalHatchPainter(
          strokeColor: color,
          fillColor: fillColor,
        ),
      ),
    );
  }
}

class _DiagonalHatchPainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;

  const _DiagonalHatchPainter({
    required this.strokeColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final fillPaint = Paint()..color = fillColor;
    canvas.drawRect(Offset.zero & size, fillPaint);

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final linePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = 1.0;
    const step = 12.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        linePaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiagonalHatchPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.fillColor != fillColor;
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  const _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;
    const dash = 4.0;
    const gap = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + dash).clamp(0, size.width), 0),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SleepBoundaryLine extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SleepBoundaryLine({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final tone = AppTheme.c.warning;
    return IgnorePointer(
      child: Row(
        children: [
          Container(
            padding: Space.sym(SpaceToken.t08, 2),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: AppProps.radiusSm.radius(),
              border: Border.all(
                color: tone.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 11, color: tone),
                Space.x.t04,
                Text(
                  label,
                  style: AppText.l1b.cl(tone).copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          Space.x.t04,
          Expanded(
            child: Container(
              height: 1.2,
              color: tone.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _PositionedTimelineBlock extends StatelessWidget {
  final TimelineBlockLayout block;
  final int visibleStartOffsetMinutes;
  final double totalHeight;
  final bool isPassed;
  final bool isDoing;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback? onStartDoing;
  final VoidCallback onTapDoing;

  const _PositionedTimelineBlock({
    required this.block,
    required this.visibleStartOffsetMinutes,
    required this.totalHeight,
    required this.isPassed,
    required this.isDoing,
    required this.onTap,
    required this.onToggle,
    required this.onStartDoing,
    required this.onTapDoing,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final blockEnd =
        block.logicalStartOffsetMinutes + block.displayDurationMinutes;
    final clippedStart = block.logicalStartOffsetMinutes <
            visibleStartOffsetMinutes
        ? visibleStartOffsetMinutes
        : block.logicalStartOffsetMinutes;
    final visibleMinutes = (blockEnd - clippedStart).clamp(1, 1440);

    final top =
        (((clippedStart - visibleStartOffsetMinutes) / 60.0) *
                _TimelineGrid.hourHeight)
            .clamp(0.0, totalHeight - _TimelineGrid.minBlockHeight);
    final maxAllowedHeight = (totalHeight - top).clamp(
      _TimelineGrid.minBlockHeight,
      totalHeight,
    );
    final rawHeight =
        ((visibleMinutes / 60.0) * _TimelineGrid.hourHeight) - 2.0;
    final height = rawHeight.clamp(
      _TimelineGrid.minBlockHeight,
      maxAllowedHeight,
    );

    final task = block.task;
    final isDone = task.isCompleted;
    final showOverdue = isPassed && !isDone && !isDoing;
    final error = AppTheme.c.error;
    final accent = isDone
        ? AppTheme.c.success
        : (showOverdue ? error : AppTheme.c.accent);
    final timeLabel = DaySchedulePlanner.formatTimeRange(
      startMinutes: task.scheduledStartMinutes!,
      estimatedMinutes: task.estimatedMinutes,
    );
    final isCompact = height < 44;

    return Positioned(
      top: top,
      left: _TimelineGrid.gutterWidth + 4,
      right: 0,
      height: height,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: isDoing
                ? AppTheme.c.accent.withValues(alpha: 0.12)
                : (showOverdue
                      ? error.withValues(alpha: 0.06)
                      : (isDone
                            ? AppTheme.c.specBackground.withValues(alpha: 0.72)
                            : AppTheme.c.specBackground)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDoing
                  ? AppTheme.c.accent.withValues(alpha: 0.45)
                  : (showOverdue
                        ? error.withValues(alpha: 0.40)
                        : AppTheme.c.border),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(width: 3.5, color: accent),
              Expanded(
                child: Padding(
                  padding: Space.sym(
                    SpaceToken.t08,
                    isCompact ? 2.0 : SpaceToken.t04,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          onToggle();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: isDone
                                ? AppTheme.c.accent
                                : AppTheme.c.specBackground,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: isDone
                                  ? Colors.transparent
                                  : (showOverdue
                                        ? error.withValues(alpha: 0.55)
                                        : AppTheme.c.border),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: AppAnimatedCheckmark(
                              checked: isDone,
                              size: 12,
                              strokeWidth: 2.0,
                              color: AppTheme.c.onAccent,
                              alwaysMountIcon: true,
                            ),
                          ),
                        ),
                      ),
                      Space.x.t08,
                      Expanded(
                        child: isCompact
                            ? Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      task.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.b2b
                                          .cl(
                                            isDone
                                                ? AppTheme.c.subText
                                                : AppTheme.c.text,
                                          )
                                          .copyWith(
                                            decoration: isDone
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                    ),
                                  ),
                                  Space.x.t04,
                                  Flexible(
                                    flex: 1,
                                    child: Text(
                                      timeLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.l1.cl(
                                        showOverdue
                                            ? error
                                            : AppTheme.c.subText,
                                      ),
                                    ),
                                  ),
                                  if (showOverdue) ...[
                                    Space.x.t04,
                                    Container(
                                      padding: Space.sym(5, 1),
                                      decoration: BoxDecoration(
                                        color: error.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'Overdue',
                                        style: AppText.l1b
                                            .cl(error)
                                            .copyWith(fontSize: 9.5),
                                      ),
                                    ),
                                  ],
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    task.title,
                                    maxLines: height > 92 ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.b2b
                                        .cl(
                                          isDone
                                              ? AppTheme.c.subText
                                              : AppTheme.c.text,
                                        )
                                        .copyWith(
                                          decoration: isDone
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                  ),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          timeLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.l1.cl(
                                            showOverdue
                                                ? error
                                                : AppTheme.c.subText,
                                          ),
                                        ),
                                      ),
                                      if (showOverdue) ...[
                                        Space.x.t04,
                                        Container(
                                          padding: Space.sym(6, 1.5),
                                          decoration: BoxDecoration(
                                            color: error.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          child: Text(
                                            'Overdue',
                                            style: AppText.l1b
                                                .cl(error)
                                                .copyWith(fontSize: 10),
                                          ),
                                        ),
                                      ] else if (task.reminderAt != null &&
                                          !isPassed) ...[
                                        Space.x.t04,
                                        Icon(
                                          Icons.notifications_active_outlined,
                                          size: 11,
                                          color: AppTheme.c.accent,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                      ),
                      if (isDoing) ...[
                        Space.x.t04,
                        GestureDetector(
                          onTap: onTapDoing,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: Space.sym(SpaceToken.t08, SpaceToken.t04),
                            decoration: BoxDecoration(
                              color: AppTheme.c.accent.withValues(alpha: 0.16),
                              borderRadius: AppProps.radiusSm.radius(),
                            ),
                            child: Text(
                              'Doing',
                              style: AppText.l1b.cl(AppTheme.c.accent),
                            ),
                          ),
                        ),
                      ] else if (showOverdue) ...[
                        Space.x.t04,
                        Tooltip(
                          message: 'Reschedule',
                          child: GestureDetector(
                            onTap: onTap,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: error.withValues(alpha: 0.14),
                                borderRadius: AppProps.radiusMd.radius(),
                              ),
                              child: Icon(
                                LucideIcons.calendar_clock,
                                size: 13,
                                color: error,
                              ),
                            ),
                          ),
                        ),
                      ] else if (onStartDoing != null) ...[
                        Space.x.t04,
                        Tooltip(
                          message: 'Start doing',
                          child: GestureDetector(
                            onTap: onStartDoing,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: AppTheme.c.accent.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: AppProps.radiusMd.radius(),
                              ),
                              child: Icon(
                                LucideIcons.play,
                                size: 12,
                                color: AppTheme.c.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PositionedHabitBlock extends StatelessWidget {
  final HabitTimelineBlockLayout block;
  final int visibleStartOffsetMinutes;
  final double totalHeight;
  final bool isReadOnly;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const _PositionedHabitBlock({
    required this.block,
    required this.visibleStartOffsetMinutes,
    required this.totalHeight,
    required this.isReadOnly,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final blockEnd =
        block.logicalStartOffsetMinutes + block.displayDurationMinutes;
    final clippedStart =
        block.logicalStartOffsetMinutes < visibleStartOffsetMinutes
        ? visibleStartOffsetMinutes
        : block.logicalStartOffsetMinutes;
    final visibleMinutes = (blockEnd - clippedStart).clamp(1, 1440);

    final top =
        (((clippedStart - visibleStartOffsetMinutes) / 60.0) *
                _TimelineGrid.hourHeight)
            .clamp(0.0, totalHeight - _TimelineGrid.minBlockHeight);
    final maxAllowedHeight = (totalHeight - top).clamp(
      _TimelineGrid.minBlockHeight,
      totalHeight,
    );
    final rawHeight =
        ((visibleMinutes / 60.0) * _TimelineGrid.hourHeight) - 2.0;
    final height = rawHeight.clamp(
      _TimelineGrid.minBlockHeight,
      maxAllowedHeight,
    );

    final habit = block.habit;
    final isDone = block.isCompleted;
    final color = habit.color;
    final timeLabel = DaySchedulePlanner.formatTimeRange(
      startMinutes: habit.scheduledStartMinutes!,
      estimatedMinutes: habit.estimatedMinutes,
    );
    final isCompact = height < 44;

    return Positioned(
      top: top,
      left: _TimelineGrid.gutterWidth + 4,
      right: 0,
      height: height,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: isDone
                ? AppTheme.c.specBackground.withValues(alpha: 0.72)
                : color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDone
                  ? AppTheme.c.border
                  : color.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(width: 3.5, color: color),
              Expanded(
                child: Padding(
                  padding: Space.sym(
                    SpaceToken.t08,
                    isCompact ? 2.0 : SpaceToken.t04,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          onToggle();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: isDone ? color : AppTheme.c.specBackground,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDone
                                  ? Colors.transparent
                                  : (isReadOnly
                                        ? AppTheme.c.border
                                        : color.withValues(alpha: 0.6)),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: AppAnimatedCheckmark(
                              checked: isDone,
                              size: 12,
                              strokeWidth: 2.0,
                              color: Colors.white,
                              alwaysMountIcon: true,
                            ),
                          ),
                        ),
                      ),
                      Space.x.t08,
                      Text(
                        habit.emoji.isEmpty ? '🔥' : habit.emoji,
                        style: TextStyle(fontSize: isCompact ? 13 : 15),
                      ),
                      Space.x.t04,
                      Expanded(
                        child: isCompact
                            ? Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      habit.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.b2b
                                          .cl(
                                            isDone
                                                ? AppTheme.c.subText
                                                : AppTheme.c.text,
                                          )
                                          .copyWith(
                                            decoration: isDone
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                    ),
                                  ),
                                  Space.x.t04,
                                  Flexible(
                                    flex: 1,
                                    child: Text(
                                      timeLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.l1.cl(AppTheme.c.subText),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    habit.name,
                                    maxLines: height > 92 ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.b2b
                                        .cl(
                                          isDone
                                              ? AppTheme.c.subText
                                              : AppTheme.c.text,
                                        )
                                        .copyWith(
                                          decoration: isDone
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                  ),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          '$timeLabel · Daily',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.l1.cl(
                                            AppTheme.c.subText,
                                          ),
                                        ),
                                      ),
                                      if (habit.reminderEnabled) ...[
                                        Space.x.t04,
                                        Icon(
                                          Icons.notifications_active_outlined,
                                          size: 11,
                                          color: color,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NowIndicatorLine extends StatelessWidget {
  const _NowIndicatorLine();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;
    return IgnorePointer(
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Container(
              height: 1.5,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
