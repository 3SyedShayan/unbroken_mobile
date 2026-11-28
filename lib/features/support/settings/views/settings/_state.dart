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
      AppRoutes.login.pushReplace(context);
    }
  }

  Future<void> toggleMorningReminder(BuildContext context, bool enabled) async {
    if (enabled) {
      final granted = await LocalNotificationService.ins.requestPermissions();
      if (!granted && context.mounted) {
        SnackbarService.instance.showInfo(
          'Please enable notifications in system settings to receive reminders.',
          context: context,
        );
      }
    }
    if (context.mounted) {
      SettingsCubit.c(context).toggleMorningReminder(enabled);
    }
  }

  Future<void> toggleNightReminder(BuildContext context, bool enabled) async {
    if (enabled) {
      final granted = await LocalNotificationService.ins.requestPermissions();
      if (!granted && context.mounted) {
        SnackbarService.instance.showInfo(
          'Please enable notifications in system settings to receive reminders.',
          context: context,
        );
      }
    }
    if (context.mounted) {
      SettingsCubit.c(context).toggleNightReminder(enabled);
    }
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
