part of '../horizon_detail.dart';

class _GoalCategoryFilterBar extends StatelessWidget {
  final String? selectedCategoryKey;
  final List<({String name, int count})> categoriesInUse;
  final Color accentColor;
  final ValueChanged<String?> onSelect;

  const _GoalCategoryFilterBar({
    required this.selectedCategoryKey,
    required this.categoriesInUse,
    required this.accentColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: Space.h.t20,
        children: [
          _GoalFilterChip(
            label: 'All',
            isSelected: selectedCategoryKey == null,
            color: accentColor,
            onTap: () => onSelect(null),
          ),
          for (final entry in categoriesInUse) ...[
            Space.x.t08,
            _GoalFilterChip(
              label: '${entry.name} (${entry.count})',
              isSelected:
                  selectedCategoryKey == GoalCategory.normalizeKey(entry.name),
              color: GoalCategory.colorFor(entry.name),
              dotColor: GoalCategory.colorFor(entry.name),
              onTap: () {
                final key = GoalCategory.normalizeKey(entry.name);
                onSelect(selectedCategoryKey == key ? null : key);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final Color? dotColor;
  final VoidCallback onTap;

  const _GoalFilterChip({
    required this.label,
    required this.isSelected,
    required this.color,
    this.dotColor,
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
        padding: Space.sym(11, 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              Space.x.t04,
            ],
            Text(
              label,
              style: (isSelected ? AppText.l1b : AppText.l1).cl(
                isSelected ? color : AppTheme.c.subText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
