part of '../settings.dart';

class _NotificationsStatusPill extends StatelessWidget {
  final DaySettings settings;

  const _NotificationsStatusPill({required this.settings});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final isMasterOn = settings.notificationsEnabled;
    final activeCount = settings.enabledNotificationCategoryCount;
    final String label;
    if (!isMasterOn) {
      label = 'Paused';
    } else if (activeCount == 7) {
      label = 'All on';
    } else if (activeCount == 0) {
      label = 'All off';
    } else {
      label = '$activeCount of 7 on';
    }

    final isHighlighted = isMasterOn && activeCount > 0;
    final fg = isHighlighted ? AppTheme.c.accent : AppTheme.c.subText;
    final bg = isHighlighted
        ? AppTheme.c.accent.withValues(alpha: 0.12)
        : AppTheme.c.emptyCell;

    return Container(
      padding: Space.sym(10, 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isHighlighted
              ? AppTheme.c.accent.withValues(alpha: 0.30)
              : AppTheme.c.border,
          width: 1,
        ),
      ),
      child: Text(label, style: AppText.l1b.cl(fg)),
    );
  }
}

class _NotificationMasterCard extends StatelessWidget {
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _NotificationMasterCard({
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;

    return GestureDetector(
      onTap: () => onChanged(!enabled),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(16, 12),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: enabled ? accent.withValues(alpha: 0.35) : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              enabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_rounded,
              size: 22,
              color: enabled ? accent : AppTheme.c.subText,
            ),
            Space.x.t16,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Allow notifications',
                    style: AppText.b1b.cl(AppTheme.c.text),
                  ),
                  Space.y.t04,
                  Text(
                    enabled
                        ? 'Master switch for all reminders and alerts'
                        : 'All reminders and alerts are currently paused',
                    style: AppText.b2.cl(AppTheme.c.subText),
                  ),
                ],
              ),
            ),
            Space.x.t12,
            Switch.adaptive(
              key: const ValueKey('notif_switch_master'),
              value: enabled,
              activeTrackColor: accent,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCategoryHeader extends StatelessWidget {
  final String label;

  const _NotificationCategoryHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.only(14, 16, 4, 16),
      child: Text(
        label,
        style: AppText.l1b
            .cl(AppTheme.c.inkFaint)
            .copyWith(letterSpacing: 1.1),
      ),
    );
  }
}

class _NotificationToggleTile extends StatelessWidget {
  final Key? switchKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationToggleTile({
    this.switchKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: Space.sym(16, 12),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: value ? AppTheme.c.accent : AppTheme.c.subText,
            ),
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
              key: switchKey,
              value: value,
              activeTrackColor: AppTheme.c.accent,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTimeTile extends StatelessWidget {
  final Key? switchKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final String timeString;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onTimeChanged;

  const _NotificationTimeTile({
    this.switchKey,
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
              Icon(
                icon,
                size: 22,
                color: enabled ? AppTheme.c.accent : AppTheme.c.subText,
              ),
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
                key: switchKey,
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
