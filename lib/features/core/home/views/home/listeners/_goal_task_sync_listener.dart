part of '../home.dart';

/// Keeps parent [Goal] completion status synchronized with its linked subtasks.
class _GoalTaskSyncListener extends StatefulWidget {
  const _GoalTaskSyncListener();

  @override
  State<_GoalTaskSyncListener> createState() => _GoalTaskSyncListenerState();
}

class _GoalTaskSyncListenerState extends State<_GoalTaskSyncListener> {
  final Set<String> _pendingAffectedGoalIds = {};

  @override
  Widget build(BuildContext context) {
    return BlocListener<TasksCubit, TasksState>(
      listenWhen: (prev, curr) {
        if (!prev.fetch.isSuccess ||
            !curr.fetch.isSuccess ||
            prev.tasks == curr.tasks) {
          return false;
        }
        final prevById = <String, ({String? goalId, bool isCompleted})>{
          for (final t in prev.tasks)
            t.id: (goalId: t.sourceGoalId?.trim(), isCompleted: t.isCompleted),
        };
        final currById = <String, ({String? goalId, bool isCompleted})>{
          for (final t in curr.tasks)
            t.id: (goalId: t.sourceGoalId?.trim(), isCompleted: t.isCompleted),
        };

        final affected = <String>{};
        for (final entry in currById.entries) {
          final prevMeta = prevById[entry.key];
          final currMeta = entry.value;
          if (prevMeta == null ||
              prevMeta.goalId != currMeta.goalId ||
              prevMeta.isCompleted != currMeta.isCompleted) {
            if (currMeta.goalId != null && currMeta.goalId!.isNotEmpty) {
              affected.add(currMeta.goalId!);
            }
            if (prevMeta?.goalId != null && prevMeta!.goalId!.isNotEmpty) {
              affected.add(prevMeta.goalId!);
            }
          }
        }
        for (final entry in prevById.entries) {
          if (!currById.containsKey(entry.key)) {
            final gid = entry.value.goalId;
            if (gid != null && gid.isNotEmpty) {
              affected.add(gid);
            }
          }
        }

        if (affected.isEmpty) return false;
        _pendingAffectedGoalIds.addAll(affected);
        return true;
      },
      listener: (context, curr) {
        final affected = Set<String>.from(_pendingAffectedGoalIds);
        _pendingAffectedGoalIds.clear();
        if (affected.isEmpty) return;

        final goalsCubit = GoalsCubit.maybeOf(context);
        if (goalsCubit == null) return;

        final tasksByGoal = <String, List<UpcomingTask>>{};
        for (final task in curr.tasks) {
          final goalId = task.sourceGoalId?.trim();
          if (goalId != null && affected.contains(goalId)) {
            tasksByGoal.putIfAbsent(goalId, () => <UpcomingTask>[]).add(task);
          }
        }

        for (final goalId in affected) {
          final linked = tasksByGoal[goalId] ?? const <UpcomingTask>[];
          if (linked.isEmpty) continue;

          Goal? goal;
          for (final g in goalsCubit.state.goals) {
            if (g.id == goalId) {
              goal = g;
              break;
            }
          }
          if (goal == null) continue;

          final allDone = linked.every((t) => t.isCompleted);
          if (allDone && !goal.isCompleted) {
            unawaited(goalsCubit.setGoalCompleted(goal, isCompleted: true));
          } else if (!allDone && goal.isCompleted) {
            unawaited(goalsCubit.setGoalCompleted(goal, isCompleted: false));
          }
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}
