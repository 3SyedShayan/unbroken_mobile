import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_cadence.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal_folder.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/views/folder_form/folder_form.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_tile.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_reorder_list.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_text.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/shimmer/app_shimmer.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

part '_state.dart';
part 'widgets/_active_folder_goals_view.dart';
part 'widgets/_archived_folders_sheet.dart';
part 'widgets/_empty_folders_view.dart';
part 'widgets/_folder_banner_card.dart';
part 'widgets/_folder_carousel.dart';
part 'widgets/_goal_edit_sheet.dart';
part 'widgets/_goals_header.dart';
part 'widgets/_goals_shimmer.dart';
part 'widgets/_quick_add_goal_bar.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (ctx) => _ScreenState(ctx),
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
    final now = DateTime.now();

    return Screen(
      scaffoldBackgroundColor: Colors.transparent,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settingsState) {
          final settings = settingsState.settings;
          final naturalToday = settings.logicalDay(now);
          final activeDayKey = settings.activeDayKey(now);
          final isPlanningTomorrow = settings.isDayEndedEarly(now);

          return BlocBuilder<FocusCubit, FocusState>(
            builder: (context, focusState) {
              final todayItems = focusState.focusForDay(activeDayKey).itemsList;
              final todayTitlesLower = todayItems
                  .map((it) => it.text.trim().toLowerCase())
                  .toSet();

              return BlocBuilder<GoalsCubit, GoalsState>(
                builder: (context, state) {
                  if (state.fetch.isLoading) {
                    return AnimatedSwitcher(
                      duration: AppProps.medium,
                      child: const _GoalsShimmer(
                        key: ValueKey('goals_shimmer'),
                      ),
                    );
                  }

                  final activeFolders = state.activeFolders;
                  final archivedFolders = state.archivedFolders;
                  final selectedFolder = state.selectedFolder;

                  return AnimatedSwitcher(
                    duration: AppProps.medium,
                    child: SafeArea(
                      key: const ValueKey('goals_content'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _GoalsHeader(
                            overall: state.overallProgress,
                            activeFolderCount: activeFolders.length,
                            archivedCount: archivedFolders.length,
                            onAddFolder: () =>
                                screenState.openFolderForm(context),
                            onOpenArchived: () =>
                                screenState.openArchivedFolders(
                                  context,
                                  archivedFolders,
                                  state.folderProgress,
                                ),
                          ),
                          if (activeFolders.isEmpty)
                            Expanded(
                              child: _EmptyFoldersView(
                                onAddFolder: () =>
                                    screenState.openFolderForm(context),
                                onQuickCreate:
                                    (name, cadence, emoji, colorHex) =>
                                        GoalsCubit.c(context).createFolder(
                                          name: name,
                                          cadence: cadence,
                                          emoji: emoji,
                                          colorHex: colorHex,
                                        ),
                              ),
                            )
                          else ...[
                            _FolderCarousel(
                              folders: activeFolders,
                              selectedId: selectedFolder?.id,
                              progressOf: state.folderProgress,
                              onSelect: (id) =>
                                  GoalsCubit.c(context).selectFolder(id),
                              onAddFolder: () =>
                                  screenState.openFolderForm(context),
                              onEditFolder: (f) => screenState.openFolderForm(
                                context,
                                folder: f,
                              ),
                            ),
                            if (selectedFolder != null)
                              Expanded(
                                child: _ActiveFolderGoalsView(
                                  folder: selectedFolder,
                                  activeGoals: state.activeGoalsForFolder(
                                    selectedFolder.id,
                                  ),
                                  completedGoals: state.completedGoalsForFolder(
                                    selectedFolder.id,
                                  ),
                                  progress: state.folderProgress(
                                    selectedFolder.id,
                                  ),
                                  today: naturalToday,
                                  weekStartsMonday: settings.weekStartMonday,
                                  showCompleted: screenState.showCompleted,
                                  isPlanningTomorrow: isPlanningTomorrow,
                                  todayTitlesLower: todayTitlesLower,
                                  onToggleCompletedSection:
                                      screenState.toggleShowCompleted,
                                  onEditFolder: () =>
                                      screenState.openFolderForm(
                                        context,
                                        folder: selectedFolder,
                                      ),
                                  onArchiveFolder: () => GoalsCubit.c(
                                    context,
                                  ).archiveFolder(selectedFolder),
                                  onAddGoal: (title, targetDateKey) =>
                                      GoalsCubit.c(context).addGoal(
                                        folderId: selectedFolder.id,
                                        title: title,
                                        targetDateKey: targetDateKey,
                                      ),
                                  onToggleGoal: (g) =>
                                      GoalsCubit.c(context).toggleGoal(g),
                                  onPushToToday: (g) => screenState.pushToToday(
                                    context,
                                    g,
                                    todayItems,
                                    now,
                                    settings,
                                  ),
                                  onDeleteGoal: (g) =>
                                      screenState.deleteWithUndo(context, g),
                                  onTapGoal: (g) =>
                                      screenState.openGoalEditSheet(
                                        context,
                                        goal: g,
                                        todayTitlesLower: todayTitlesLower,
                                        isPlanningTomorrow: isPlanningTomorrow,
                                        todayItems: todayItems,
                                        now: now,
                                        settings: settings,
                                      ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
