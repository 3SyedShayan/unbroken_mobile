part of '../goals.dart';

class _HorizonRowData {
  final GoalHorizonRef ref;
  final GoalHorizonBadge badge;
  final String title;
  final String subtitle;
  final bool isWarningSubtitle;
  final int activeCount;
  final int? percent;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _HorizonRowData({
    required this.ref,
    required this.badge,
    required this.title,
    required this.subtitle,
    this.isWarningSubtitle = false,
    required this.activeCount,
    this.percent,
    required this.onTap,
    this.onLongPress,
  });
}

class _HorizonListCard extends StatelessWidget {
  final List<_HorizonRowData> rows;

  const _HorizonListCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 62,
                color: AppTheme.c.divider,
              ),
            _HorizonListRow(data: rows[i]),
          ],
        ],
      ),
    );
  }
}

class _HorizonListRow extends StatelessWidget {
  final _HorizonRowData data;

  const _HorizonListRow({required this.data});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: data.onTap,
      onLongPress: data.onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: Space.sym(14, 12),
        child: Row(
          children: [
            data.badge,
            Space.x.t12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    data.title,
                    style: AppText.b1b.cl(AppTheme.c.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (data.subtitle.isNotEmpty) ...[
                    Space.yf(2),
                    Text(
                      data.subtitle,
                      style: AppText.l1.cl(
                        data.isWarningSubtitle
                            ? AppTheme.c.warning
                            : AppTheme.c.subText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Space.x.t08,
            if (data.percent != null) ...[
              Container(
                padding: Space.sym(7, 2),
                decoration: BoxDecoration(
                  color: (data.percent == 100
                          ? AppTheme.c.success
                          : data.badge.color)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${data.percent}%',
                  style: AppText.l1b
                      .cl(
                        data.percent == 100
                            ? AppTheme.c.success
                            : data.badge.color,
                      )
                      .copyWith(fontSize: 10.5),
                ),
              ),
              Space.x.t08,
            ],
            Text(
              '${data.activeCount}',
              style: AppText.b1b.cl(AppTheme.c.subText),
            ),
            Space.x.t04,
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppTheme.c.subText,
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomHorizonsSectionHeader extends StatelessWidget {
  final VoidCallback onNewHorizon;

  const _CustomHorizonsSectionHeader({required this.onNewHorizon});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'MY HORIZONS',
          style: AppText.l1b
              .cl(AppTheme.c.subText)
              .copyWith(letterSpacing: 1.2),
        ),
        GestureDetector(
          onTap: onNewHorizon,
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 15, color: AppTheme.c.accent),
              Space.xf(3),
              Text(
                'New Horizon',
                style: AppText.l1b.cl(AppTheme.c.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NewCustomHorizonStarterCard extends StatelessWidget {
  final VoidCallback onTap;

  const _NewCustomHorizonStarterCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(14, 12),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.c.border, width: 1),
        ),
        child: Row(
          children: [
            GoalHorizonBadge(
              icon: Icons.add_rounded,
              color: AppTheme.c.subBackground,
              iconColor: AppTheme.c.accent,
            ),
            Space.x.t12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Add custom horizon',
                    style: AppText.b1b.cl(AppTheme.c.text),
                  ),
                  Space.yf(2),
                  Text(
                    'Create a named sprint or long-term timeline',
                    style: AppText.l1.cl(AppTheme.c.subText),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppTheme.c.subText,
            ),
          ],
        ),
      ),
    );
  }
}
