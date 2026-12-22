part of 'detail.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final Habit initialHabit;
  bool _disposed = false;
  bool _isDetailsExpanded = false;

  bool get isDetailsExpanded => _isDetailsExpanded;

  void toggleDetailsExpanded() {
    _isDetailsExpanded = !_isDetailsExpanded;
    notifyListeners();
  }

  _ScreenState(BuildContext context, {required this.initialHabit}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !context.mounted) return;
      HabitsCubit.c(context).ensureHistoryWindowDays(135);
    });
  }

  void openEdit(BuildContext context, Habit liveHabit) {
    Navigator.pushNamed(
      context,
      AppRoutes.habitForm,
      arguments: liveHabit,
    );
  }

  void confirmAndToggle({
    required BuildContext context,
    required Habit habit,
    required DateTime targetDay,
    required DateTime today,
    required bool isDone,
    required DaySettings settings,
  }) {
    final isSameDay =
        targetDay.year == today.year &&
        targetDay.month == today.month &&
        targetDay.day == today.day;
    if (isSameDay) {
      HabitsCubit.c(
        context,
      ).toggleCheckInForDay(habit: habit, day: targetDay, settings: settings);
      return;
    }

    final dateFormatted = DateFormat('EEEE, MMM d').format(targetDay);
    final action = isDone ? 'Remove check-in for' : 'Mark as complete for';

    showDialog<void>(
      context: context,
      builder: (ctx) {
        App.init(ctx);
        return AlertDialog(
          backgroundColor: AppTheme.c.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            isDone ? 'Undo Check-in?' : 'Backfill Check-in?',
            style: AppText.h3b.cl(AppTheme.c.text),
          ),
          content: Text(
            '$action $dateFormatted?',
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
                HabitsCubit.c(context).toggleCheckInForDay(
                  habit: habit,
                  day: targetDay,
                  settings: settings,
                );
              },
              child: Text('Confirm', style: AppText.b1b.cl(AppTheme.c.accent)),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
