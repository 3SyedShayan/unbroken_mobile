import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';

class _FakeGoalsRepo extends GoalsRepo {
  _FakeGoalsRepo() : super.test();

  final List<Map<String, dynamic>> horizons = [];
  final List<Map<String, dynamic>> goals = [];
  final List<String> savedCategories = [];
  final _horizonsController =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  final _goalsController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  bool shouldThrowOnWrite = false;
  int upsertHorizonCalls = 0;
  int deleteHorizonCalls = 0;
  int upsertGoalCalls = 0;
  int deleteGoalCalls = 0;
  int deleteGoalsCalls = 0;

  @override
  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) {
    scheduleMicrotask(() => _horizonsController.add(List.from(horizons)));
    return _horizonsController.stream;
  }

  @override
  Stream<List<Map<String, dynamic>>> observeGoals(String uid) {
    scheduleMicrotask(() => _goalsController.add(List.from(goals)));
    return _goalsController.stream;
  }

  @override
  Future<void> upsertHorizon(
    String uid,
    Map<String, dynamic> horizonData, {
    bool isUpdate = false,
  }) async {
    upsertHorizonCalls++;
    if (shouldThrowOnWrite) throw Exception('write error');
    final idx = horizons.indexWhere((h) => h['id'] == horizonData['id']);
    if (idx >= 0) {
      horizons[idx] = Map.from(horizonData);
    } else {
      horizons.add(Map.from(horizonData));
    }
    _horizonsController.add(List.from(horizons));
  }

  @override
  Future<void> deleteHorizon(
    String uid,
    String horizonId, {
    required bool moveGoalsToMonthly,
  }) async {
    deleteHorizonCalls++;
    if (shouldThrowOnWrite) throw Exception('delete error');
    horizons.removeWhere((h) => h['id'] == horizonId);
    if (moveGoalsToMonthly) {
      for (var i = 0; i < goals.length; i++) {
        if (goals[i]['customHorizonId'] == horizonId) {
          goals[i] = {
            ...goals[i],
            'horizon': 'monthly',
            'customHorizonId': null,
          };
        }
      }
    } else {
      goals.removeWhere((g) => g['customHorizonId'] == horizonId);
    }
    _horizonsController.add(List.from(horizons));
    _goalsController.add(List.from(goals));
  }

  @override
  Future<void> upsertGoal(
    String uid,
    Map<String, dynamic> goalData, {
    bool isUpdate = false,
  }) async {
    upsertGoalCalls++;
    if (shouldThrowOnWrite) throw Exception('goal write error');
    final idx = goals.indexWhere((g) => g['id'] == goalData['id']);
    if (idx >= 0) {
      goals[idx] = Map.from(goalData);
    } else {
      goals.add(Map.from(goalData));
    }
    _goalsController.add(List.from(goals));
  }

  @override
  Future<void> deleteGoal(String uid, String goalId) async {
    deleteGoalCalls++;
    if (shouldThrowOnWrite) throw Exception('goal delete error');
    goals.removeWhere((g) => g['id'] == goalId);
    _goalsController.add(List.from(goals));
  }

  @override
  Future<void> deleteGoals(String uid, List<String> goalIds) async {
    deleteGoalsCalls++;
    if (shouldThrowOnWrite) throw Exception('goals bulk delete error');
    final set = goalIds.toSet();
    goals.removeWhere((g) => set.contains(g['id']));
    _goalsController.add(List.from(goals));
  }

  @override
  Future<List<String>> loadSavedCategories() async => List.from(savedCategories);

  @override
  Future<void> saveCategories(List<String> categories) async {
    savedCategories
      ..clear()
      ..addAll(categories);
  }

  @override
  Future<void> clearSavedCategories() async {
    savedCategories.clear();
  }

  void dispose() {
    _horizonsController.close();
    _goalsController.close();
  }
}

void main() {
  group('Goal Models & Domain Helpers', () {
    test('GoalHorizonType provides expected labels and displayTitles', () {
      expect(GoalHorizonType.weekly.label, 'Weekly');
      expect(GoalHorizonType.weekly.displayTitle, 'This Week');
      expect(GoalHorizonType.monthly.label, 'Monthly');
      expect(GoalHorizonType.monthly.displayTitle, 'This Month');
      expect(GoalHorizonType.custom.label, 'Custom');
      expect(GoalHorizonType.custom.displayTitle, 'Custom');
    });

    test('CustomGoalHorizon serializes and deserializes cleanly', () {
      final horizon = CustomGoalHorizon(
        id: 'gh_1',
        name: 'Q2 Launch',
        startDateKey: '2026-04-01',
        endDateKey: '2026-06-30',
        iconKey: 'rocket',
        colorHex: '#5E5CE6',
        sortOrder: 0,
        createdAt: DateTime(2026, 4, 1),
      );
      final json = horizon.toJson();
      final reconstructed = CustomGoalHorizon.fromJson(json);
      expect(reconstructed.id, 'gh_1');
      expect(reconstructed.name, 'Q2 Launch');
      expect(reconstructed.startDateKey, '2026-04-01');
      expect(reconstructed.endDateKey, '2026-06-30');
      expect(reconstructed.iconKey, 'rocket');
      expect(reconstructed.colorHex, '#5E5CE6');
    });

    test('Goal serializes with horizon, customHorizonId, category, and targetDateKey', () {
      final goal = Goal(
        id: 'g_1',
        title: 'Launch redesign',
        horizon: GoalHorizonType.custom,
        customHorizonId: 'gh_1',
        category: 'Work',
        notes: 'Finish tests',
        targetDateKey: '2026-05-01',
        isCompleted: true,
        completedAt: DateTime(2026, 4, 20),
      );
      final json = goal.toJson();
      final reconstructed = Goal.fromJson(json);
      expect(reconstructed.id, 'g_1');
      expect(reconstructed.horizon, GoalHorizonType.custom);
      expect(reconstructed.customHorizonId, 'gh_1');
      expect(reconstructed.category, 'Work');
      expect(reconstructed.targetDateKey, '2026-05-01');
      expect(reconstructed.isCompleted, isTrue);
    });

    test('GoalCategory sanitizes, deduplicates case-insensitively, and assigns deterministic colors', () {
      expect(GoalCategory.sanitize('   '), isNull);
      expect(GoalCategory.sanitize('  Fitness  '), 'Fitness');
      expect(
        GoalCategory.mergeAvailable(
          ['Work', 'fitness'],
          [
            Goal(id: 'g1', title: 'A', category: 'FITNESS'),
            Goal(id: 'g2', title: 'B', category: 'Health'),
          ],
        ),
        ['fitness', 'Health', 'Work'],
      );
      expect(GoalCategory.colorFor('Work'), GoalCategory.colorFor('work'));
    });

    test('GoalPeriodHelper generates UUID v4 IDs and countdown summaries', () {
      final gId = GoalPeriodHelper.generateGoalId();
      final hId = GoalPeriodHelper.generateHorizonId();
      expect(gId, startsWith('g_'));
      expect(gId.length, 38);
      expect(hId, startsWith('gh_'));
      expect(hId.length, 39);

      final monday = DateTime(2026, 11, 23); // Monday
      expect(
        GoalPeriodHelper.weeklyCountdownLabel(monday, weekStartsMonday: true),
        '7d left',
      );
      expect(
        GoalPeriodHelper.monthlyCountdownLabel(DateTime(2026, 11, 30)),
        'Last day of Nov',
      );

      final custom = CustomGoalHorizon(
        id: 'gh_1',
        name: 'Sprint',
        startDateKey: '2026-11-20',
        endDateKey: '2026-11-25',
      );
      final activeSummary = GoalPeriodHelper.customTimelineSummary(custom, monday);
      expect(activeSummary.rangeLabel, 'Nov 20 – Nov 25');
      expect(activeSummary.countdownLabel, '3d left');
      expect(activeSummary.isEnded, isFalse);

      final endedSummary = GoalPeriodHelper.customTimelineSummary(
        custom,
        DateTime(2026, 11, 28),
      );
      expect(endedSummary.countdownLabel, 'Ended');
      expect(endedSummary.isEnded, isTrue);

      expect(GoalHorizonStyle.iconFor('rocket'), isNotNull);
      expect(GoalHorizonStyle.iconFor('unknown'), GoalHorizonStyle.icons['flag']);
    });
  });

  group('GoalsCubit CRUD & Horizon Transitions', () {
    late _FakeGoalsRepo repo;
    late GoalsCubit cubit;

    setUp(() {
      repo = _FakeGoalsRepo();
      cubit = GoalsCubit(repo: repo);
    });

    tearDown(() async {
      await cubit.close();
      repo.dispose();
    });

    test('startObserving resolves fetch success on goals snapshot even with 0 custom horizons', () async {
      cubit.startObserving('u1@example.com');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(cubit.state.fetch.isSuccess, isTrue);
      expect(cubit.state.customHorizons, isEmpty);
      expect(cubit.state.goals, isEmpty);
    });

    test('createCustomHorizon, updateCustomHorizon, and deleteCustomHorizon with moveGoalsToMonthly', () async {
      cubit.startObserving('u1@example.com');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final created = await cubit.createCustomHorizon(
        name: 'Q2 Launch',
        startDateKey: '2026-04-01',
        endDateKey: '2026-06-30',
        iconKey: 'rocket',
        colorHex: '#5E5CE6',
      );
      expect(created, isNotNull);
      expect(cubit.state.customHorizons.length, 1);

      await cubit.addGoal(
        horizon: GoalHorizonType.custom,
        customHorizonId: created!.id,
        title: 'Ship beta',
        category: 'Work',
      );
      expect(cubit.state.goals.length, 1);
      expect(cubit.state.availableCategories, ['Work']);

      await cubit.deleteCustomHorizon(created.id, moveGoalsToMonthly: true);
      expect(cubit.state.customHorizons, isEmpty);
      expect(cubit.state.goals.length, 1);
      expect(cubit.state.goals.first.horizon, GoalHorizonType.monthly);
      expect(cubit.state.goals.first.customHorizonId, isNull);
    });

    test('deleteCustomHorizon with moveGoalsToMonthly: false deletes linked goals', () async {
      cubit.startObserving('u1@example.com');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final created = await cubit.createCustomHorizon(
        name: 'Temp Sprint',
        startDateKey: '2026-04-01',
        endDateKey: '2026-04-14',
      );
      await cubit.addGoal(
        horizon: GoalHorizonType.custom,
        customHorizonId: created!.id,
        title: 'Draft spec',
      );
      expect(cubit.state.goals.length, 1);

      await cubit.deleteCustomHorizon(created.id, moveGoalsToMonthly: false);
      expect(cubit.state.customHorizons, isEmpty);
      expect(cubit.state.goals, isEmpty);
    });

    test('updateGoal moves goal between Weekly, Monthly, and Custom and clears optional fields', () async {
      cubit.startObserving('u1@example.com');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final h = await cubit.createCustomHorizon(
        name: 'Year 2026',
        startDateKey: '2026-01-01',
        endDateKey: '2026-12-31',
      );

      final goal = await cubit.addGoal(
        horizon: GoalHorizonType.weekly,
        title: 'Write docs',
        category: 'Docs',
        notes: 'Initial note',
        targetDateKey: '2026-12-20',
      );
      expect(goal, isNotNull);

      await cubit.updateGoal(
        goal!,
        title: 'Write full docs',
        horizon: GoalHorizonType.custom,
        customHorizonId: h!.id,
        clearCategory: true,
        clearNotes: true,
        clearTargetDate: true,
      );

      final updated = cubit.state.goals.first;
      expect(updated.title, 'Write full docs');
      expect(updated.horizon, GoalHorizonType.custom);
      expect(updated.customHorizonId, h.id);
      expect(updated.category, isNull);
      expect(updated.notes, isNull);
      expect(updated.targetDateKey, isNull);

      await cubit.updateGoal(updated, horizon: GoalHorizonType.weekly);
      expect(cubit.state.goals.first.horizon, GoalHorizonType.weekly);
      expect(cubit.state.goals.first.customHorizonId, isNull);
    });

    test('toggleGoal, deleteGoal, restoreGoal, and clearCompleted work cleanly', () async {
      cubit.startObserving('u1@example.com');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final g1 = await cubit.addGoal(
        horizon: GoalHorizonType.weekly,
        title: 'Goal 1',
      );
      final g2 = await cubit.addGoal(
        horizon: GoalHorizonType.monthly,
        title: 'Goal 2',
      );

      await cubit.toggleGoal(g1!);
      expect(cubit.state.goals.firstWhere((g) => g.id == g1.id).isCompleted, isTrue);

      await cubit.deleteGoal(g2!.id);
      expect(cubit.state.goals.length, 1);

      await cubit.restoreGoal(g2);
      expect(cubit.state.goals.length, 2);

      await cubit.clearCompleted(ref: const GoalHorizonRef.weekly());
      expect(cubit.state.goals.length, 1);
      expect(cubit.state.goals.first.id, g2.id);
    });
  });
}
