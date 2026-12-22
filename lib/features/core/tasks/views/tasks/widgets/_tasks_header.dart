part of '../tasks.dart';

class _TasksHeader extends StatelessWidget {
  final int openCount;
  final int attentionCount;
  final bool showFilterButton;
  final bool isFilterActive;
  final VoidCallback onOpenFilter;

  const _TasksHeader({
    required this.openCount,
    required this.attentionCount,
    required this.showFilterButton,
    required this.isFilterActive,
    required this.onOpenFilter,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final String? subtitle;
    if (openCount == 0) {
      subtitle = null;
    } else if (attentionCount > 0) {
      subtitle = '$openCount open · $attentionCount need attention';
    } else {
      subtitle = '$openCount open';
    }

    return Padding(
      padding: Space.sym(20, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tasks', style: AppText.h1b.cl(AppTheme.c.text)),
                if (subtitle != null) ...[
                  Space.yf(2),
                  AppAnimatedText(
                    text: subtitle,
                    style: AppText.b2.cl(
                      attentionCount > 0
                          ? AppTheme.c.warning
                          : AppTheme.c.subText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showFilterButton) ...[
            Space.x.t12,
            AppIconButton(
              icon: Icons.filter_list_rounded,
              tooltip: 'Filter tasks',
              isActive: isFilterActive,
              showDot: isFilterActive,
              onTap: onOpenFilter,
            ),
          ],
        ],
      ),
    );
  }
}
