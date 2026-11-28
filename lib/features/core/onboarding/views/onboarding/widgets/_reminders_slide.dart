part of '../onboarding.dart';

class _RemindersSlide extends StatelessWidget {
  final VoidCallback onEnable;
  final VoidCallback onSkip;

  const _RemindersSlide({required this.onEnable, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.h.t24,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          const Text('🔔', style: TextStyle(fontSize: 64)),
          Space.y.t24,
          Text('One nudge a day', style: AppText.h1b.cl(AppTheme.c.text)),
          Space.y.t12,
          Text(
            'Around 8 PM, we\'ll send one gentle reminder to check in before the day ends — but only if you still have a habit left to do. No pressure, no spam.',
            style: AppText.b1.cl(AppTheme.c.subText),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          AppButton(
            label: 'Turn on reminders',
            style: .primary,
            size: .large,
            mainAxisSize: MainAxisSize.max,
            onTap: onEnable,
          ),
          Space.y.t12,
          TextButton(
            onPressed: onSkip,
            child: Text('Maybe later', style: AppText.b1.cl(AppTheme.c.inkMuted)),
          ),
          Space.y.t20,
        ],
      ),
    );
  }
}
