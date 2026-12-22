part of '../form.dart';

class _DurationPickerRow extends StatelessWidget {
  final int? estimatedMinutes;
  final Color accentColor;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _DurationPickerRow({
    required this.estimatedMinutes,
    required this.accentColor,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final hasDuration = estimatedMinutes != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DURATION (OPTIONAL)',
          style: AppText.l1b
              .cl(AppTheme.c.inkFaint)
              .copyWith(letterSpacing: 1.2),
        ),
        Space.y.t08,
        GestureDetector(
          onTap: onPick,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: Space.sym(16, 12),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasDuration
                    ? accentColor.withValues(alpha: 0.45)
                    : AppTheme.c.fieldBorder,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 18,
                  color: hasDuration ? accentColor : AppTheme.c.inkFaint,
                ),
                Space.x.t12,
                Expanded(
                  child: Text(
                    hasDuration
                        ? TaskEstimate.format(estimatedMinutes!)
                        : 'Tap to set how long it takes',
                    style: (hasDuration ? AppText.b1b : AppText.b1).cl(
                      hasDuration ? AppTheme.c.text : AppTheme.c.hint,
                    ),
                  ),
                ),
                if (hasDuration)
                  GestureDetector(
                    onTap: onClear,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: Space.a.t04,
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppTheme.c.subText,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppTheme.c.inkFaint,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
