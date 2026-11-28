part of '../folder_form.dart';

class _ColorPicker extends StatelessWidget {
  final String selected;
  final List<String> palette;
  final ValueChanged<String> onSelected;

  const _ColorPicker({
    required this.selected,
    required this.palette,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: palette.map((hex) {
        final isSelected = hex == selected;
        final color = HabitPalette.parse(hex);
        return GestureDetector(
          onTap: () => onSelected(hex),
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.white : Colors.transparent,
                width: 3,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : null,
          ),
        );
      }).toList(),
    );
  }
}
