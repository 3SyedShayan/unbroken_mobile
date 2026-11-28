part of 'form.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final Habit? habit;
  late final TextEditingController nameController;
  late String _emoji;
  late String _colorHex;

  String get emoji => _emoji;
  String get colorHex => _colorHex;
  bool get isEdit => habit != null;
  bool get canSubmit => nameController.text.trim().isNotEmpty;

  _ScreenState({this.habit}) {
    nameController = TextEditingController(text: habit?.name ?? '');
    _emoji = habit?.emoji ?? '🌱';
    _colorHex = habit?.colorHex ?? HabitPalette.defaultColor;
  }

  void onNameChanged() => notifyListeners();

  void setEmoji(String value) {
    _emoji = value;
    notifyListeners();
  }

  void setColorHex(String value) {
    _colorHex = value;
    notifyListeners();
  }

  void submit(BuildContext context) {
    final name = nameController.text.trim();
    if (name.isEmpty) return;

    if (isEdit) {
      final updated = habit!.copyWith(
        name: name,
        emoji: _emoji,
        colorHex: _colorHex,
      );
      HabitsCubit.c(context).updateHabit(updated);
    } else {
      HabitsCubit.c(context).createHabit(
        name: name,
        emoji: _emoji,
        colorHex: _colorHex,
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
    super.dispose();
  }
}
