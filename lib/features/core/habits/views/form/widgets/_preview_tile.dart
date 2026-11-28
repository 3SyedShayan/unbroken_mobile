part of '../form.dart';

class _PreviewTile extends StatelessWidget {
  final String name;
  final String emoji;
  final Color color;

  const _PreviewTile({
    required this.name,
    required this.emoji,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final displayName = name.trim().isEmpty ? 'Your habit' : name.trim();

    return Container(
      padding: Space.a.t16,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                emoji.isEmpty ? '🔥' : emoji,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          Space.x.t16,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: AppText.h3b.cl(
                    name.trim().isEmpty ? AppTheme.c.hint : AppTheme.c.text,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Space.y.t04,
                Text(
                  'Daily · 0 day streak',
                  style: AppText.b2.cl(AppTheme.c.subText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
