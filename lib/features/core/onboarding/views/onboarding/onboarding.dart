import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/flame_hero.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part '_state.dart';
part 'widgets/_pick_habit_slide.dart';
part 'widgets/_reminders_slide.dart';
part 'widgets/_rules_slide.dart';
part 'widgets/_welcome_slide.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context);

    return Screen(
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: SafeArea(
          child: PageView(
            controller: screenState.pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: screenState.onPageChanged,
            children: [
              _WelcomeSlide(onNext: screenState.nextPage),
              _PickHabitSlide(
                onPicked: (starter) => screenState.pickStarterHabit(
                  context,
                  name: starter.name,
                  emoji: starter.emoji,
                  colorHex: starter.colorHex,
                ),
                onMakeOwn: () => screenState.openHabitForm(context),
              ),
              _RulesSlide(onNext: screenState.nextPage),
              _RemindersSlide(
                onEnable: () => screenState.finishOnboarding(
                  context,
                  enableReminders: true,
                ),
                onSkip: () => screenState.finishOnboarding(
                  context,
                  enableReminders: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
