part of '../today.dart';

class _EmptyHabitsCard extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyHabitsCard({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.a.t20,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        children: [
          const Text('🔥', style: TextStyle(fontSize: 30)),
          Space.y.t08,
          Text(
            'Build your first daily habit',
            style: AppText.h3b.cl(AppTheme.c.text),
            textAlign: TextAlign.center,
          ),
          Space.y.t04,
          Text(
            'Start small — one consistent check-in each day starts your unbroken streak.',
            style: AppText.b2.cl(AppTheme.c.subText),
            textAlign: TextAlign.center,
          ),
          Space.y.t16,
          AppButton(
            label: 'Create Habit',
            icon: Icons.add_rounded,
            style: .primary,
            size: .small,
            onTap: onCreate,
          ),
        ],
      ),
    );
  }
}
