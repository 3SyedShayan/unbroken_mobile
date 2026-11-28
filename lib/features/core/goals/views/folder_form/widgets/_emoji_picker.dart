part of '../folder_form.dart';

class _EmojiPicker extends StatelessWidget {
  final String selected;
  final List<String> emojis;
  final ValueChanged<String> onSelected;

  const _EmojiPicker({
    required this.selected,
    required this.emojis,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: emojis.map((emoji) {
        final isSelected = emoji == selected;
        return GestureDetector(
          onTap: () => onSelected(emoji),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: AppProps.fast,
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color:
                  isSelected ? AppTheme.c.specBackground : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppTheme.c.accent : AppTheme.c.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
        );
      }).toList(),
    );
  }
}
