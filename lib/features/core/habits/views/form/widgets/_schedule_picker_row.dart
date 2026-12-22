part of '../form.dart';

class _SchedulePickerRow extends StatelessWidget {
  final int? scheduledStartMinutes;
  final bool reminderEnabled;
  final Color accentColor;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _SchedulePickerRow({
    required this.scheduledStartMinutes,
    required this.reminderEnabled,
    required this.accentColor,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final isScheduled =
        scheduledStartMinutes != null &&
        scheduledStartMinutes! >= 0 &&
        scheduledStartMinutes! <= 1439;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DAILY SCHEDULE (OPTIONAL)',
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
                color: isScheduled
                    ? accentColor.withValues(alpha: 0.45)
                    : AppTheme.c.fieldBorder,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isScheduled && reminderEnabled
                      ? Icons.notifications_active_outlined
                      : Icons.calendar_today_rounded,
                  size: 18,
                  color: isScheduled ? accentColor : AppTheme.c.inkFaint,
                ),
                Space.x.t12,
                Expanded(
                  child: Text(
                    isScheduled
                        ? '${DaySchedulePlanner.formatTimeOfDay(scheduledStartMinutes!)}${reminderEnabled ? ' · Reminder on' : ' · Daily'}'
                        : 'Tap to pick a daily time',
                    style: (isScheduled ? AppText.b1b : AppText.b1).cl(
                      isScheduled ? AppTheme.c.text : AppTheme.c.hint,
                    ),
                  ),
                ),
                if (isScheduled)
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
