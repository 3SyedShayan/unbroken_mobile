import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/core/lifecycle/sign_out_cleanup_registry.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/repositories/goals_repo.dart';
import 'package:unbroken_mobile/services/firebase/sync_status_tracker.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';

part 'state.dart';

class GoalsCubit extends Cubit<GoalsState> {
  static GoalsCubit c(BuildContext context, [bool listen = false]) =>
      BlocProvider.of<GoalsCubit>(context, listen: listen);

  static GoalsCubit? maybeOf(BuildContext context, [bool listen = false]) {
    try {
      return BlocProvider.of<GoalsCubit>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  final GoalsRepo _repo;
  StreamSubscription<List<Map<String, dynamic>>>? _horizonsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _goalsSub;
  String? _currentUid;

  GoalsCubit({GoalsRepo? repo})
      : _repo = repo ?? GoalsRepo.ins,
        super(GoalsState.def()) {
    SignOutCleanupRegistry.ins.register(_clearOnSignOut);
  }

  Future<void> _clearOnSignOut() async {
    await _horizonsSub?.cancel();
    await _goalsSub?.cancel();
    _horizonsSub = null;
    _goalsSub = null;
    _currentUid = null;
    await _repo.clearSavedCategories();
    if (!isClosed) {
      emit(GoalsState.def());
    }
  }

  void onAppResumed() {
    if (_currentUid != null) {
      startObserving(_currentUid!);
    }
  }

  void startObserving(String uid) {
    if (_currentUid == uid && _goalsSub != null) return;
    _currentUid = uid;

    _horizonsSub?.cancel();
    _goalsSub?.cancel();

    unawaited(_loadSavedCategories());

    _horizonsSub = _repo.observeHorizons(uid).listen(
      (rawList) {
        final horizons = <CustomGoalHorizon>[];
        for (final m in rawList) {
          try {
            horizons.add(CustomGoalHorizon.fromJson(m));
          } catch (e, s) {
            'Failed to parse custom goal horizon (${m['id']}): $e'.appLog(
              tag: 'GOALS',
              level: AppLogLevel.error,
              error: e,
              stackTrace: s,
            );
          }
        }
        if (!isClosed) {
          emit(state.copyWith(customHorizons: horizons));
        }
      },
      onError: (Object e, StackTrace s) {
        'Error in observeHorizons: $e'.appLog(
          tag: 'GOALS',
          level: AppLogLevel.error,
          error: e,
          stackTrace: s,
        );
        SyncStatusTracker.ins.reportError();
      },
    );

    _goalsSub = _repo.observeGoals(uid).listen(
      (rawList) {
        final goals = <Goal>[];
        for (final m in rawList) {
          try {
            goals.add(Goal.fromJson(m));
          } catch (e, s) {
            'Failed to parse goal (${m['id']}): $e'.appLog(
              tag: 'GOALS',
              level: AppLogLevel.error,
              error: e,
              stackTrace: s,
            );
          }
        }
        final mergedCategories = GoalCategory.mergeAvailable(
          state.savedCategories,
          goals,
        );
        if (mergedCategories.length != state.savedCategories.length) {
          unawaited(_repo.saveCategories(mergedCategories));
        }
        if (!isClosed) {
          emit(state.copyWith(
            goals: goals,
            savedCategories: mergedCategories,
            fetch: state.fetch.toSuccess(data: goals),
          ));
        }
      },
      onError: (Object e, StackTrace s) {
        'Error in observeGoals: $e'.appLog(
          tag: 'GOALS',
          level: AppLogLevel.error,
          error: e,
          stackTrace: s,
        );
        SyncStatusTracker.ins.reportError();
        if (!isClosed) {
          emit(state.copyWith(
            fetch: state.fetch.toFailed(
              fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
            ),
          ));
        }
      },
    );
  }

  Future<void> _loadSavedCategories() async {
    final saved = await _repo.loadSavedCategories();
    if (isClosed) return;
    final merged = GoalCategory.mergeAvailable(saved, state.goals);
    if (merged.isNotEmpty) {
      emit(state.copyWith(savedCategories: merged));
    }
  }

  void registerCategory(String category) {
    final clean = GoalCategory.sanitize(category);
    if (clean == null) return;
    final merged = GoalCategory.mergeAvailable(
      [...state.savedCategories, clean],
      state.goals,
    );
    if (merged.length == state.savedCategories.length) return;
    emit(state.copyWith(savedCategories: merged));
    unawaited(_repo.saveCategories(merged));
  }

  Future<CustomGoalHorizon?> createCustomHorizon({
    required String name,
    required String startDateKey,
    required String endDateKey,
    String? iconKey,
    String? colorHex,
  }) async {
    final uid = _currentUid;
    if (uid == null) return null;

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return null;

    final horizonId = GoalPeriodHelper.generateHorizonId();
    final safeName =
        trimmedName.length > 60 ? trimmedName.substring(0, 60) : trimmedName;
    final cleanIcon = (iconKey ?? '').trim().isNotEmpty
        ? iconKey!.trim()
        : GoalHorizonStyle.defaultCustomIconKey;
    final cleanColor = (colorHex ?? '').trim().isNotEmpty
        ? colorHex!.trim()
        : GoalHorizonStyle.defaultCustomColorHex;
    final now = DateTime.now();

    final horizon = CustomGoalHorizon(
      id: horizonId,
      name: safeName,
      startDateKey: startDateKey,
      endDateKey: endDateKey,
      iconKey: cleanIcon,
      colorHex: cleanColor,
      sortOrder: state.customHorizons.length,
      createdAt: now,
      updatedAt: now,
    );

    final prevHorizons = state.customHorizons;
    emit(state.copyWith(
      customHorizons: [...prevHorizons, horizon],
      action: state.action.toLoading(),
    ));

    try {
      await _repo.upsertHorizon(uid, horizon.toJson(), isUpdate: false);
      if (!isClosed) {
        emit(state.copyWith(action: state.action.toSuccess()));
      }
      return horizon;
    } catch (e, s) {
      'Failed to create custom horizon: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          customHorizons: prevHorizons,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
      return null;
    }
  }

  Future<void> updateCustomHorizon(CustomGoalHorizon horizon) async {
    final uid = _currentUid;
    if (uid == null) return;

    final prevHorizons = state.customHorizons;
    final updated = horizon.copyWith(updatedAt: DateTime.now());
    final nextHorizons = [
      for (final h in prevHorizons)
        if (h.id == updated.id) updated else h,
    ];

    emit(state.copyWith(
      customHorizons: nextHorizons,
      action: state.action.toLoading(),
    ));

    try {
      await _repo.upsertHorizon(uid, updated.toJson(), isUpdate: true);
      if (!isClosed) {
        emit(state.copyWith(action: state.action.toSuccess()));
      }
    } catch (e, s) {
      'Failed to update custom horizon: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          customHorizons: prevHorizons,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
    }
  }

  Future<void> deleteCustomHorizon(
    String horizonId, {
    bool moveGoalsToMonthly = true,
  }) async {
    final uid = _currentUid;
    if (uid == null) return;

    final prevHorizons = state.customHorizons;
    final prevGoals = state.goals;
    final remainingHorizons =
        prevHorizons.where((h) => h.id != horizonId).toList();
    final nextGoals = moveGoalsToMonthly
        ? [
            for (final g in prevGoals)
              if (g.customHorizonId == horizonId)
                g.copyWith(
                  horizon: GoalHorizonType.monthly,
                  customHorizonId: null,
                  updatedAt: DateTime.now(),
                )
              else
                g,
          ]
        : prevGoals.where((g) => g.customHorizonId != horizonId).toList();

    emit(state.copyWith(
      customHorizons: remainingHorizons,
      goals: nextGoals,
      action: state.action.toLoading(),
    ));

    try {
      await _repo.deleteHorizon(
        uid,
        horizonId,
        moveGoalsToMonthly: moveGoalsToMonthly,
      );
      if (!isClosed) {
        emit(state.copyWith(action: state.action.toSuccess()));
      }
    } catch (e, s) {
      'Failed to delete custom horizon: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          customHorizons: prevHorizons,
          goals: prevGoals,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
    }
  }

  Future<Goal?> addGoal({
    required GoalHorizonType horizon,
    String? customHorizonId,
    required String title,
    String? category,
    String? notes,
    String? targetDateKey,
  }) async {
    final uid = _currentUid;
    if (uid == null) return null;

    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;

    final effectiveCustomId = horizon == GoalHorizonType.custom
        ? customHorizonId?.trim()
        : null;
    if (horizon == GoalHorizonType.custom &&
        (effectiveCustomId == null || effectiveCustomId.isEmpty)) {
      return null;
    }

    final ref = horizon == GoalHorizonType.custom
        ? GoalHorizonRef.custom(effectiveCustomId!)
        : (horizon == GoalHorizonType.monthly
            ? const GoalHorizonRef.monthly()
            : const GoalHorizonRef.weekly());

    final goalId = GoalPeriodHelper.generateGoalId();
    final existingGoals = state.goalsForHorizon(ref);
    final trimmedNotes = notes?.trim();
    final safeNotes = (trimmedNotes == null || trimmedNotes.isEmpty)
        ? null
        : (trimmedNotes.length > 1000
            ? trimmedNotes.substring(0, 1000)
            : trimmedNotes);
    final safeTitle = trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed;
    final safeCategory = GoalCategory.sanitize(category);
    if (safeCategory != null) {
      registerCategory(safeCategory);
    }

    final now = DateTime.now();
    final goal = Goal(
      id: goalId,
      title: safeTitle,
      horizon: horizon,
      customHorizonId: effectiveCustomId,
      category: safeCategory,
      notes: safeNotes,
      targetDateKey: targetDateKey,
      sortOrder: existingGoals.length,
      createdAt: now,
      updatedAt: now,
    );

    final prevGoals = state.goals;
    emit(state.copyWith(goals: [...prevGoals, goal]));

    try {
      await _repo.upsertGoal(uid, goal.toJson(), isUpdate: false);
      return goal;
    } catch (e, s) {
      'Failed to add goal: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          goals: prevGoals,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
      return null;
    }
  }

  Future<void> toggleGoal(Goal goal) =>
      setGoalCompleted(goal, isCompleted: !goal.isCompleted);

  /// Idempotently sets [goal] completion status and updates Firestore.
  Future<void> setGoalCompleted(
    Goal goal, {
    required bool isCompleted,
  }) async {
    final uid = _currentUid;
    if (uid == null) return;
    if (goal.isCompleted == isCompleted) return;

    final now = DateTime.now();
    final updated = goal.copyWith(
      isCompleted: isCompleted,
      completedAt: isCompleted ? now : null,
      updatedAt: now,
    );

    final prevGoals = state.goals;
    emit(state.copyWith(
      goals: [
        for (final g in prevGoals)
          if (g.id == updated.id) updated else g,
      ],
    ));

    try {
      await _repo.upsertGoal(uid, updated.toJson(), isUpdate: true);
    } catch (e, s) {
      'Failed to update goal completion: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(goals: prevGoals));
      }
    }
  }

  Future<void> updateGoal(
    Goal goal, {
    String? title,
    GoalHorizonType? horizon,
    String? customHorizonId,
    String? category,
    String? notes,
    String? targetDateKey,
    bool clearCategory = false,
    bool clearNotes = false,
    bool clearTargetDate = false,
  }) async {
    final uid = _currentUid;
    if (uid == null) return;

    final rawTitle = title ?? goal.title;
    final trimmedTitle = rawTitle.trim();
    if (trimmedTitle.isEmpty) return;
    final safeTitle =
        trimmedTitle.length > 200 ? trimmedTitle.substring(0, 200) : trimmedTitle;

    final nextHorizon = horizon ?? goal.horizon;
    final String? nextCustomHorizonId;
    if (nextHorizon == GoalHorizonType.custom) {
      final candidate = (customHorizonId ?? goal.customHorizonId)?.trim();
      if (candidate == null || candidate.isEmpty) return;
      nextCustomHorizonId = candidate;
    } else {
      nextCustomHorizonId = null;
    }

    final String? nextCategory;
    if (clearCategory) {
      nextCategory = null;
    } else if (category != null) {
      nextCategory = GoalCategory.sanitize(category);
      if (nextCategory != null) {
        registerCategory(nextCategory);
      }
    } else {
      nextCategory = goal.category;
    }

    String? nextNotes;
    if (clearNotes) {
      nextNotes = null;
    } else if (notes != null) {
      final t = notes.trim();
      nextNotes =
          t.isEmpty ? null : (t.length > 1000 ? t.substring(0, 1000) : t);
    } else {
      nextNotes = goal.notes;
    }

    final String? nextDate =
        clearTargetDate ? null : (targetDateKey ?? goal.targetDateKey);

    final updated = goal.copyWith(
      title: safeTitle,
      horizon: nextHorizon,
      customHorizonId: nextCustomHorizonId,
      category: nextCategory,
      notes: nextNotes,
      targetDateKey: nextDate,
      updatedAt: DateTime.now(),
    );

    final prevGoals = state.goals;
    emit(state.copyWith(
      goals: [
        for (final g in prevGoals)
          if (g.id == updated.id) updated else g,
      ],
    ));

    try {
      await _repo.upsertGoal(uid, updated.toJson(), isUpdate: true);
    } catch (e, s) {
      'Failed to update goal: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(
          goals: prevGoals,
          action: state.action.toFailed(
            fault: e is Fault ? e : Fault.fromObjectAndStackTrace(e, s),
          ),
        ));
      }
    }
  }

  Future<void> deleteGoal(String goalId) async {
    final uid = _currentUid;
    if (uid == null) return;

    final prevGoals = state.goals;
    emit(state.copyWith(
      goals: prevGoals.where((g) => g.id != goalId).toList(),
    ));

    try {
      await _repo.deleteGoal(uid, goalId);
    } catch (e, s) {
      'Failed to delete goal: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(goals: prevGoals));
      }
    }
  }

  Future<void> restoreGoal(Goal goal) async {
    final uid = _currentUid;
    if (uid == null) return;

    final prevGoals = state.goals;
    if (!prevGoals.any((g) => g.id == goal.id)) {
      emit(state.copyWith(goals: [...prevGoals, goal]));
    }

    try {
      await _repo.upsertGoal(uid, goal.toJson(), isUpdate: false);
    } catch (e, s) {
      'Failed to restore goal: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(goals: prevGoals));
      }
    }
  }

  Future<void> clearCompleted({GoalHorizonRef? ref}) async {
    final uid = _currentUid;
    if (uid == null) return;

    final toDelete = state.goals
        .where((g) => g.isCompleted && (ref == null || ref.matchesGoal(g)))
        .map((g) => g.id)
        .toList(growable: false);
    if (toDelete.isEmpty) return;

    final deleteSet = toDelete.toSet();
    final prevGoals = state.goals;
    emit(state.copyWith(
      goals: prevGoals.where((g) => !deleteSet.contains(g.id)).toList(),
    ));

    try {
      await _repo.deleteGoals(uid, toDelete);
    } catch (e, s) {
      'Failed to clear completed goals: $e'.appLog(
        tag: 'GOALS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      if (!isClosed) {
        emit(state.copyWith(goals: prevGoals));
      }
    }
  }

  @override
  Future<void> close() {
    unawaited(_horizonsSub?.cancel());
    unawaited(_goalsSub?.cancel());
    return super.close();
  }
}
