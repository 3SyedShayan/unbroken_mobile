import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

/// Opens a modal sheet to pick an existing user-created Goal category or create a new one.
Future<void> showGoalCategorySheet(
  BuildContext context, {
  required List<String> availableCategories,
  String? selectedCategory,
  required ValueChanged<String?> onSelected,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _GoalCategorySheet(
      availableCategories: availableCategories,
      selectedCategory: selectedCategory,
      onSelected: onSelected,
    ),
  );
}

class _GoalCategorySheet extends StatefulWidget {
  final List<String> availableCategories;
  final String? selectedCategory;
  final ValueChanged<String?> onSelected;

  const _GoalCategorySheet({
    required this.availableCategories,
    required this.selectedCategory,
    required this.onSelected,
  });

  @override
  State<_GoalCategorySheet> createState() => _GoalCategorySheetState();
}

class _GoalCategorySheetState extends State<_GoalCategorySheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitNew() {
    final clean = GoalCategory.sanitize(_controller.text);
    if (clean == null) return;
    final key = GoalCategory.normalizeKey(clean);
    final existing = widget.availableCategories.cast<String?>().firstWhere(
          (c) => c != null && GoalCategory.normalizeKey(c) == key,
          orElse: () => null,
        );
    widget.onSelected(existing ?? clean);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final selectedKey = widget.selectedCategory != null
        ? GoalCategory.normalizeKey(widget.selectedCategory!)
        : null;
    final canCreate = GoalCategory.sanitize(_controller.text) != null;

    return AppModalBase(
      icon: Icon(Icons.label_outline_rounded, color: AppTheme.c.accent),
      title: 'Goal Category',
      subtitle: widget.availableCategories.isEmpty
          ? 'Create a category to group and filter your goals.'
          : 'Select an existing goal category or create a new one.',
      scrollable: true,
      actions: [
        if (widget.selectedCategory != null)
          AppButton(
            label: 'Clear Category',
            style: .creamy,
            size: .small,
            mainAxisSize: .max,
            onTap: () {
              widget.onSelected(null);
              Navigator.pop(context);
            },
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.availableCategories.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in widget.availableCategories)
                  _GoalCategoryChoiceChip(
                    label: cat,
                    isSelected:
                        selectedKey == GoalCategory.normalizeKey(cat),
                    onTap: () {
                      final isAlready =
                          selectedKey == GoalCategory.normalizeKey(cat);
                      widget.onSelected(isAlready ? null : cat);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
            Space.y.t16,
          ],
          Container(
            padding: Space.sym(12, 6),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.c.border, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLength: GoalCategory.maxLength,
                    textCapitalization: TextCapitalization.words,
                    style: AppText.b1.cl(AppTheme.c.text),
                    decoration: InputDecoration(
                      hintText: 'New goal category…',
                      hintStyle: AppText.b1.cl(AppTheme.c.subText),
                      border: InputBorder.none,
                      isDense: true,
                      counterText: '',
                      contentPadding: Space.v.t08,
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submitNew(),
                  ),
                ),
                Space.x.t08,
                GestureDetector(
                  onTap: canCreate ? _submitNew : null,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: AppProps.fast,
                    padding: Space.sym(12, 8),
                    decoration: BoxDecoration(
                      color: canCreate
                          ? AppTheme.c.accent
                          : AppTheme.c.subBackground,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'Create',
                      style: AppText.l1b.cl(
                        canCreate ? AppTheme.c.onAccent : AppTheme.c.subText,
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

class _GoalCategoryChoiceChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _GoalCategoryChoiceChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = GoalCategory.colorFor(label);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(12, 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.16)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            Space.x.t08,
            Text(
              label,
              style: (isSelected ? AppText.b2b : AppText.b2).cl(
                isSelected ? color : AppTheme.c.text,
              ),
            ),
            if (isSelected) ...[
              Space.x.t08,
              Icon(Icons.check_rounded, size: 14, color: color),
            ],
          ],
        ),
      ),
    );
  }
}
