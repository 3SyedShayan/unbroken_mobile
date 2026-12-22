part of 'focus_list_card.dart';

class _CompletedTasksToggle extends StatelessWidget {
  final bool isExpanded;
  final int count;
  final VoidCallback onTap;

  const _CompletedTasksToggle({
    required this.isExpanded,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: Space.sym(SpaceToken.t04, SpaceToken.t04),
        child: Row(
          children: [
            AnimatedRotation(
              turns: isExpanded ? 0.25 : 0.0,
              duration: AppProps.fast,
              curve: Curves.easeOutCubic,
              child: Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: AppTheme.c.subText,
              ),
            ),
            Space.x.t04,
            Text(
              'Completed ($count)',
              style: AppText.b2b.cl(AppTheme.c.subText),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTaskRow extends StatefulWidget {
  final TextEditingController controller;
  final DateTime today;
  final String activeDayKey;
  final List<UpcomingTask> upcomingTasks;
  final Set<String> activeTaskIds;
  final int? estimatedMinutes;
  final VoidCallback onPickEstimate;
  final ValueChanged<UpcomingTask> onPickUpcomingTask;
  final ValueChanged<String> onSubmitted;

  const _AddTaskRow({
    super.key,
    required this.controller,
    required this.today,
    required this.activeDayKey,
    required this.upcomingTasks,
    this.activeTaskIds = const {},
    required this.estimatedMinutes,
    required this.onPickEstimate,
    required this.onPickUpcomingTask,
    required this.onSubmitted,
  });

  @override
  State<_AddTaskRow> createState() => _AddTaskRowState();
}

class _AddTaskRowState extends State<_AddTaskRow> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _submitIfValid() {
    if (widget.controller.text.trim().isNotEmpty) {
      widget.onSubmitted(widget.controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (_, value, _) {
        final hasText = value.text.trim().isNotEmpty;
        final isActive =
            _focusNode.hasFocus || hasText || widget.estimatedMinutes != null;
        final suggestions = hasText && widget.upcomingTasks.isNotEmpty
            ? UpcomingTaskGrouper.matchSuggestions(
                tasks: widget.upcomingTasks,
                query: value.text,
                today: widget.today,
                activeDayKey: widget.activeDayKey,
                activeTaskIds: widget.activeTaskIds,
              )
            : const <UpcomingTask>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: Space.sym(SpaceToken.t04, SpaceToken.t00),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Icon(Icons.add, size: 15, color: AppTheme.c.subText),
                  ),
                  Space.x.t12,
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      maxLength: 300,
                      buildCounter: (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) =>
                          null,
                      style: AppText.b1.cl(AppTheme.c.text),
                      decoration: InputDecoration(
                        hintText: 'Add a task…',
                        hintStyle: AppText.b1.cl(
                          AppTheme.c.subText.withValues(alpha: 0.6),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: Space.v.t04,
                      ),
                      onSubmitted: (_) => _submitIfValid(),
                    ),
                  ),
                  if (isActive) ...[
                    if (widget.estimatedMinutes != null) ...[
                      Space.x.t04,
                      TaskEstimateBadge(
                        minutes: widget.estimatedMinutes!,
                        isHighlighted: true,
                        onTap: widget.onPickEstimate,
                      ),
                      if (hasText) Space.x.t04,
                    ] else
                      IconButton(
                        tooltip: 'Set estimated time',
                        icon: Icon(
                          Icons.schedule_rounded,
                          size: 17,
                          color: AppTheme.c.subText,
                        ),
                        padding: Space.a.t04,
                        constraints: const BoxConstraints(),
                        onPressed: widget.onPickEstimate,
                      ),
                    if (hasText)
                      IconButton(
                        icon: Icon(
                          Icons.arrow_upward_rounded,
                          size: 18,
                          color: AppTheme.c.accent,
                        ),
                        padding: Space.a.t04,
                        constraints: const BoxConstraints(),
                        onPressed: _submitIfValid,
                      ),
                  ],
                ],
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              Space.y.t04,
              _UpcomingSuggestionsList(
                suggestions: suggestions,
                today: widget.today,
                onPick: widget.onPickUpcomingTask,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _UpcomingSuggestionsList extends StatelessWidget {
  final List<UpcomingTask> suggestions;
  final DateTime today;
  final ValueChanged<UpcomingTask> onPick;

  const _UpcomingSuggestionsList({
    required this.suggestions,
    required this.today,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final task in suggestions)
          _UpcomingSuggestionChip(
            task: task,
            dateLabel:
                UpcomingTaskGrouper.dateBadge(task.scheduledDateKey, today)
                    ?.label,
            onTap: () => onPick(task),
          ),
      ],
    );
  }
}

class _UpcomingSuggestionChip extends StatelessWidget {
  final UpcomingTask task;
  final String? dateLabel;
  final VoidCallback onTap;

  const _UpcomingSuggestionChip({
    required this.task,
    required this.dateLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final label =
        dateLabel != null ? '${task.title} · $dateLabel' : task.title;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(10, 5),
        decoration: BoxDecoration(
          color: AppTheme.c.accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppTheme.c.accent.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.upcoming_rounded,
              size: 13,
              color: AppTheme.c.accent,
            ),
            Space.x.t04,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 210),
              child: Text(
                label,
                style: AppText.l1b.cl(AppTheme.c.accent),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
