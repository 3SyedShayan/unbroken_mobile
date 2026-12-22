part of 'settings.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  String _versionLabel = 'Unbroken';
  String get versionLabel => _versionLabel;

  bool _disposed = false;

  _ScreenState() {
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (_disposed) return;
      final version = info.version.trim();
      final build = info.buildNumber.trim();
      if (version.isNotEmpty) {
        _versionLabel = build.isNotEmpty
            ? 'Unbroken v$version+$build'
            : 'Unbroken v$version';
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> signOut(BuildContext context) async {
    await AuthCubit.c(context).signOut();
    if (context.mounted) {
      AppRoutes.login.pushAndClear(context);
    }
  }

  Future<void> _requestPermissionIfEnabling(
    BuildContext context,
    bool enabled, {
    bool needsExactAlarm = false,
  }) async {
    if (!enabled) return;
    final granted = await LocalNotificationService.ins.requestPermissions();
    if (!granted && context.mounted) {
      SnackbarService.instance.showInfo(
        'Please enable notifications in system settings to receive reminders.',
        context: context,
      );
      return;
    }
    if (granted && needsExactAlarm) {
      await LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded();
    }
  }

  void _syncDependentCubits(BuildContext context) {
    if (!context.mounted) return;
    final settings = SettingsCubit.c(context).state.settings;
    TasksCubit.maybeOf(context)?.syncNotificationPreferences(settings);
    HabitsCubit.maybeOf(context)?.syncNotificationPreferences(settings);
    ActiveTaskCubit.maybeOf(context)?.syncNotificationPreferences(settings);
  }

  Future<void> toggleNotificationsEnabled(
    BuildContext context,
    bool enabled,
  ) async {
    await _requestPermissionIfEnabling(
      context,
      enabled,
      needsExactAlarm: true,
    );
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleNotificationsEnabled(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleScheduledTaskNotifications(
    BuildContext context,
    bool enabled,
  ) async {
    await _requestPermissionIfEnabling(
      context,
      enabled,
      needsExactAlarm: true,
    );
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleScheduledTaskNotifications(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleTaskReminders(BuildContext context, bool enabled) async {
    await _requestPermissionIfEnabling(
      context,
      enabled,
      needsExactAlarm: true,
    );
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleTaskReminders(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleHabitReminders(BuildContext context, bool enabled) async {
    await _requestPermissionIfEnabling(
      context,
      enabled,
      needsExactAlarm: true,
    );
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleHabitReminders(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleMorningReminder(BuildContext context, bool enabled) async {
    await _requestPermissionIfEnabling(context, enabled);
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleMorningReminder(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleNightReminder(BuildContext context, bool enabled) async {
    await _requestPermissionIfEnabling(context, enabled);
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleNightReminder(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleActiveTaskOngoingNotifications(
    BuildContext context,
    bool enabled,
  ) async {
    await _requestPermissionIfEnabling(context, enabled);
    if (!context.mounted) return;
    await SettingsCubit.c(
      context,
    ).toggleActiveTaskOngoingNotifications(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> toggleActiveTaskTimerAlerts(
    BuildContext context,
    bool enabled,
  ) async {
    await _requestPermissionIfEnabling(
      context,
      enabled,
      needsExactAlarm: true,
    );
    if (!context.mounted) return;
    await SettingsCubit.c(context).toggleActiveTaskTimerAlerts(enabled);
    if (!context.mounted) return;
    _syncDependentCubits(context);
  }

  Future<void> pickReminderTime(
    BuildContext context, {
    required String currentTime,
    required ValueChanged<String> onChanged,
  }) async {
    final initial = _parseTimeOfDay(currentTime);
    final selected = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (pickerContext, child) {
        App.init(pickerContext);
        final colorScheme = AppTheme.isDark
            ? ColorScheme.dark(
                primary: AppTheme.c.accent,
                onPrimary: AppTheme.c.onAccent,
                surface: AppTheme.c.specBackground,
                onSurface: AppTheme.c.text,
              )
            : ColorScheme.light(
                primary: AppTheme.c.accent,
                onPrimary: AppTheme.c.onAccent,
                surface: AppTheme.c.specBackground,
                onSurface: AppTheme.c.text,
              );

        return Theme(
          data: Theme.of(pickerContext).copyWith(
            colorScheme: colorScheme,
            timePickerTheme: TimePickerThemeData(
              backgroundColor: AppTheme.c.specBackground,
              hourMinuteColor: AppTheme.c.emptyCell,
              hourMinuteTextColor: AppTheme.c.text,
              dayPeriodColor: AppTheme.c.emptyCell,
              dayPeriodTextColor: AppTheme.c.text,
              dialBackgroundColor: AppTheme.c.emptyCell,
              dialHandColor: AppTheme.c.accent,
              dialTextColor: AppTheme.c.text,
              entryModeIconColor: AppTheme.c.subText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (selected != null) {
      final h = selected.hour.toString().padLeft(2, '0');
      final m = selected.minute.toString().padLeft(2, '0');
      onChanged('$h:$m');
    }
  }

  TimeOfDay _parseTimeOfDay(String timeStr) {
    final parts = timeStr.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 9, minute: 0);
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
