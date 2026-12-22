part of 'form.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final Habit? habit;
  late final TextEditingController nameController;
  late final TextEditingController notesController;
  late String _emoji;
  late String _colorHex;
  int? _estimatedMinutes;
  int? _scheduledStartMinutes;
  bool _reminderEnabled = false;

  String get emoji => _emoji;
  String get colorHex => _colorHex;
  int? get estimatedMinutes => _estimatedMinutes;
  int? get scheduledStartMinutes => _scheduledStartMinutes;
  bool get reminderEnabled => _reminderEnabled;
  bool get isEdit => habit != null;
  bool get canSubmit => nameController.text.trim().isNotEmpty;

  _ScreenState({this.habit}) {
    nameController = TextEditingController(text: habit?.name ?? '');
    notesController = TextEditingController(text: habit?.notes ?? '');
    _emoji = habit?.emoji ?? '🌱';
    _colorHex = habit?.colorHex ?? HabitPalette.defaultColor;
    _estimatedMinutes = TaskEstimate.sanitize(habit?.estimatedMinutes);
    _scheduledStartMinutes = DaySchedulePlanner.sanitizeStartMinutes(
      habit?.scheduledStartMinutes,
    );
    _reminderEnabled = _scheduledStartMinutes != null &&
        (habit?.reminderEnabled ?? false);
  }

  void onNameChanged() => notifyListeners();

  void onNotesChanged() => notifyListeners();

  void setEmoji(String value) {
    _emoji = value;
    notifyListeners();
  }

  void setColorHex(String value) {
    _colorHex = value;
    notifyListeners();
  }

  void setEstimatedMinutes(int? value) {
    final sanitized = TaskEstimate.sanitize(value);
    if (_estimatedMinutes == sanitized) return;
    _estimatedMinutes = sanitized;
    notifyListeners();
  }

  void setSchedule({
    required int startMinutes,
    int? estimatedMinutes,
    required bool reminderEnabled,
  }) {
    final safeStart = DaySchedulePlanner.sanitizeStartMinutes(startMinutes);
    _scheduledStartMinutes = safeStart;
    if (estimatedMinutes != null) {
      _estimatedMinutes = TaskEstimate.sanitize(estimatedMinutes);
    }
    _reminderEnabled = safeStart != null && reminderEnabled;
    notifyListeners();
  }

  void clearSchedule() {
    if (_scheduledStartMinutes == null && !_reminderEnabled) return;
    _scheduledStartMinutes = null;
    _reminderEnabled = false;
    notifyListeners();
  }

  void openScheduleSheet(
    BuildContext context, {
    required Color accentColor,
  }) {
    final now = DateTime.now();
    final settings = SettingsCubit.c(context).state.settings;
    final dayKey = settings.activeDayKey(now);
    final tasksCubit = TasksCubit.maybeOf(context);
    final dayTasks =
        tasksCubit?.state.tasksForDay(
          dayKey,
          dayEndHour: settings.dayEndHour,
        ) ??
        const [];
    final habitsState = HabitsCubit.c(context).state;
    final scheduledHabits = habitsState.activeHabits(settings.habitOrder);
    final completedHabitIds = scheduledHabits
        .where(
          (h) => habitsState.isCompleted(
            habit: h,
            asOf: now,
            settings: settings,
          ),
        )
        .map((h) => h.id)
        .toSet();

    showHabitScheduleSheet(
      context,
      habitName: nameController.text.trim(),
      emoji: _emoji,
      accentColor: accentColor,
      excludeHabitId: habit?.id,
      initialStartMinutes: _scheduledStartMinutes,
      initialEstimatedMinutes: _estimatedMinutes,
      initialReminderEnabled: _reminderEnabled,
      isAlreadyScheduled: _scheduledStartMinutes != null,
      dayTasks: dayTasks,
      scheduledHabits: scheduledHabits,
      completedHabitIds: completedHabitIds,
      now: now,
      settings: settings,
      onSave: ({
        required int startMinutes,
        int? estimatedMinutes,
        required bool reminderEnabled,
      }) {
        setSchedule(
          startMinutes: startMinutes,
          estimatedMinutes: estimatedMinutes,
          reminderEnabled: reminderEnabled,
        );
      },
      onClearSchedule: clearSchedule,
    );
  }

  void submit(BuildContext context) {
    final name = nameController.text.trim();
    if (name.isEmpty) return;

    final rawNotes = notesController.text.trim();
    final notes = rawNotes.isEmpty ? null : rawNotes;

    if (isEdit) {
      final updated = habit!.copyWith(
        name: name,
        emoji: _emoji,
        colorHex: _colorHex,
        notes: notes,
        estimatedMinutes: _estimatedMinutes,
        scheduledStartMinutes: _scheduledStartMinutes,
        reminderEnabled: _scheduledStartMinutes != null && _reminderEnabled,
      );
      HabitsCubit.c(context).updateHabit(updated);
    } else {
      HabitsCubit.c(context).createHabit(
        name: name,
        emoji: _emoji,
        colorHex: _colorHex,
        notes: notes,
        estimatedMinutes: _estimatedMinutes,
        scheduledStartMinutes: _scheduledStartMinutes,
        reminderEnabled: _scheduledStartMinutes != null && _reminderEnabled,
      );
    }
    Navigator.pop(context);
  }

  void confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        App.init(ctx);
        return AlertDialog(
          backgroundColor: AppTheme.c.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Delete “${habit?.name}”?',
            style: AppText.h3b.cl(AppTheme.c.text),
          ),
          content: Text(
            'This erases its streak history. This cannot be undone.',
            style: AppText.b1.cl(AppTheme.c.subText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: AppText.b1.cl(AppTheme.c.subText)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                HabitsCubit.c(context).deleteHabit(habit!);
                Navigator.pop(context); // close form
              },
              child: Text('Delete', style: AppText.b1b.cl(AppTheme.c.error)),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    notesController.dispose();
    super.dispose();
  }
}
