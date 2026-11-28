import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/views/goals/goals.dart';
import 'package:unbroken_mobile/features/core/home/views/today/today.dart';
import 'package:unbroken_mobile/features/core/progress/views/progress/progress.dart';
import 'package:unbroken_mobile/features/support/settings/views/settings/settings.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part '_state.dart';
part 'widgets/_bottom_nav_bar.dart';
part 'widgets/_nav_bar_item.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
    final screenState = _ScreenState.s(context, true);

    return Screen(
      bottomNavigationBar: const _BottomNavBar(),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: IndexedStack(
          index: screenState.currentIndex,
          children: [
            const TodayScreen(),
            if (screenState.isVisited(1))
              const GoalsScreen()
            else
              const SizedBox.shrink(),
            if (screenState.isVisited(2))
              const ProgressScreen()
            else
              const SizedBox.shrink(),
            if (screenState.isVisited(3))
              const SettingsScreen()
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}
