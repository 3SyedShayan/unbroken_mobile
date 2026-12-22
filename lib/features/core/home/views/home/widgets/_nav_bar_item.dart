part of '../home.dart';

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool showBadgeDot;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.showBadgeDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = isSelected ? AppTheme.c.accent : AppTheme.c.subText;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: Colors.transparent,
        padding: Space.sym(0, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 24),
                if (showBadgeDot)
                  Positioned(
                    top: -1,
                    right: -3,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: AppTheme.c.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.c.background,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Space.y.t04,
            Text(
              label,
              style: (isSelected ? AppText.l1b : AppText.l1).cl(color),
            ),
          ],
        ),
      ),
    );
  }
}
