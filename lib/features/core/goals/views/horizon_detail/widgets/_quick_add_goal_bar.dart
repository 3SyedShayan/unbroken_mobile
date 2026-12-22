part of '../horizon_detail.dart';

class _QuickAddGoalBar extends StatefulWidget {
  final String horizonTitle;
  final Color accentColor;
  final List<String> availableCategories;
  final void Function(
    String title,
    String? category,
    String? targetDateKey,
  ) onAddGoal;

  const _QuickAddGoalBar({
    required this.horizonTitle,
    required this.accentColor,
    required this.availableCategories,
    required this.onAddGoal,
  });

  @override
  State<_QuickAddGoalBar> createState() => _QuickAddGoalBarState();
}

class _QuickAddGoalBarState extends State<_QuickAddGoalBar> {
  final _controller = TextEditingController();
  String? _category;
  DateTime? _targetDate;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final dateKey =
        _targetDate == null ? null : DaySettings.dayKey(_targetDate!);
    widget.onAddGoal(text, _category, dateKey);
    _controller.clear();
    if (_category != null || _targetDate != null) {
      setState(() {
        _category = null;
        _targetDate = null;
      });
    }
  }

  void _pickCategory() {
    showGoalCategorySheet(
      context,
      availableCategories: widget.availableCategories,
      selectedCategory: _category,
      onSelected: (cat) {
        if (mounted) {
          setState(() => _category = cat);
        }
      },
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final hasPills = _category != null || _targetDate != null;

    return Container(
      padding: Space.sym(14, 8),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.c.border, width: 1.2),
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
                color: AppTheme.c.subText,
              ),
              Space.x.t08,
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) =>
                      null,
                  style: AppText.b1.cl(AppTheme.c.text),
                  decoration: InputDecoration(
                    hintText: 'Add a goal to ${widget.horizonTitle}…',
                    hintStyle: AppText.b1.cl(AppTheme.c.subText),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: Space.v.t08,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              IconButton(
                tooltip: 'Set category',
                icon: Icon(
                  _category != null
                      ? Icons.label_rounded
                      : Icons.label_outline_rounded,
                  size: 19,
                  color: _category != null
                      ? GoalCategory.colorFor(_category!)
                      : AppTheme.c.subText,
                ),
                padding: Space.a.t04,
                constraints: const BoxConstraints(),
                onPressed: _pickCategory,
              ),
              Space.x.t04,
              IconButton(
                tooltip: 'Set target date',
                icon: Icon(
                  Icons.event_outlined,
                  size: 19,
                  color: _targetDate != null
                      ? widget.accentColor
                      : AppTheme.c.subText,
                ),
                padding: Space.a.t04,
                constraints: const BoxConstraints(),
                onPressed: _pickDate,
              ),
              Space.x.t04,
              IconButton(
                icon: Icon(
                  Icons.arrow_upward_rounded,
                  size: 20,
                  color: widget.accentColor,
                ),
                padding: Space.a.t04,
                constraints: const BoxConstraints(),
                onPressed: _submit,
              ),
            ],
          ),
          if (hasPills) ...[
            Space.y.t04,
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (_category != null)
                  _QuickPill(
                    label: _category!,
                    color: GoalCategory.colorFor(_category!),
                    showDot: true,
                    onTap: _pickCategory,
                    onClear: () => setState(() => _category = null),
                  ),
                if (_targetDate != null)
                  _QuickPill(
                    label: DateFormat('MMM d').format(_targetDate!),
                    color: widget.accentColor,
                    onTap: _pickDate,
                    onClear: () => setState(() => _targetDate = null),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final String label;
  final Color color;
  final bool showDot;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _QuickPill({
    required this.label,
    required this.color,
    this.showDot = false,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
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
            if (showDot) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              Space.x.t04,
            ],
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
