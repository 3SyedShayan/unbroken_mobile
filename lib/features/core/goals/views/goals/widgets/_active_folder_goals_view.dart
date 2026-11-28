part of '../goals.dart';

class _ActiveFolderGoalsView extends StatelessWidget {
  final GoalFolder folder;
  final List<Goal> activeGoals;
  final List<Goal> completedGoals;
  final ({int completed, int total}) progress;
  final DateTime today;
  final bool weekStartsMonday;
  final bool showCompleted;
  final bool isPlanningTomorrow;
  final Set<String> todayTitlesLower;
  final VoidCallback onToggleCompletedSection;
  final VoidCallback onEditFolder;
  final VoidCallback onArchiveFolder;
  final void Function(String title, String? targetDateKey) onAddGoal;
  final ValueChanged<Goal> onToggleGoal;
  final ValueChanged<Goal> onPushToToday;
  final ValueChanged<Goal> onDeleteGoal;
  final ValueChanged<Goal> onTapGoal;

  const _ActiveFolderGoalsView({
    required this.folder,
    required this.activeGoals,
    required this.completedGoals,
    required this.progress,
    required this.today,
    required this.weekStartsMonday,
    required this.showCompleted,
    this.isPlanningTomorrow = false,
    required this.todayTitlesLower,
    required this.onToggleCompletedSection,
    required this.onEditFolder,
    required this.onArchiveFolder,
    required this.onAddGoal,
    required this.onToggleGoal,
    required this.onPushToToday,
    required this.onDeleteGoal,
    required this.onTapGoal,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = HabitPalette.parse(folder.colorHex);
    final isEmpty = activeGoals.isEmpty && completedGoals.isEmpty;

    return Padding(
      padding: Space.h.t20,
      child: Column(
        children: [
          Space.y.t16,
          _FolderBannerCard(
            folder: folder,
            progress: progress,
            today: today,
            weekStartsMonday: weekStartsMonday,
            onEditFolder: onEditFolder,
            onArchiveFolder: onArchiveFolder,
          ),
          Space.y.t12,
          _QuickAddGoalBar(
            folderName: folder.name,
            onAddGoal: onAddGoal,
          ),
          Space.y.t12,
          Expanded(
            child: isEmpty
                ? Center(
                    child: Padding(
                      padding: Space.v.t24,
                      child: Text(
                        'No goals in this folder yet.\nAdd one above to get started!',
                        style: AppText.b1.cl(AppTheme.c.subText),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    padding: Space.b.t24,
                    children: [
                      if (activeGoals.isNotEmpty)
                        AnimatedReorderList<Goal>(
                          items: activeGoals,
                          itemKey: (g) => g.id,
                          separator: Space.y.t08,
                          separatorHeight: 8,
                          itemBuilder: (context, goal, _) => GoalTile(
                            goal: goal,
                            folderColor: color,
                            today: today,
                            isInToday: todayTitlesLower
                                .contains(goal.title.trim().toLowerCase()),
                            isPlanningTomorrow: isPlanningTomorrow,
                            onToggle: () => onToggleGoal(goal),
                            onTap: () => onTapGoal(goal),
                            onPushToToday: () => onPushToToday(goal),
                            onDelete: () => onDeleteGoal(goal),
                          ),
                        ),
                      if (completedGoals.isNotEmpty) ...[
                        if (activeGoals.isNotEmpty) Space.y.t16,
                        _CompletedSectionHeader(
                          count: completedGoals.length,
                          expanded: showCompleted,
                          onTap: onToggleCompletedSection,
                        ),
                        AnimatedSize(
                          duration: AppProps.fast,
                          curve: Curves.easeOutCubic,
                          child: showCompleted
                              ? Column(
                                  children: [
                                    Space.y.t08,
                                    for (var i = 0;
                                        i < completedGoals.length;
                                        i++) ...[
                                      if (i > 0) Space.y.t08,
                                      GoalTile(
                                        goal: completedGoals[i],
                                        folderColor: color,
                                        today: today,
                                        isInToday: false,
                                        onToggle: () =>
                                            onToggleGoal(completedGoals[i]),
                                        onTap: () =>
                                            onTapGoal(completedGoals[i]),
                                        onPushToToday: () {},
                                        onDelete: () =>
                                            onDeleteGoal(completedGoals[i]),
                                      ),
                                    ],
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CompletedSectionHeader extends StatelessWidget {
  final int count;
  final bool expanded;
  final VoidCallback onTap;

  const _CompletedSectionHeader({
    required this.count,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: Space.v.t04,
        child: Row(
          children: [
            Icon(
              expanded
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.keyboard_arrow_right_rounded,
              size: 18,
              color: AppTheme.c.subText,
            ),
            Space.x.t04,
            Text(
              'Completed ($count)',
              style: AppText.b2b.cl(AppTheme.c.subText),
            ),
          ],
        ),
      ),
    );
  }
}
