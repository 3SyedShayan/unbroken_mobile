part of '../tasks.dart';

class _QuickAddTaskBar extends StatefulWidget {
  final DateTime today;
  final bool weekStartsMonday;
  final List<String> availableCategories;
  final void Function(
    String title,
    String? scheduledDateKey,
    int? estimatedMinutes,
    String? category,
  ) onAddTask;

  const _QuickAddTaskBar({
    required this.today,
    required this.weekStartsMonday,
    this.availableCategories = const [],
    required this.onAddTask,
  });

  @override
  State<_QuickAddTaskBar> createState() => _QuickAddTaskBarState();
}

class _QuickAddTaskBarState extends State<_QuickAddTaskBar> {
  final _controller = TextEditingController();
  late final FocusNode _focusNode;
  DateTime? _scheduledDate;
  int? _estimatedMinutes;
  String? _category;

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
    _controller.dispose();
    super.dispose();
  }

  bool get _hasDraftMetadata =>
      _scheduledDate != null || _estimatedMinutes != null || _category != null;

  bool get _isExpanded =>
      _focusNode.hasFocus ||
      _controller.text.trim().isNotEmpty ||
      _hasDraftMetadata;

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final dateKey =
        _scheduledDate == null ? null : DaySettings.dayKey(_scheduledDate!);
    widget.onAddTask(text, dateKey, _estimatedMinutes, _category);
    _controller.clear();
    if (_hasDraftMetadata) {
      setState(() {
        _scheduledDate = null;
        _estimatedMinutes = null;
        _category = null;
      });
    } else {
      setState(() {});
    }
  }

  void _pickCategory() {
    showTaskCategorySheet(
      context,
      availableCategories: widget.availableCategories,
      selectedCategory: _category,
      onSelected: (category) {
        if (mounted) {
          setState(() => _category = category);
        }
      },
    );
  }

  void _pickEstimate() {
    showTaskEstimateSheet(
      context,
      initialMinutes: _estimatedMinutes,
      onSelected: (minutes) {
        if (mounted) {
          setState(() => _estimatedMinutes = minutes);
        }
      },
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? widget.today,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _scheduledDate = picked);
    }
  }

  void _togglePreset(DateTime date) {
    final nextKey = DaySettings.dayKey(date);
    final currentKey =
        _scheduledDate == null ? null : DaySettings.dayKey(_scheduledDate!);
    setState(() {
      _scheduledDate = currentKey == nextKey ? null : date;
    });
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final presets = UpcomingTaskGrouper.quickPresets(
      widget.today,
      weekStartsMonday: widget.weekStartsMonday,
    );
    final selectedKey =
        _scheduledDate == null ? null : DaySettings.dayKey(_scheduledDate!);
    final isCustomDate = selectedKey != null &&
        !presets.any((preset) => preset.dayKey == selectedKey);
    final expanded = _isExpanded;
    final hasText = _controller.text.trim().isNotEmpty;

    return Container(
      padding: Space.sym(14, 8),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: expanded
              ? AppTheme.c.accent.withValues(alpha: 0.45)
              : AppTheme.c.border,
          width: 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.add_circle_outline_rounded,
                size: 20,
                color: expanded ? AppTheme.c.accent : AppTheme.c.subText,
              ),
              Space.x.t08,
              Expanded(
                child: TextField(
                  controller: _controller,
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
                    hintStyle: AppText.b1.cl(AppTheme.c.subText),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: Space.v.t08,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              if (expanded && hasText) ...[
                Space.x.t04,
                IconButton(
                  tooltip: 'Add task',
                  icon: Icon(
                    Icons.arrow_upward_rounded,
                    size: 20,
                    color: AppTheme.c.accent,
                  ),
                  padding: Space.a.t04,
                  constraints: const BoxConstraints(),
                  onPressed: _submit,
                ),
              ],
            ],
          ),
          AnimatedSize(
            duration: AppProps.fast,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: expanded
                ? Padding(
                    padding: Space.t.t08,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < presets.length; i++) ...[
                            if (i > 0) Space.xf(6),
                            _QuickDateChip(
                              label: presets[i].label,
                              isSelected: selectedKey == presets[i].dayKey,
                              onTap: () => _togglePreset(presets[i].date),
                            ),
                          ],
                          if (isCustomDate) ...[
                            Space.xf(6),
                            _QuickDateChip(
                              label:
                                  DateFormat('MMM d').format(_scheduledDate!),
                              isSelected: true,
                              showClose: true,
                              onTap: () =>
                                  setState(() => _scheduledDate = null),
                            ),
                          ],
                          Space.x.t08,
                          _QuickAccessoryIcon(
                            tooltip: 'Pick date',
                            icon: Icons.event_outlined,
                            isActive: _scheduledDate != null,
                            onTap: _pickDate,
                          ),
                          Space.xf(6),
                          if (_estimatedMinutes != null)
                            TaskEstimateBadge(
                              minutes: _estimatedMinutes!,
                              isHighlighted: true,
                              onTap: _pickEstimate,
                            )
                          else
                            _QuickAccessoryIcon(
                              tooltip: 'Set estimated time',
                              icon: Icons.schedule_rounded,
                              isActive: false,
                              onTap: _pickEstimate,
                            ),
                          Space.xf(6),
                          if (_category != null)
                            _QuickCategoryPill(
                              label: _category!,
                              onClear: () => setState(() => _category = null),
                              onTap: _pickCategory,
                            )
                          else
                            _QuickAccessoryIcon(
                              tooltip: 'Set category',
                              icon: Icons.label_outline_rounded,
                              isActive: false,
                              onTap: _pickCategory,
                            ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessoryIcon extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _QuickAccessoryIcon({
    required this.tooltip,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = isActive ? AppTheme.c.accent : AppTheme.c.subText;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isActive
                ? AppTheme.c.accent.withValues(alpha: 0.12)
                : AppTheme.c.subBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? AppTheme.c.accent : AppTheme.c.border,
              width: 1,
            ),
          ),
          child: Center(
            child: Icon(icon, size: 15, color: color),
          ),
        ),
      ),
    );
  }
}

class _QuickDateChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool showClose;
  final VoidCallback onTap;

  const _QuickDateChip({
    required this.label,
    required this.isSelected,
    this.showClose = false,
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
        padding: Space.sym(9, 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.c.accent.withValues(alpha: 0.14)
              : AppTheme.c.subBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.c.accent : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: (isSelected ? AppText.l1b : AppText.l1).cl(
                isSelected ? AppTheme.c.accent : AppTheme.c.subText,
              ),
            ),
            if (showClose) ...[
              Space.x.t04,
              Icon(
                Icons.close_rounded,
                size: 12,
                color: AppTheme.c.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickCategoryPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _QuickCategoryPill({
    required this.label,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = TaskCategory.colorFor(label);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(9, 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            Space.x.t04,
            Text(label, style: AppText.l1b.cl(color)),
            Space.x.t04,
            GestureDetector(
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: Icon(Icons.close_rounded, size: 12, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
