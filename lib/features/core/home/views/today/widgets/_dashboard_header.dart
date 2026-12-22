part of '../today.dart';

class _DashboardHeader extends StatelessWidget {
  final DateTime naturalToday;
  final String greeting;
  final VoidCallback onOpenSettings;

  const _DashboardHeader({
    required this.naturalToday,
    required this.greeting,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final dateLabel = DateFormat('EEE, MMM d').format(naturalToday);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dateLabel,
                style: AppText.b2.cl(AppTheme.c.subText),
              ),
              Space.yf(2),
              AppAnimatedText(
                text: greeting,
                style: AppText.h1b.cl(AppTheme.c.text),
              ),
            ],
          ),
        ),
        Space.x.t12,
        AppIconButton(
          icon: Icons.settings_rounded,
          tooltip: 'Settings',
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}
