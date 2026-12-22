import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_progress_calculator.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';

void main() {
  group('GoalProgressCalculator.goalProgress', () {
    test('standalone goal without linked tasks uses goal.isCompleted', () {
      const incomplete = Goal(id: 'g1', title: 'Write spec');
      final p1 = GoalProgressCalculator.goalProgress(
        goal: incomplete,
        tasks: const [],
      );
      expect(p1.hasSubtasks, isFalse);
      expect(p1.ratio, 0.0);
      expect(p1.percent, 0);
      expect(p1.isEffectivelyCompleted, isFalse);

      final complete = incomplete.copyWith(isCompleted: true);
      final p2 = GoalProgressCalculator.goalProgress(
        goal: complete,
        tasks: const [],
      );
      expect(p2.ratio, 1.0);
      expect(p2.percent, 100);
      expect(p2.isEffectivelyCompleted, isTrue);
    });

    test('goal with linked tasks computes subtask fraction', () {
      const goal = Goal(id: 'g1', title: 'Launch v2');
      final tasks = [
        const UpcomingTask(id: 't1', title: 'Step 1', sourceGoalId: 'g1', isCompleted: true),
        const UpcomingTask(id: 't2', title: 'Step 2', sourceGoalId: 'g1', isCompleted: false),
        const UpcomingTask(id: 't3', title: 'Step 3', sourceGoalId: 'g1', isCompleted: true),
        const UpcomingTask(id: 't4', title: 'Unrelated', sourceGoalId: 'other', isCompleted: false),
      ];

      final p = GoalProgressCalculator.goalProgress(goal: goal, tasks: tasks);
      expect(p.hasSubtasks, isTrue);
      expect(p.completedTasks, 2);
      expect(p.totalTasks, 3);
      expect(p.percent, 67);
      expect(p.isEffectivelyCompleted, isFalse);

      final allDone = [
        tasks[0],
        tasks[1].copyWith(isCompleted: true),
        tasks[2],
      ];
      final pDone = GoalProgressCalculator.goalProgress(goal: goal, tasks: allDone);
      expect(pDone.percent, 100);
      expect(pDone.isEffectivelyCompleted, isTrue);
    });
  });

  group('GoalProgressCalculator.resolveGoalLink', () {
    test('resolves weekly, monthly, and custom horizon goal links with category color', () {
      const custom = CustomGoalHorizon(
        id: 'gh_1',
        name: 'Q2 Launch',
        startDateKey: '2026-04-01',
        endDateKey: '2026-06-30',
        iconKey: 'rocket',
        colorHex: '#5E5CE6',
      );
      const weeklyGoal = Goal(
        id: 'gw',
        title: 'Ship Feature',
        horizon: GoalHorizonType.weekly,
      );
      const customGoal = Goal(
        id: 'gc',
        title: 'Public Beta',
        horizon: GoalHorizonType.custom,
        customHorizonId: 'gh_1',
        category: 'Launch',
      );
      final tasks = [
        const UpcomingTask(id: 't1', title: 'Draft', sourceGoalId: 'gw', isCompleted: true),
        const UpcomingTask(id: 't2', title: 'Test', sourceGoalId: 'gw', isCompleted: false),
      ];

      final weeklyLink = GoalProgressCalculator.resolveGoalLink(
        sourceGoalId: 'gw',
        goals: const [weeklyGoal, customGoal],
        customHorizons: const [custom],
        tasks: tasks,
      );
      expect(weeklyLink, isNotNull);
      expect(weeklyLink!.horizonDisplayLabel, 'Weekly Goal');
      expect(weeklyLink.completedTasks, 1);
      expect(weeklyLink.totalTasks, 2);
      expect(
        weeklyLink.accentColor,
        GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex),
      );

      final customLink = GoalProgressCalculator.resolveGoalLink(
        sourceGoalId: 'gc',
        goals: const [weeklyGoal, customGoal],
        customHorizons: const [custom],
        tasks: tasks,
      );
      expect(customLink, isNotNull);
      expect(customLink!.horizonDisplayLabel, 'Q2 Launch');
      expect(customLink.iconData, GoalHorizonStyle.iconFor('rocket'));
    });
  });

  group('GoalProgressCalculator.computeHorizonProgress', () {
    final wednesday = DateTime(2026, 11, 25); // day 4 of 7 when Sunday-first

    test('computes pace statuses for weekly and monthly horizons', () {
      final completed = GoalProgressCalculator.computeHorizonProgress(
        ref: const GoalHorizonRef.weekly(),
        goals: const [
          Goal(id: 'g1', title: 'A', isCompleted: true),
          Goal(id: 'g2', title: 'B', isCompleted: true),
        ],
        tasks: const [],
        today: wednesday,
      );
      expect(completed.pace, HorizonGoalPace.completed);
      expect(completed.percent, 100);
      expect(completed.isComplete, isTrue);

      final behind = GoalProgressCalculator.computeHorizonProgress(
        ref: const GoalHorizonRef.weekly(),
        goals: const [
          Goal(id: 'g1', title: 'A', isCompleted: true),
          Goal(id: 'g2', title: 'B'),
          Goal(id: 'g3', title: 'C'),
          Goal(id: 'g4', title: 'D'),
        ],
        tasks: const [],
        today: wednesday,
      );
      expect(behind.pace, HorizonGoalPace.behind);
      expect(behind.percent, 25);
    });

    test('computes custom horizon progress weighted by subtasks', () {
      const custom = CustomGoalHorizon(
        id: 'gh_1',
        name: 'Sprint',
        startDateKey: '2026-11-20',
        endDateKey: '2026-11-30',
      );
      final progress = GoalProgressCalculator.computeHorizonProgress(
        ref: const GoalHorizonRef.custom('gh_1'),
        customHorizon: custom,
        goals: const [
          Goal(
            id: 'g1',
            title: 'Build',
            horizon: GoalHorizonType.custom,
            customHorizonId: 'gh_1',
          ),
          Goal(
            id: 'g2',
            title: 'Test',
            horizon: GoalHorizonType.custom,
            customHorizonId: 'gh_1',
            isCompleted: true,
          ),
        ],
        tasks: const [
          UpcomingTask(id: 't1', title: 'Sub 1', sourceGoalId: 'g1', isCompleted: true),
          UpcomingTask(id: 't2', title: 'Sub 2', sourceGoalId: 'g1', isCompleted: false),
        ],
        today: wednesday,
      );
      expect(progress.title, 'Sprint');
      expect(progress.totalGoals, 2);
      expect(progress.completedGoals, 1);
      expect(progress.percent, 75);
      expect(progress.countdownLabel, '6d left');
    });
  });
}
