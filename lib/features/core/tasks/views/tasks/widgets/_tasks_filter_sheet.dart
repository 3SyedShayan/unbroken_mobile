part of '../tasks.dart';

Future<void> _showTasksFilterSheet(
  BuildContext context, {
  required TaskFilter activeFilter,
  required List<({String name, int count})> categoriesInUse,
  required int attentionCount,
  required ValueChanged<TaskFilter> onSelect,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _TasksFilterSheet(
      activeFilter: activeFilter,
      categoriesInUse: categoriesInUse,
      attentionCount: attentionCount,
      onSelect: onSelect,
    ),
  );
}

class _TasksFilterSheet extends StatelessWidget {
  final TaskFilter activeFilter;
  final List<({String name, int count})> categoriesInUse;
  final int attentionCount;
  final ValueChanged<TaskFilter> onSelect;

  const _TasksFilterSheet({
    required this.activeFilter,
    required this.categoriesInUse,
    required this.attentionCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return AppModalBase(
      title: 'Filter Tasks',
      scrollable: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterOptionRow(
            label: 'All tasks',
            isSelected: activeFilter.kind == TaskFilterKind.all,
            color: AppTheme.c.accent,
            onTap: () {
              onSelect(const TaskFilter.all());
              Navigator.pop(context);
            },
          ),
          if (attentionCount > 0) ...[
            Space.y.t08,
            _FilterOptionRow(
              label: 'Needs Attention ($attentionCount)',
              dotColor: AppTheme.c.warning,
              isSelected: activeFilter.kind == TaskFilterKind.needsAttention,
              color: AppTheme.c.warning,
              onTap: () {
                onSelect(const TaskFilter.needsAttention());
                Navigator.pop(context);
              },
            ),
          ],
          for (final entry in categoriesInUse) ...[
            Space.y.t08,
            _FilterOptionRow(
              label: '${entry.name} (${entry.count})',
              dotColor: TaskCategory.colorFor(entry.name),
              isSelected: activeFilter.kind == TaskFilterKind.category &&
                  activeFilter.categoryKey ==
                      TaskCategory.normalizeKey(entry.name),
              color: TaskCategory.colorFor(entry.name),
              onTap: () {
                onSelect(TaskFilter.category(entry.name));
                Navigator.pop(context);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterOptionRow extends StatelessWidget {
  final String label;
  final Color color;
  final Color? dotColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterOptionRow({
    required this.label,
    required this.color,
    this.dotColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(14, 12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.12)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              Space.x.t12,
            ],
            Expanded(
              child: Text(
                label,
                style: (isSelected ? AppText.b1b : AppText.b1).cl(
                  isSelected ? color : AppTheme.c.text,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_rounded, size: 18, color: color),
          ],
        ),
      ),
    );
  }
}

class _ActiveFilterBanner extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onClear;

  const _ActiveFilterBanner({
    required this.label,
    required this.color,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: onClear,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: Space.sym(10, 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppText.l1b.cl(color)),
              Space.x.t04,
              Icon(Icons.close_rounded, size: 14, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
