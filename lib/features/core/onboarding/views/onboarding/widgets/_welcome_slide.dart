part of '../onboarding.dart';

class _WelcomeSlide extends StatelessWidget {
  final VoidCallback onNext;

  const _WelcomeSlide({required this.onNext});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.h.t24,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          const FlameHero(size: 80),
          Space.y.t24,
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: AppText.heroStat.copyWith(
                fontSize: 34,
                color: AppTheme.c.text,
                height: 1.15,
              ),
              children: [
                const TextSpan(text: 'Keep the streak\n'),
                TextSpan(
                  text: 'unbroken.',
                  style: TextStyle(color: AppTheme.c.accent),
                ),
              ],
            ),
          ),
          Space.y.t16,
          Text(
            'Pick one small thing. Do it today. Then keep the flame going — one day at a time.',
            style: AppText.b1.cl(AppTheme.c.subText),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          AppButton(
            label: 'Start my first streak',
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
