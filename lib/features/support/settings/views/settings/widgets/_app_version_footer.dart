part of '../settings.dart';

class _AppVersionFooter extends StatelessWidget {
  const _AppVersionFooter();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final versionLabel = _ScreenState.s(context, true).versionLabel;

    return Column(
      children: [
        Text(versionLabel, style: AppText.b2.cl(AppTheme.c.inkFaint)),
        Space.y.t04,
        Text(
          'Keep the streak going 🔥',
          style: AppText.l1.cl(AppTheme.c.inkMuted),
        ),
      ],
    );
  }
}
