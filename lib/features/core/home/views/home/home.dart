import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/active_task_banner.dart';
import 'package:unbroken_mobile/features/core/active_task/widgets/active_task_controls_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/views/goals/goals.dart';
import 'package:unbroken_mobile/features/core/home/views/today/today.dart';
import 'package:unbroken_mobile/features/core/progress/views/progress/progress.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/tasks/views/tasks/tasks.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part '_state.dart';
part 'listeners/_goal_task_sync_listener.dart';
part 'widgets/_bottom_nav_bar.dart';
part 'widgets/_nav_bar_item.dart';

class HomeScreen extends StatelessWidget {
  final DateTime Function()? nowBuilder;

  const HomeScreen({super.key, this.nowBuilder});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(),
      child: _Body(nowBuilder: nowBuilder),
    );
  }
}

class _Body extends StatelessWidget {
  final DateTime Function()? nowBuilder;

  const _Body({this.nowBuilder});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);

    return Screen(
      belowBuilders: const [_GoalTaskSyncListener()],
      bottomNavigationBar: _BottomNavBar(nowBuilder: nowBuilder),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: screenState.currentIndex,
                children: [
                  TodayScreen(nowBuilder: nowBuilder),
                  if (screenState.isVisited(1))
                    TasksScreen(
                      onOpenToday: () => screenState.selectTab(0),
                    )
                  else
                    const SizedBox.shrink(),
                  if (screenState.isVisited(2))
                    const GoalsScreen()
                  else
                    const SizedBox.shrink(),
                  if (screenState.isVisited(3))
                    ProgressScreen(
                      onOpenGoals: () => screenState.selectTab(2),
                    )
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
            ActiveTaskBanner(
              onTapBanner: () {
                final activeCubit = ActiveTaskCubit.maybeOf(context);
                if (activeCubit == null || activeCubit.state.session == null) {
                  return;
                }
                showActiveTaskControlsSheet(
                  context,
                  onMarkDone: () => _completeActiveTask(context),
                );
              },
              onMarkDone: () => _completeActiveTask(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeActiveTask(BuildContext context) async {
    final activeCubit = ActiveTaskCubit.maybeOf(context);
    final session = activeCubit?.state.session;
    if (activeCubit == null || session == null) return;
    final settings = SettingsCubit.c(context).state.settings;
    final tasksCubit = TasksCubit.maybeOf(context);
    activeCubit.stopSession();
    await tasksCubit?.completeTaskById(
      taskId: session.taskId,
      settings: settings,
      activeDayKey: session.dayKey,
    );
  }
}
