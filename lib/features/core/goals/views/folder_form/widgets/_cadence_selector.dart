part of '../folder_form.dart';

class _CadenceSelector extends StatelessWidget {
  final GoalCadence selected;
  final ValueChanged<GoalCadence> onSelected;

  const _CadenceSelector({
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      children: GoalCadence.values.map((cadence) {
        final isSelected = cadence == selected;
        return Expanded(
          child: Padding(
            padding: Space.sym(3, 0),
            child: GestureDetector(
              onTap: () => onSelected(cadence),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: AppProps.fast,
                padding: Space.sym(0, 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.c.accent
                      : AppTheme.c.specBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AppTheme.c.accent : AppTheme.c.border,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  cadence.label,
                  style: AppText.b2.cl(
                    isSelected ? AppTheme.c.onAccent : AppTheme.c.text,
                  ).copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
