import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/custom_horizon_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_category_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_form_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_horizon_badge.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_tile.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_reorder_list.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/app_icon_button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/alerts/app_alert_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/misc/app_empty_state.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_goal_category_filter_bar.dart';
part 'widgets/_horizon_detail_header.dart';
part 'widgets/_quick_add_goal_bar.dart';

class GoalHorizonDetailScreen extends StatelessWidget {
  final GoalHorizonRef horizonRef;

  const GoalHorizonDetailScreen({
    super.key,
    required this.horizonRef,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(),
      child: _Body(horizonRef: horizonRef),
    );
  }
}

class _Body extends StatelessWidget {
  final GoalHorizonRef horizonRef;

  const _Body({required this.horizonRef});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final now = DateTime.now();

    return Screen(
      keyboardHandler: true,
      child: Container(
        decoration: BoxDecoration(gradient: AppTheme.c.screenGradient),
        child: SafeArea(
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settingsState) {
              final settings = settingsState.settings;
              final naturalToday = settings.logicalDay(now);
              final activeDayKey = settings.activeDayKey(now);
              final isPlanningTomorrow = settings.isDayEndedEarly(now);

              return BlocBuilder<TasksCubit, TasksState>(
                builder: (context, tasksState) {
                  final todayItems = tasksState.tasksForDay(activeDayKey);
                  final todayTitlesLower = todayItems
                      .map((it) => it.title.trim().toLowerCase())
                      .toSet();
                  final todayGoalIds = todayItems
                      .map((it) => it.sourceGoalId)
                      .whereType<String>()
                      .toSet();

                  return BlocBuilder<GoalsCubit, GoalsState>(
                    builder: (context, goalsState) {
                      final customHorizon = horizonRef.type == GoalHorizonType.custom
                          ? goalsState.customHorizonById(
                              horizonRef.customHorizonId,
                            )
                          : null;
                      final progress =
                          GoalProgressCalculator.computeHorizonProgress(
                        ref: horizonRef,
                        customHorizon: customHorizon,
                        goals: goalsState.goals,
                        tasks: tasksState.tasks,
                        today: naturalToday,
                        weekStartsMonday: settings.weekStartMonday,
                      );

                      final allActive = goalsState.activeGoalsForHorizon(
                        horizonRef,
                      );
                      final allCompleted = goalsState.completedGoalsForHorizon(
                        horizonRef,
                      );

                      final categoryCounts =
                          <String, ({String name, int count})>{};
                      for (final g in allActive) {
                        final cat = GoalCategory.sanitize(g.category);
                        if (cat != null) {
                          final key = GoalCategory.normalizeKey(cat);
                          final prev = categoryCounts[key];
                          categoryCounts[key] = (
                            name: prev?.name ?? cat,
                            count: (prev?.count ?? 0) + 1,
                          );
                        }
                      }
                      final categoriesInUse = categoryCounts.values.toList()
                        ..sort(
                          (a, b) => a.name
                              .toLowerCase()
                              .compareTo(b.name.toLowerCase()),
                        );

                      final selectedCatKey = screenState.selectedCategoryKey;
                      final activeGoals = selectedCatKey == null
                          ? allActive
                          : allActive
                              .where(
                                (g) =>
                                    g.category != null &&
                                    GoalCategory.normalizeKey(g.category!) ==
                                        selectedCatKey,
                              )
                              .toList(growable: false);
                      final completedGoals = selectedCatKey == null
                          ? allCompleted
                          : allCompleted
                              .where(
                                (g) =>
                                    g.category != null &&
                                    GoalCategory.normalizeKey(g.category!) ==
                                        selectedCatKey,
                              )
                              .toList(growable: false);

                      final accentColor = _resolveAccentColor(
                        horizonRef,
                        customHorizon,
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HorizonDetailHeader(
                            horizonRef: horizonRef,
                            customHorizon: customHorizon,
                            progress: progress,
                            today: naturalToday,
                            onBack: () => Navigator.pop(context),
                            onEditCustomHorizon: customHorizon == null
                                ? null
                                : () => screenState.openEditHorizon(
                                      context,
                                      horizon: customHorizon,
                                      linkedGoalCount: allActive.length +
                                          allCompleted.length,
                                    ),
                            onAddGoal: () => screenState.openCreateGoalSheet(
                              context,
                              horizonRef: horizonRef,
                              activeDayKey: activeDayKey,
                              isPlanningTomorrow: isPlanningTomorrow,
                            ),
                          ),
                          Padding(
                            padding: Space.h.t20,
                            child: _QuickAddGoalBar(
                              horizonTitle: progress.title,
                              accentColor: accentColor,
                              availableCategories:
                                  goalsState.availableCategories,
                              onAddGoal: (title, category, targetDateKey) =>
                                  GoalsCubit.c(context).addGoal(
                                horizon: horizonRef.type,
                                customHorizonId: horizonRef.customHorizonId,
                                title: title,
                                category: category,
                                targetDateKey: targetDateKey,
                              ),
                            ),
                          ),
                          if (categoriesInUse.isNotEmpty) ...[
                            Space.y.t12,
                            _GoalCategoryFilterBar(
                              selectedCategoryKey: selectedCatKey,
                              categoriesInUse: categoriesInUse,
                              accentColor: accentColor,
                              onSelect: screenState.setCategoryFilter,
                            ),
                          ],
                          Space.y.t12,
                          Expanded(
                            child: allActive.isEmpty && allCompleted.isEmpty
                                ? AppEmptyState(
                                    icon: GoalHorizonBadge.forHorizon(
                                      type: horizonRef.type,
                                      customHorizon: customHorizon,
                                    ).icon,
                                    title: 'No goals in ${progress.title}',
                                    subtitle:
                                        'Add a goal above or tap + to set a target for this horizon.',
                                  )
                                : activeGoals.isEmpty && completedGoals.isEmpty
                                    ? AppEmptyState(
                                        icon: Icons.filter_list_off_rounded,
                                        title: 'No matching goals',
                                        subtitle:
                                            'Try another category or show all goals.',
                                        actionLabel: 'Show all',
                                        onAction: () =>
                                            screenState.setCategoryFilter(null),
                                      )
                                    : ListView(
                                        keyboardDismissBehavior:
                                            ScrollViewKeyboardDismissBehavior
                                                .onDrag,
                                        padding: Space.only(4, 20, 24, 20),
                                        children: [
                                          if (activeGoals.isNotEmpty)
                                            AnimatedReorderList<Goal>(
                                              items: activeGoals,
                                              itemKey: (g) => g.id,
                                              separator: Space.y.t08,
                                              separatorHeight: 8,
                                              itemBuilder:
                                                  (context, goal, _) =>
                                                      GoalTile(
                                                goal: goal,
                                                accentColor: accentColor,
                                                today: naturalToday,
                                                isInToday: todayGoalIds
                                                        .contains(goal.id) ||
                                                    todayTitlesLower.contains(
                                                      goal.title
                                                          .trim()
                                                          .toLowerCase(),
                                                    ),
                                                isPlanningTomorrow:
                                                    isPlanningTomorrow,
                                                linkedTasks: tasksState
                                                    .tasksForGoal(goal.id),
                                                activeDayKey: activeDayKey,
                                                onToggle: () =>
                                                    GoalsCubit.c(context)
                                                        .toggleGoal(goal),
                                                onTap: () => screenState
                                                    .openEditGoalSheet(
                                                  context,
                                                  goal: goal,
                                                  todayTitlesLower:
                                                      todayTitlesLower,
                                                  todayGoalIds: todayGoalIds,
                                                  isPlanningTomorrow:
                                                      isPlanningTomorrow,
                                                  todayItems: todayItems,
                                                  now: now,
                                                  settings: settings,
                                                ),
                                                onPushToToday: () =>
                                                    screenState.pushToToday(
                                                  context,
                                                  goal,
                                                  todayItems,
                                                  now,
                                                  settings,
                                                ),
                                                onDelete: () =>
                                                    screenState.deleteWithUndo(
                                                  context,
                                                  goal,
                                                ),
                                                onToggleSubtask: (subtask) =>
                                                    TasksCubit.c(context)
                                                        .toggleTask(
                                                  subtask,
                                                  settings: settings,
                                                  activeDayKey: activeDayKey,
                                                ),
                                                onPushSubtaskToToday:
                                                    (subtask) => screenState
                                                        .pushSubtaskToToday(
                                                  context,
                                                  subtask,
                                                  now,
                                                  settings,
                                                ),
                                              ),
                                            ),
                                          if (completedGoals.isNotEmpty) ...[
                                            if (activeGoals.isNotEmpty)
                                              Space.y.t16,
                                            _CompletedHorizonSectionHeader(
                                              count: completedGoals.length,
                                              expanded:
                                                  screenState.showCompleted,
                                              onTap: screenState
                                                  .toggleShowCompleted,
                                              onClear: () => screenState
                                                  .confirmClearCompleted(
                                                context,
                                                horizonRef: horizonRef,
                                                count: completedGoals.length,
                                              ),
                                            ),
                                            AnimatedSize(
                                              duration: AppProps.fast,
                                              curve: Curves.easeOutCubic,
                                              child: screenState.showCompleted
                                                  ? Column(
                                                      children: [
                                                        Space.y.t08,
                                                        for (var i = 0;
                                                            i <
                                                                completedGoals
                                                                    .length;
                                                            i++) ...[
                                                          if (i > 0)
                                                            Space.y.t08,
                                                          GoalTile(
                                                            goal:
                                                                completedGoals[
                                                                    i],
                                                            accentColor:
                                                                accentColor,
                                                            today: naturalToday,
                                                            isInToday: false,
                                                            linkedTasks: tasksState
                                                                .tasksForGoal(
                                                              completedGoals[i]
                                                                  .id,
                                                            ),
                                                            activeDayKey:
                                                                activeDayKey,
                                                            onToggle: () =>
                                                                GoalsCubit.c(
                                                                  context,
                                                                ).toggleGoal(
                                                                  completedGoals[
                                                                      i],
                                                                ),
                                                            onTap: () =>
                                                                screenState
                                                                    .openEditGoalSheet(
                                                              context,
                                                              goal:
                                                                  completedGoals[
                                                                      i],
                                                              todayTitlesLower:
                                                                  todayTitlesLower,
                                                              todayGoalIds:
                                                                  todayGoalIds,
                                                              isPlanningTomorrow:
                                                                  isPlanningTomorrow,
                                                              todayItems:
                                                                  todayItems,
                                                              now: now,
                                                              settings:
                                                                  settings,
                                                            ),
                                                            onPushToToday:
                                                                () {},
                                                            onDelete: () =>
                                                                screenState
                                                                    .deleteWithUndo(
                                                              context,
                                                              completedGoals[i],
                                                            ),
                                                            onToggleSubtask:
                                                                (subtask) =>
                                                                    TasksCubit.c(
                                                              context,
                                                            ).toggleTask(
                                                              subtask,
                                                              settings:
                                                                  settings,
                                                              activeDayKey:
                                                                  activeDayKey,
                                                            ),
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
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Color _resolveAccentColor(
    GoalHorizonRef ref,
    CustomGoalHorizon? customHorizon,
  ) {
    switch (ref.type) {
      case GoalHorizonType.weekly:
        return GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex);
      case GoalHorizonType.monthly:
        return GoalHorizonStyle.colorForHex(GoalHorizonStyle.monthlyColorHex);
      case GoalHorizonType.custom:
        return GoalHorizonStyle.colorForHex(customHorizon?.colorHex);
    }
  }
}

class _CompletedHorizonSectionHeader extends StatelessWidget {
  final int count;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _CompletedHorizonSectionHeader({
    required this.count,
    required this.expanded,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.v.t04,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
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
          ),
          if (expanded)
            GestureDetector(
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: Text(
                'Clear',
                style: AppText.l1b.cl(AppTheme.c.error),
              ),
            ),
        ],
      ),
    );
  }
}
