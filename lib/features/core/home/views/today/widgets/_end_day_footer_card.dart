part of '../today.dart';

class _EndDayFooterCard extends StatelessWidget {
  final bool isUnbroken;
  final VoidCallback onTap;

  const _EndDayFooterCard({
    required this.isUnbroken,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = isUnbroken ? AppTheme.c.accent : AppTheme.c.subText;
    final label = isUnbroken
        ? 'Day complete — plan tomorrow'
        : 'Ready to wrap up?';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(14, 12),
        decoration: BoxDecoration(
          color: isUnbroken
              ? AppTheme.c.accent.withValues(alpha: 0.08)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUnbroken
                ? AppTheme.c.accent.withValues(alpha: 0.35)
                : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.bedtime_outlined, size: 18, color: accent),
            Space.x.t12,
            Expanded(
              child: Text(
                label,
                style: AppText.b2b.cl(
                  isUnbroken ? AppTheme.c.text : AppTheme.c.subText,
                ),
              ),
            ),
            Space.x.t08,
            Text(
              'End Day',
              style: AppText.l1b.cl(accent),
            ),
            Space.x.t04,
            Icon(Icons.chevron_right_rounded, size: 16, color: accent),
          ],
        ),
      ),
    );
  }
}
