part of '../settings.dart';

class _NotificationsSection extends StatelessWidget {
  final DaySettings settings;

  const _NotificationsSection({required this.settings});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NOTIFICATIONS',
          style: AppText.l1b
              .cl(AppTheme.c.inkFaint)
              .copyWith(letterSpacing: 1.2),
        ),
        Space.y.t12,
        Container(
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.c.border, width: 1),
          ),
          child: Column(
            children: [
              _NotificationTimeTile(
                icon: Icons.wb_sunny_rounded,
                title: 'Morning task reminder',
                subtitle: 'Nudge to plan your 3 daily focus tasks',
                enabled: settings.morningReminderEnabled,
                timeString: settings.morningReminderTime,
                onToggle: (val) =>
                    screenState.toggleMorningReminder(context, val),
                onTimeChanged: (newTime) =>
                    SettingsCubit.c(context).setMorningReminderTime(newTime),
              ),
              Divider(height: 1, indent: 56, color: AppTheme.c.divider),
              _NotificationTimeTile(
                icon: Icons.nightlight_round,
                title: 'Night goal reminder',
                subtitle: 'Review and complete remaining habits before day end',
                enabled: settings.nightReminderEnabled,
                timeString: settings.nightReminderTime,
                onToggle: (val) =>
                    screenState.toggleNightReminder(context, val),
                onTimeChanged: (newTime) =>
                    SettingsCubit.c(context).setNightReminderTime(newTime),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NotificationTimeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final String timeString;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onTimeChanged;

  const _NotificationTimeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.timeString,
    required this.onToggle,
    required this.onTimeChanged,
  });

  String _formatTimeString(String timeStr) {
    final parts = timeStr.split(':');
    if (parts.length != 2) return timeStr;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    final h = hour % 12;
    final displayHour = h == 0 ? 12 : h;
    final displayMinute = minute.toString().padLeft(2, '0');
    final suffix = hour < 12 ? 'AM' : 'PM';
    return '$displayHour:$displayMinute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context);

    return Padding(
      padding: Space.sym(16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: AppTheme.c.accent),
              Space.x.t16,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.b1b.cl(AppTheme.c.text)),
                    Space.y.t04,
                    Text(subtitle, style: AppText.b2.cl(AppTheme.c.subText)),
                  ],
                ),
              ),
              Space.x.t12,
              Switch.adaptive(
                value: enabled,
                activeTrackColor: AppTheme.c.accent,
                onChanged: onToggle,
              ),
            ],
          ),
          if (enabled) ...[
            Space.y.t08,
            Padding(
              padding: Space.only(0, 0, 0, 38),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => screenState.pickReminderTime(
                  context,
                  currentTime: timeString,
                  onChanged: onTimeChanged,
                ),
                child: Container(
                  padding: Space.sym(12, 6),
                  decoration: BoxDecoration(
                    color: AppTheme.c.emptyCell,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.c.border, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: AppTheme.c.accent,
                      ),
                      Space.x.t08,
                      Text(
                        _formatTimeString(timeString),
                        style: AppText.b2b.cl(AppTheme.c.text),
                      ),
                      Space.x.t04,
                      Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: AppTheme.c.subText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
