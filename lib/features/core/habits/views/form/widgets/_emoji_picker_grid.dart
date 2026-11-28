part of '../form.dart';

class _EmojiPickerGrid extends StatelessWidget {
  final String selected;
  final List<String> emojis;
  final ValueChanged<String> onSelected;

  const _EmojiPickerGrid({
    required this.selected,
    required this.emojis,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Container(
      padding: Space.a.t12,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 6,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final e in emojis)
            GestureDetector(
              onTap: () => onSelected(e),
              behavior: HitTestBehavior.opaque,
              child: Container(
                decoration: BoxDecoration(
                  color: selected == e
                      ? AppTheme.c.accent.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: selected == e
                      ? Border.all(color: AppTheme.c.accent, width: 1.5)
                      : null,
                ),
                child: Center(
                  child: Text(e, style: const TextStyle(fontSize: 22)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
