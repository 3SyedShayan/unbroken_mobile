part of '../settings.dart';

class _NotificationsSection extends StatelessWidget {
  final DaySettings settings;

  const _NotificationsSection({required this.settings});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context);
    final masterEnabled = settings.notificationsEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'NOTIFICATIONS',
              style: AppText.l1b
                  .cl(AppTheme.c.inkFaint)
                  .copyWith(letterSpacing: 1.2),
            ),
            const Spacer(),
            _NotificationsStatusPill(settings: settings),
          ],
        ),
        Space.y.t12,
        _NotificationMasterCard(
          enabled: masterEnabled,
          onChanged: (val) =>
              screenState.toggleNotificationsEnabled(context, val),
        ),
        Space.y.t12,
        AnimatedOpacity(
          opacity: masterEnabled ? 1.0 : 0.45,
          duration: AppProps.fast,
          child: IgnorePointer(
            ignoring: !masterEnabled,
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.c.specBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.c.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _NotificationCategoryHeader(label: 'TASKS'),
                  _NotificationToggleTile(
                    switchKey: const ValueKey('notif_switch_scheduled_tasks'),
                    icon: Icons.alarm_rounded,
                    title: 'Scheduled task alerts',
                    subtitle:
                        'Notify at the exact start time of scheduled tasks',
                    value: settings.scheduledTaskNotificationsEnabled,
                    onChanged: (val) => screenState
                        .toggleScheduledTaskNotifications(context, val),
                  ),
                  Divider(height: 1, indent: 56, color: AppTheme.c.divider),
                  _NotificationToggleTile(
                    switchKey: const ValueKey('notif_switch_task_reminders'),
                    icon: Icons.event_note_rounded,
                    title: 'Custom task reminders',
                    subtitle: 'One-time reminders set on upcoming tasks',
                    value: settings.taskRemindersEnabled,
                    onChanged: (val) =>
                        screenState.toggleTaskReminders(context, val),
                  ),
                  Divider(height: 1, color: AppTheme.c.divider),
                  const _NotificationCategoryHeader(label: 'HABITS'),
                  _NotificationToggleTile(
                    switchKey: const ValueKey('notif_switch_habit_reminders'),
                    icon: Icons.local_fire_department_rounded,
                    title: 'Scheduled habit reminders',
                    subtitle:
                        'Daily reminders at each scheduled habit\'s start time',
                    value: settings.habitRemindersEnabled,
                    onChanged: (val) =>
                        screenState.toggleHabitReminders(context, val),
                  ),
                  Divider(height: 1, color: AppTheme.c.divider),
                  const _NotificationCategoryHeader(label: 'DAILY CHECK-INS'),
                  _NotificationTimeTile(
                    switchKey: const ValueKey('notif_switch_morning'),
                    icon: Icons.wb_sunny_rounded,
                    title: 'Morning task reminder',
                    subtitle: 'Nudge to plan your daily focus tasks',
                    enabled: settings.morningReminderEnabled,
                    timeString: settings.morningReminderTime,
                    onToggle: (val) =>
                        screenState.toggleMorningReminder(context, val),
                    onTimeChanged: (newTime) => SettingsCubit.c(
                      context,
                    ).setMorningReminderTime(newTime),
                  ),
                  Divider(height: 1, indent: 56, color: AppTheme.c.divider),
                  _NotificationTimeTile(
                    switchKey: const ValueKey('notif_switch_night'),
                    icon: Icons.nightlight_round,
                    title: 'Night goal reminder',
                    subtitle:
                        'Review and complete remaining habits before day end',
                    enabled: settings.nightReminderEnabled,
                    timeString: settings.nightReminderTime,
                    onToggle: (val) =>
                        screenState.toggleNightReminder(context, val),
                    onTimeChanged: (newTime) =>
                        SettingsCubit.c(context).setNightReminderTime(newTime),
                  ),
                  Divider(height: 1, color: AppTheme.c.divider),
                  const _NotificationCategoryHeader(
                    label: 'ACTIVE FOCUS SESSION',
                  ),
                  _NotificationToggleTile(
                    switchKey: const ValueKey('notif_switch_active_ongoing'),
                    icon: Icons.timelapse_rounded,
                    title: 'Live "Currently Doing" banner',
                    subtitle:
                        'Persistent countdown bar while working on a task',
                    value: settings.activeTaskOngoingEnabled,
                    onChanged: (val) => screenState
                        .toggleActiveTaskOngoingNotifications(context, val),
                  ),
                  Divider(height: 1, indent: 56, color: AppTheme.c.divider),
                  _NotificationToggleTile(
                    switchKey: const ValueKey('notif_switch_active_timer'),
                    icon: Icons.timer_rounded,
                    title: 'Focus timer completion alerts',
                    subtitle:
                        'Notification or alarm when a task timer finishes',
                    value: settings.activeTaskTimerAlertsEnabled,
                    onChanged: (val) =>
                        screenState.toggleActiveTaskTimerAlerts(context, val),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
