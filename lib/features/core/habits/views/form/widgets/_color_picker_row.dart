part of '../form.dart';

class _ColorPickerRow extends StatelessWidget {
  final String selectedHex;
  final List<String> palette;
  final ValueChanged<String> onSelected;

  const _ColorPickerRow({
    required this.selectedHex,
    required this.palette,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Container(
      padding: Space.sym(16, 12),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final hex in palette) ...[
            GestureDetector(
              onTap: () => onSelected(hex),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: HabitPalette.parse(hex),
                  shape: BoxShape.circle,
                  border: selectedHex == hex
                      ? Border.all(color: AppTheme.c.text, width: 3)
                      : null,
                ),
                child: selectedHex == hex
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
