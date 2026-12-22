part of '../goals.dart';

class _CompletedGoalsDropdown extends StatelessWidget {
  final List<Goal> completedGoals;
  final Map<String, CustomGoalHorizon> customHorizonsById;
  final bool expanded;
  final DateTime today;
  final String activeDayKey;
  final bool isPlanningTomorrow;
  final Set<String> todayTitlesLower;
  final Set<String> todayGoalIds;
  final List<UpcomingTask> todayItems;
  final List<UpcomingTask> Function(String goalId) tasksForGoal;
  final VoidCallback onToggleExpand;
  final VoidCallback onClearAll;
  final ValueChanged<Goal> onToggleGoal;
  final ValueChanged<Goal> onTapGoal;
  final ValueChanged<Goal> onDeleteGoal;
  final ValueChanged<UpcomingTask> onToggleSubtask;

  const _CompletedGoalsDropdown({
    required this.completedGoals,
    required this.customHorizonsById,
    required this.expanded,
    required this.today,
    required this.activeDayKey,
    required this.isPlanningTomorrow,
    required this.todayTitlesLower,
    required this.todayGoalIds,
    required this.todayItems,
    required this.tasksForGoal,
    required this.onToggleExpand,
    required this.onClearAll,
    required this.onToggleGoal,
    required this.onTapGoal,
    required this.onDeleteGoal,
    required this.onToggleSubtask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onToggleExpand,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: Space.sym(14, 12),
              child: Row(
                children: [
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    size: 18,
                    color: AppTheme.c.subText,
                  ),
                  Space.x.t08,
                  GoalHorizonBadge(
                    icon: Icons.check_rounded,
                    color: AppTheme.c.subBackground,
                    iconColor: AppTheme.c.subText,
                  ),
                  Space.x.t12,
                  Expanded(
                    child: Text(
                      'Completed',
                      style: AppText.b1b.cl(AppTheme.c.text),
                    ),
                  ),
                  if (expanded) ...[
                    GestureDetector(
                      onTap: onClearAll,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: Space.sym(6, 2),
                        child: Text(
                          'Clear',
                          style: AppText.l1b.cl(AppTheme.c.error),
                        ),
                      ),
                    ),
                    Space.x.t08,
                  ],
                  Text(
                    '${completedGoals.length}',
                    style: AppText.b1b.cl(AppTheme.c.subText),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AppProps.fast,
            curve: Curves.easeOutCubic,
            child: expanded
                ? Padding(
                    padding: Space.only(0, 12, 12, 12),
                    child: Column(
                      children: [
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: AppTheme.c.divider,
                        ),
                        Space.y.t12,
                        for (var i = 0; i < completedGoals.length; i++) ...[
                          if (i > 0) Space.y.t08,
                          _CompletedGoalItem(
                            goal: completedGoals[i],
                            customHorizon: completedGoals[i].customHorizonId !=
                                    null
                                ? customHorizonsById[
                                    completedGoals[i].customHorizonId]
                                : null,
                            today: today,
                            activeDayKey: activeDayKey,
                            isPlanningTomorrow: isPlanningTomorrow,
                            linkedTasks: tasksForGoal(completedGoals[i].id),
                            onToggleGoal: () => onToggleGoal(completedGoals[i]),
                            onTapGoal: () => onTapGoal(completedGoals[i]),
                            onDeleteGoal: () => onDeleteGoal(completedGoals[i]),
                            onToggleSubtask: onToggleSubtask,
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _CompletedGoalItem extends StatelessWidget {
  final Goal goal;
  final CustomGoalHorizon? customHorizon;
  final DateTime today;
  final String activeDayKey;
  final bool isPlanningTomorrow;
  final List<UpcomingTask> linkedTasks;
  final VoidCallback onToggleGoal;
  final VoidCallback onTapGoal;
  final VoidCallback onDeleteGoal;
  final ValueChanged<UpcomingTask> onToggleSubtask;

  const _CompletedGoalItem({
    required this.goal,
    required this.customHorizon,
    required this.today,
    required this.activeDayKey,
    required this.isPlanningTomorrow,
    required this.linkedTasks,
    required this.onToggleGoal,
    required this.onTapGoal,
    required this.onDeleteGoal,
    required this.onToggleSubtask,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final Color accentColor;
    final String horizonTag;
    switch (goal.horizon) {
      case GoalHorizonType.weekly:
        accentColor =
            GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex);
        horizonTag = 'Weekly';
      case GoalHorizonType.monthly:
        accentColor =
            GoalHorizonStyle.colorForHex(GoalHorizonStyle.monthlyColorHex);
        horizonTag = 'Monthly';
      case GoalHorizonType.custom:
        accentColor = GoalHorizonStyle.colorForHex(customHorizon?.colorHex);
        horizonTag = customHorizon?.name ?? 'Custom';
    }

    return GoalTile(
      goal: goal,
      accentColor: accentColor,
      horizonTag: horizonTag,
      today: today,
      isInToday: false,
      isPlanningTomorrow: isPlanningTomorrow,
      linkedTasks: linkedTasks,
      activeDayKey: activeDayKey,
      onToggle: onToggleGoal,
      onTap: onTapGoal,
      onPushToToday: () {},
      onDelete: onDeleteGoal,
      onToggleSubtask: onToggleSubtask,
    );
  }
}
