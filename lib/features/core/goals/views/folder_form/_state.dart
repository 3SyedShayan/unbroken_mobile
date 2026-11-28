part of 'folder_form.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final GoalFolder? folder;
  late final TextEditingController nameController;
  late GoalCadence _cadence;
  late String _emoji;
  late String _colorHex;

  GoalCadence get cadence => _cadence;
  String get emoji => _emoji;
  String get colorHex => _colorHex;
  bool get isEdit => folder != null;

  _ScreenState({this.folder}) {
    nameController = TextEditingController(text: folder?.name ?? '');
    _cadence = folder?.cadence ?? GoalCadence.weekly;
    _emoji = folder?.emoji ?? _cadence.defaultEmoji;
    _colorHex = folder?.colorHex ?? HabitPalette.defaultColor;
  }

  void onCadenceSelected(GoalCadence next) {
    final previousLabel = _cadence.label;
    _cadence = next;
    if (nameController.text.trim().isEmpty ||
        nameController.text.trim() == previousLabel) {
      nameController.text = next.label;
    }
    _emoji = next.defaultEmoji;
    notifyListeners();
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
      final updated = folder!.copyWith(
        name: name,
        cadence: _cadence,
        emoji: _emoji,
        colorHex: _colorHex,
      );
      GoalsCubit.c(context).updateFolder(updated);
    } else {
      GoalsCubit.c(context).createFolder(
        name: name,
        cadence: _cadence,
        emoji: _emoji,
        colorHex: _colorHex,
      );
    }
    Navigator.pop(context);
  }

  void archive(BuildContext context) {
    if (folder == null) return;
    GoalsCubit.c(context).archiveFolder(folder!);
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
            'Delete "${folder?.name}"?',
            style: AppText.h3b.cl(AppTheme.c.text),
          ),
          content: Text(
            'This will delete the folder and all goals inside it. This action cannot be undone.',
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
                GoalsCubit.c(context).deleteFolder(folder!.id);
                Navigator.pop(context);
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
