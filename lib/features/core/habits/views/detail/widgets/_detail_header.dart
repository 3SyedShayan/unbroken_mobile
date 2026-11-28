part of '../detail.dart';

class _DetailHeader extends StatelessWidget {
  final Habit habit;
  final VoidCallback onBack;
  final VoidCallback onEdit;

  const _DetailHeader({
    required this.habit,
    required this.onBack,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Padding(
      padding: Space.sym(16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            color: AppTheme.c.text,
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  habit.emoji.isEmpty ? '🔥' : habit.emoji,
                  style: const TextStyle(fontSize: 20),
                ),
                Space.x.t08,
                Flexible(
                  child: Text(
                    habit.name,
                    style: AppText.h3b.cl(AppTheme.c.text),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_note_rounded, size: 24),
            color: AppTheme.c.text,
          ),
        ],
      ),
    );
  }
}
