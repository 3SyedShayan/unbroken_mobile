part of '../onboarding.dart';

class _StarterHabit {
  final String name;
  final String emoji;
  final String colorHex;
  const _StarterHabit(this.name, this.emoji, this.colorHex);
}

const _starters = [
  _StarterHabit('Read 20 pages', '📖', '#3E7BC4'),
  _StarterHabit('Move your body', '🏃', '#E0A32E'),
  _StarterHabit('Meditate', '🧘', '#2FA39A'),
  _StarterHabit('Drink water', '💧', '#3E7BC4'),
];

class _PickHabitSlide extends StatelessWidget {
  final ValueChanged<_StarterHabit> onPicked;
  final VoidCallback onMakeOwn;

  const _PickHabitSlide({
    required this.onPicked,
    required this.onMakeOwn,
  });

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
          Text('Pick your first streak', style: AppText.h1b.cl(AppTheme.c.text)),
          Space.y.t08,
          Text(
            'Start with one small thing you can do today. You can add more later.',
            style: AppText.b1.cl(AppTheme.c.subText),
          ),
          Space.y.t24,
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
              children: [
                for (final starter in _starters)
                  _StarterCard(
                    starter: starter,
                    onTap: () => onPicked(starter),
                  ),
              ],
            ),
          ),
          Space.y.t12,
          Center(
            child: TextButton(
              onPressed: onMakeOwn,
              child: Text(
                'Or create your own habit...',
                style: AppText.b1b.cl(AppTheme.c.accent),
              ),
            ),
          ),
          Space.y.t16,
        ],
      ),
    );
  }
}

class _StarterCard extends StatelessWidget {
  final _StarterHabit starter;
  final VoidCallback onTap;

  const _StarterCard({required this.starter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = HabitPalette.parse(starter.colorHex);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.a.t16,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(starter.emoji, style: const TextStyle(fontSize: 32)),
            Space.y.t12,
            Text(
              starter.name,
              style: AppText.b1b.cl(AppTheme.c.text),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
