part of '../onboarding.dart';

class _RulesSlide extends StatelessWidget {
  final VoidCallback onNext;

  const _RulesSlide({required this.onNext});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.h.t24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Space.y.t24,
          const FlameHero(size: 44),
          Space.y.t12,
          Text('How streaks work', style: AppText.h1b.cl(AppTheme.c.text)),
          Space.y.t08,
          Text(
            'Unbroken keeps you honest, with two mercies to keep it kind.',
            style: AppText.b1.cl(AppTheme.c.subText),
          ),
          Space.y.t24,
          Expanded(
            child: ListView(
              children: [
                const _RuleCard(
                  icon: Icons.local_fire_department,
                  title: 'Strict daily check-ins',
                  detail:
                      'Check in every day and your streak grows. Miss a day and it resets to zero.',
                ),
                Space.y.t12,
                const _RuleCard(
                  icon: Icons.nightlight_round,
                  title: 'Two mercies',
                  detail:
                      'The day doesn\'t end until 3 AM — so a late night still counts. And you can always back-fill yesterday if you forgot.',
                ),
                Space.y.t12,
                const _RuleCard(
                  icon: Icons.cloud_done,
                  title: 'Synced & offline ready',
                  detail:
                      'Your data syncs seamlessly across devices, but Unbroken continues to run completely offline anytime.',
                ),
              ],
            ),
          ),
          AppButton(
            label: 'Got it — let\'s go 🔥',
            style: .primary,
            size: .large,
            mainAxisSize: MainAxisSize.max,
            onTap: onNext,
          ),
          Space.y.t20,
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;

  const _RuleCard({
    required this.icon,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.a.t16,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: Space.a.t08,
            decoration: BoxDecoration(
              color: AppTheme.c.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.c.accent, size: 20),
          ),
          Space.x.t12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.b1b.cl(AppTheme.c.text)),
                Space.y.t04,
                Text(detail, style: AppText.b2.cl(AppTheme.c.subText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
