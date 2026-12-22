part of '../home.dart';

class _BottomNavBar extends StatelessWidget {
  final DateTime Function()? nowBuilder;

  const _BottomNavBar({this.nowBuilder});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final currentIndex = screenState.currentIndex;

    final now = nowBuilder?.call() ?? DateTime.now();
    final settings = context.select<SettingsCubit, DaySettings>(
      (cubit) => cubit.state.settings,
    );
    context.select<SettingsCubit, String>((cubit) => cubit.state.currentDayKey);
    final naturalToday = settings.logicalDay(now);
    final activeDayKey = settings.activeDayKey(now);
    final activeTaskIds = context.select<TasksCubit, Set<String>>(
      (cubit) => cubit.state.tasksForDay(activeDayKey).map((t) => t.id).toSet(),
    );
    final dueTasksCount = context.select<TasksCubit, int>(
      (cubit) => cubit.state.unpushedDueCount(
        today: naturalToday,
        activeDayKey: activeDayKey,
        activeTaskIds: activeTaskIds,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.c.background,
        border: Border(
          top: BorderSide(color: AppTheme.c.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: Space.v.t08,
          child: Row(
            children: [
              Expanded(
                child: _NavBarItem(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Today',
                  isSelected: currentIndex == 0,
                  onTap: () => screenState.selectTab(0),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.upcoming_rounded,
                  label: 'Tasks',
                  isSelected: currentIndex == 1,
                  showBadgeDot: dueTasksCount > 0,
                  onTap: () => screenState.selectTab(1),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.track_changes_rounded,
                  label: 'Goals',
                  isSelected: currentIndex == 2,
                  onTap: () => screenState.selectTab(2),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: Icons.insights_rounded,
                  label: 'Progress',
                  isSelected: currentIndex == 3,
                  onTap: () => screenState.selectTab(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
