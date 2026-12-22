part of 'focus_list_card.dart';

class _FocusRow extends StatefulWidget {
  final UpcomingTask task;
  final GoalLinkInfo? goalLink;
  final UpNextBlock? upNext;
  final DateTime now;
  final bool isSchedulePassed;
  final bool isActiveDoing;
  final VoidCallback? onStartDoing;
  final VoidCallback? onScheduleTap;
  final VoidCallback? onTapActiveDoing;
  final VoidCallback onTapRow;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _FocusRow({
    super.key,
    required this.task,
    this.goalLink,
    this.upNext,
    required this.now,
    this.isSchedulePassed = false,
    this.isActiveDoing = false,
    this.onStartDoing,
    this.onScheduleTap,
    this.onTapActiveDoing,
    required this.onTapRow,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  State<_FocusRow> createState() => _FocusRowState();
}

class _FocusRowState extends State<_FocusRow> {
  bool _isCheckboxPressed = false;

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final hasText = widget.task.title.trim().isNotEmpty;
    final checked = widget.task.isCompleted && hasText;
    final isDoing = widget.isActiveDoing && hasText && !checked;
    final isUpNext = !isDoing && !checked && widget.upNext != null;
    final scheduledStart = DaySchedulePlanner.sanitizeStartMinutes(
      widget.task.scheduledStartMinutes,
    );
    final category = TaskCategory.sanitize(widget.task.category);
    final hasSubtitle = isDoing ||
        isUpNext ||
        scheduledStart != null ||
        widget.task.estimatedMinutes != null ||
        widget.goalLink != null ||
        widget.task.reminderAt != null ||
        category != null;

    final BoxDecoration? decoration;
    if (isDoing || isUpNext) {
      decoration = BoxDecoration(
        color: AppTheme.c.accent.withValues(alpha: isDoing ? 0.09 : 0.06),
        borderRadius: AppProps.radiusMd.radius(),
        border: Border.all(
          color: AppTheme.c.accent.withValues(alpha: isDoing ? 0.40 : 0.28),
          width: 1,
        ),
      );
    } else {
      decoration = null;
    }

    return Dismissible(
      key: ValueKey('dismiss_focus_${widget.task.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => widget.onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: Space.r.t16,
        decoration: BoxDecoration(
          color: AppTheme.c.error.withValues(alpha: 0.16),
          borderRadius: AppProps.radiusMd.radius(),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          size: 18,
          color: AppTheme.c.error,
        ),
      ),
      child: Container(
        padding: isDoing || isUpNext
            ? Space.sym(SpaceToken.t08, SpaceToken.t08)
            : Space.sym(SpaceToken.t04, SpaceToken.t04),
        decoration: decoration,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              onTapDown: hasText
                  ? (_) => setState(() => _isCheckboxPressed = true)
                  : null,
              onTapUp: hasText
                  ? (_) => setState(() => _isCheckboxPressed = false)
                  : null,
              onTapCancel: hasText
                  ? () => setState(() => _isCheckboxPressed = false)
                  : null,
              onTap: hasText
                  ? () {
                      HapticFeedback.lightImpact();
                      widget.onToggle();
                    }
                  : null,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: Space.v.t04,
                child: AnimatedScale(
                  scale: _isCheckboxPressed ? 0.88 : 1.0,
                  duration: AppProps.quick,
                  curve: Curves.easeOutCubic,
                  child: AnimatedContainer(
                    duration: AppProps.fast,
                    curve: Curves.easeInOut,
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: checked
                          ? AppTheme.c.accent
                          : AppTheme.c.specBackground,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: checked
                            ? Colors.transparent
                            : AppTheme.c.border,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: AppAnimatedCheckmark(
                        checked: checked,
                        size: 14,
                        strokeWidth: 2.0,
                        color: AppTheme.c.onAccent,
                        alwaysMountIcon: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Space.x.t12,
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: isDoing && widget.onTapActiveDoing != null
                    ? widget.onTapActiveDoing
                    : widget.onTapRow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.b1
                          .cl(
                            checked ? AppTheme.c.subText : AppTheme.c.text,
                          )
                          .copyWith(
                            decoration:
                                checked ? TextDecoration.lineThrough : null,
                            decorationColor: AppTheme.c.subText,
                          ),
                    ),
                    if (hasSubtitle) ...[
                      Space.yf(3),
                      _TaskSubtitleLine(
                        taskTitle: widget.task.title,
                        isDoing: isDoing,
                        isSchedulePassed: widget.isSchedulePassed,
                        upNext: isUpNext ? widget.upNext : null,
                        now: widget.now,
                        scheduledStartMinutes: scheduledStart,
                        hasReminder: widget.task.reminderAt != null,
                        estimatedMinutes: widget.task.estimatedMinutes,
                        goalLink: widget.goalLink,
                        category: category,
                        isCompleted: checked,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!checked &&
                !isDoing &&
                widget.isSchedulePassed &&
                widget.onScheduleTap != null) ...[
              Space.x.t08,
              Tooltip(
                message: 'Reschedule overdue task',
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onScheduleTap!();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.c.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Icon(
                        LucideIcons.calendar_clock,
                        size: 13,
                        color: AppTheme.c.error,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (!checked && !isDoing && widget.onStartDoing != null) ...[
              Space.x.t08,
              Tooltip(
                message: 'Start doing',
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onStartDoing!();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isUpNext
                          ? AppTheme.c.accent.withValues(alpha: 0.16)
                          : AppTheme.c.subBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Icon(
                        LucideIcons.play,
                        size: 13,
                        color: isUpNext
                            ? AppTheme.c.accent
                            : AppTheme.c.subText,
                      ),
                    ),
                  ),
                ),
              ),
            ] else if (isDoing && widget.onTapActiveDoing != null) ...[
              Space.x.t08,
              GestureDetector(
                onTap: widget.onTapActiveDoing,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: Space.sym(8, 4),
                  decoration: BoxDecoration(
                    color: AppTheme.c.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Active',
                    style: AppText.l1b.cl(AppTheme.c.accent),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskSubtitleLine extends StatelessWidget {
  final String taskTitle;
  final bool isDoing;
  final bool isSchedulePassed;
  final UpNextBlock? upNext;
  final DateTime now;
  final int? scheduledStartMinutes;
  final bool hasReminder;
  final int? estimatedMinutes;
  final GoalLinkInfo? goalLink;
  final String? category;
  final bool isCompleted;

  const _TaskSubtitleLine({
    required this.taskTitle,
    required this.isDoing,
    this.isSchedulePassed = false,
    required this.upNext,
    required this.now,
    this.scheduledStartMinutes,
    this.hasReminder = false,
    required this.estimatedMinutes,
    this.goalLink,
    this.category,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;
    final subColor = isCompleted
        ? AppTheme.c.subText.withValues(alpha: 0.65)
        : AppTheme.c.subText;

    final segments = <Widget>[];
    void addSeparator() {
      if (segments.isNotEmpty) {
        segments.add(
          Text('·', style: AppText.l1.cl(subColor)),
        );
      }
    }

    if (isDoing) {
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            ),
            Space.x.t04,
            Text('Doing', style: AppText.l1b.cl(accent)),
          ],
        ),
      );
    } else if (upNext != null) {
      final startMins = upNext!.scheduledStartMinutes;
      final label = upNext!.isCurrent
          ? 'Now · ends ${DaySchedulePlanner.formatDateTimeClock(upNext!.endAt)}'
          : 'Up next · ${startMins != null ? DaySchedulePlanner.formatTimeOfDay(startMins) : ''} (${DaySchedulePlanner.formatUntilStart(upNext!.startAt, now)})';
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            ),
            Space.x.t04,
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1b.cl(accent),
              ),
            ),
          ],
        ),
      );
    } else if (scheduledStartMinutes != null) {
      final showOverdue = isSchedulePassed && !isCompleted && !isDoing;
      final error = AppTheme.c.error;
      final timeColor = isCompleted ? subColor : (showOverdue ? error : accent);
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DaySchedulePlanner.formatTimeRange(
                startMinutes: scheduledStartMinutes!,
                estimatedMinutes: estimatedMinutes,
              ),
              style: AppText.l1b.cl(timeColor),
            ),
            if (showOverdue) ...[
              Space.xf(4),
              Container(
                padding: Space.sym(6, 1.5),
                decoration: BoxDecoration(
                  color: error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  'Overdue',
                  style: AppText.l1b.cl(error).copyWith(fontSize: 10),
                ),
              ),
            ] else if (hasReminder && !isCompleted && !isSchedulePassed) ...[
              Space.xf(3),
              Icon(
                Icons.notifications_active_outlined,
                size: 11,
                color: accent,
              ),
            ],
          ],
        ),
      );
    } else if (estimatedMinutes != null) {
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_rounded, size: 11, color: subColor),
            Space.xf(3),
            Text(
              TaskEstimate.format(estimatedMinutes!),
              style: AppText.l1.cl(subColor),
            ),
          ],
        ),
      );
    }

    if (scheduledStartMinutes == null && hasReminder && !isCompleted) {
      addSeparator();
      segments.add(
        Icon(Icons.notifications_active_outlined, size: 11, color: accent),
      );
    }

    if (goalLink != null) {
      addSeparator();
      final goalColor = isCompleted ? subColor : goalLink!.accentColor;
      final sameAsTitle = goalLink!.goal.title.trim().toLowerCase() ==
          taskTitle.trim().toLowerCase();
      final goalText = sameAsTitle
          ? goalLink!.horizonDisplayLabel
          : '${goalLink!.horizonDisplayLabel} · ${goalLink!.goal.title}';
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: goalColor,
                shape: BoxShape.circle,
              ),
            ),
            Space.xf(4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(
                goalText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.l1.cl(goalColor),
              ),
            ),
          ],
        ),
      );
    } else if (category != null) {
      addSeparator();
      final catColor =
          isCompleted ? subColor : TaskCategory.colorFor(category!);
      segments.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: catColor,
                shape: BoxShape.circle,
              ),
            ),
            Space.xf(4),
            Text(
              category!,
              style: AppText.l1.cl(catColor),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: segments,
    );
  }
}
