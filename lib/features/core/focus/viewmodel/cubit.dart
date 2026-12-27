import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/core/lifecycle/sign_out_cleanup_registry.dart';
import 'package:unbroken_mobile/features/core/focus/domain/focus_streak_calculator.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_focus.dart';
import 'package:unbroken_mobile/features/core/focus/models/daily_task_result.dart';
import 'package:unbroken_mobile/features/core/focus/models/focus_item.dart';
import 'package:unbroken_mobile/features/core/focus/repositories/focus_repo.dart';
import 'package:unbroken_mobile/features/core/habits/models/streak_stats.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/cache/cache_service.dart';
import 'package:unbroken_mobile/services/firebase/firebase_config.dart';
import 'package:unbroken_mobile/services/firebase/history_window_helper.dart';
import 'package:unbroken_mobile/services/firebase/sync_status_tracker.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';

part 'state.dart';

/// Observes historical `focus/{dayKey}` documents for Focus Streaks & Progress
/// heatmaps, and accepts one-way derived snapshots from [TasksCubit] via
/// [syncDerivedDay].
class FocusCubit extends Cubit<FocusState> {
  static FocusCubit c(BuildContext context, [bool listen = false]) =>
      BlocProvider.of<FocusCubit>(context, listen: listen);

  static FocusCubit? maybeOf(BuildContext context, [bool listen = false]) {
    try {
      return BlocProvider.of<FocusCubit>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  final FocusRepo _repo;
  final CacheService _cacheService;

  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  String? _currentUid;
  String? _subscribedHotWindowKey;
  int _observedWindowDays = 0;

  List<DailyFocus> _hotFocus = const [];
  final Map<String, List<DailyFocus>> _coldFocusByMonth = {};
  final Set<String> _loadedColdMonths = {};
  final Set<String> _inFlightColdMonths = {};

  bool _hasInitialSnapshot = false;
  bool get hasInitialSnapshot => _hasInitialSnapshot;

  int get observedWindowDays => _observedWindowDays;

  FocusCubit({
    FocusRepo? repo,
    CacheService? cacheService,
  }) : _repo = repo ?? FocusRepo.ins,
       _cacheService = cacheService ?? CacheService.ins,
       super(FocusState.def()) {
    SignOutCleanupRegistry.ins.register(_clearOnSignOut);
  }

  Future<void> _clearOnSignOut() async {
    await _sub?.cancel();
    _sub = null;
    _currentUid = null;
    _subscribedHotWindowKey = null;
    _observedWindowDays = 0;
    _hotFocus = const [];
    _coldFocusByMonth.clear();
    _loadedColdMonths.clear();
    _inFlightColdMonths.clear();
    _hasInitialSnapshot = false;
    if (!isClosed) {
      emit(FocusState.def());
    }
  }

  void ensureHistoryWindowDays(int days) {
    if (days > _observedWindowDays) {
      _observedWindowDays = days;
    }
    final uid = _currentUid;
    if (uid == null) return;

    final buckets = HistoryWindowHelper.coldMonthsForWindow(
      DateTime.now(),
      _observedWindowDays,
    );
    for (final bucket in buckets) {
      if (_loadedColdMonths.contains(bucket.monthKey) ||
          _inFlightColdMonths.contains(bucket.monthKey)) {
        continue;
      }
      unawaited(_loadColdMonth(uid, bucket));
    }
  }

  Future<void> _loadColdMonth(String uid, HistoryMonthBucket bucket) async {
    _inFlightColdMonths.add(bucket.monthKey);
    try {
      final syncKey = 'focus_month_${uid}_${bucket.monthKey}';
      final lastSync = await _cacheService.getLastSearchTime(syncKey);
      final preferCache =
          lastSync != null &&
          DateTime.now().difference(lastSync) <
              FirebaseConfig.coldMonthCacheTtl;

      final rawList = await _repo.fetchFocusRange(
        uid,
        startKey: bucket.startKey,
        endKeyExclusive: bucket.endKeyExclusive,
        preferCache: preferCache,
      );

      final parsed = <DailyFocus>[];
      for (final m in rawList) {
        try {
          parsed.add(DailyFocus.fromJson(m));
        } catch (e, s) {
          final key = m['logicalDayKey'] ?? 'unknown';
          'Failed to parse cold daily focus ($key): $e'.appLog(
            tag: 'FOCUS',
            level: AppLogLevel.error,
            error: e,
            stackTrace: s,
          );
        }
      }

      if (_currentUid != uid || isClosed) return;
      _coldFocusByMonth[bucket.monthKey] = parsed;
      _loadedColdMonths.add(bucket.monthKey);
      if (!preferCache) {
        await _cacheService.setLastSearchTime(syncKey, DateTime.now());
      }
      _emitMergedFocus(markFetchSuccess: true);
    } catch (e, s) {
      'Failed to load cold focus month (${bucket.monthKey}): $e'.appLog(
        tag: 'FOCUS',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    } finally {
      _inFlightColdMonths.remove(bucket.monthKey);
    }
  }

  List<DailyFocus> _buildMergedFocus() {
    final hotKey = _subscribedHotWindowKey;
    final byDay = <String, DailyFocus>{};
    for (final list in _coldFocusByMonth.values) {
      for (final focus in list) {
        if (hotKey == null || focus.logicalDayKey.compareTo(hotKey) < 0) {
          byDay[focus.logicalDayKey] = focus;
        }
      }
    }
    for (final focus in _hotFocus) {
      byDay[focus.logicalDayKey] = focus;
    }
    return byDay.values.toList();
  }

  void _emitMergedFocus({bool markFetchSuccess = false}) {
    if (isClosed) return;
    final merged = _buildMergedFocus();
    emit(
      state.copyWith(
        focusList: merged,
        fetch: markFetchSuccess ? state.fetch.toSuccess(data: merged) : null,
      ),
    );
  }

  void _subscribeFocus(String uid) {
    final now = DateTime.now();
    final windowKey = HistoryWindowHelper.hotWindowStartKey(now);
    if (_sub != null && _subscribedHotWindowKey == windowKey) return;

    _subscribedHotWindowKey = windowKey;
    final previousSub = _sub;
    if (previousSub != null) {
      unawaited(previousSub.cancel());
    }

    _sub = _repo
        .observeFocus(uid, windowStartKey: windowKey)
        .listen(
          (rawList) {
            final list = <DailyFocus>[];
            for (final m in rawList) {
              try {
                list.add(DailyFocus.fromJson(m));
              } catch (e, s) {
                final key = m['logicalDayKey'] ?? 'unknown';
                'Failed to parse daily focus ($key): $e'.appLog(
                  tag: 'FOCUS',
                  level: AppLogLevel.error,
                  error: e,
                  stackTrace: s,
                );
              }
            }
            _hotFocus = list;
            _hasInitialSnapshot = true;
            _emitMergedFocus(markFetchSuccess: true);
          },
          onError: (Object e, StackTrace s) {
            'Error in observeFocus: $e'.appLog(
              tag: 'FOCUS',
              level: AppLogLevel.error,
              error: e,
              stackTrace: s,
            );
            SyncStatusTracker.ins.reportError();
          },
        );
  }

  void onAppResumed() {
    final uid = _currentUid;
    if (uid == null) return;
    final now = DateTime.now();
    final nextHotKey = HistoryWindowHelper.hotWindowStartKey(now);
    if (nextHotKey != _subscribedHotWindowKey) {
      _subscribeFocus(uid);
      final hotDays = HistoryWindowHelper.hotWindowCoveredDays(now);
      if (_observedWindowDays > hotDays) {
        ensureHistoryWindowDays(_observedWindowDays);
      }
    }
  }

  void startObserving(String uid) {
    if (_currentUid == uid && _sub != null) return;
    _currentUid = uid;
    unawaited(_sub?.cancel());
    _sub = null;
    _subscribedHotWindowKey = null;
    _hotFocus = const [];
    _coldFocusByMonth.clear();
    _loadedColdMonths.clear();
    _inFlightColdMonths.clear();
    _hasInitialSnapshot = false;

    final hotDays = HistoryWindowHelper.hotWindowCoveredDays(DateTime.now());
    if (_observedWindowDays < hotDays) {
      _observedWindowDays = hotDays;
    }

    _subscribeFocus(uid);
    if (_observedWindowDays > hotDays) {
      ensureHistoryWindowDays(_observedWindowDays);
    }
  }

  /// Permanently snapshots and locks [tasks] into `focus/{dayKey}` as a
  /// finalized historical ledger entry. No-op if already finalized.
  Future<void> finalizeDay({
    required String dayKey,
    required List<UpcomingTask> tasks,
  }) =>
      syncDerivedDay(dayKey: dayKey, tasks: tasks, finalize: true);

  /// One-way mirror writing [tasks] into `focus/{dayKey}` as a historical
  /// snapshot for Streaks and Progress heatmaps. No-op when unchanged or
  /// when the day has already been finalized.
  Future<void> syncDerivedDay({
    required String dayKey,
    required List<UpcomingTask> tasks,
    bool onlyIfMissing = false,
    bool finalize = false,
  }) async {
    if (_currentUid == null) return;

    final currentFocus = state.focusForDay(dayKey);
    if (currentFocus.isFinalized) return;

    final currentItems = currentFocus.itemsList;
    if (onlyIfMissing && currentItems.isNotEmpty) return;

    final seenIds = <String>{};
    final derived = <FocusItem>[];
    for (final task in tasks) {
      final trimmed = task.title.trim();
      if (trimmed.isEmpty) continue;
      if (!seenIds.add(task.id)) continue;
      final safeText =
          trimmed.length > 300 ? trimmed.substring(0, 300) : trimmed;
      derived.add(
        FocusItem(
          id: task.id,
          text: safeText,
          done: task.isCompleted,
          estimatedMinutes: TaskEstimate.sanitize(task.estimatedMinutes),
          sourceTaskId: task.id,
        ),
      );
    }

    if (finalize && derived.isEmpty) {
      if (currentItems.isEmpty) return;
      return;
    }

    if (!finalize && _areItemsEqual(currentItems, derived)) return;

    _applyOptimisticFocus(
      dayKey: dayKey,
      items: derived,
      isFinalized: finalize,
    );
    await _commitRemote(
      dayKey: dayKey,
      items: derived,
      isFinalized: finalize,
    );
  }

  static bool _areItemsEqual(List<FocusItem> a, List<FocusItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].text != b[i].text ||
          a[i].done != b[i].done ||
          a[i].estimatedMinutes != b[i].estimatedMinutes ||
          a[i].sourceTaskId != b[i].sourceTaskId) {
        return false;
      }
    }
    return true;
  }

  void _applyOptimisticFocus({
    required String dayKey,
    required List<FocusItem> items,
    bool isFinalized = false,
  }) {
    final validItems = items.where((it) => it.text.trim().isNotEmpty).toList();
    final hotKey = _subscribedHotWindowKey;
    final isHot = hotKey == null || dayKey.compareTo(hotKey) >= 0;

    if (validItems.isEmpty) {
      if (isHot) {
        _hotFocus = List<DailyFocus>.from(_hotFocus)
          ..removeWhere((f) => f.logicalDayKey == dayKey);
      } else {
        final monthKey = HistoryWindowHelper.monthKeyForDayKey(dayKey);
        final cold = _coldFocusByMonth[monthKey];
        if (cold != null) {
          _coldFocusByMonth[monthKey] = List<DailyFocus>.from(cold)
            ..removeWhere((f) => f.logicalDayKey == dayKey);
        }
      }
      _emitMergedFocus();
      return;
    }

    final slotsMap = <String, FocusItem>{};
    for (var i = 0; i < validItems.length; i++) {
      slotsMap[i.toString()] = validItems[i].copyWith(
        id: validItems[i].id.isNotEmpty ? validItems[i].id : 's$i',
      );
    }

    final updated = DailyFocus(
      logicalDayKey: dayKey,
      slots: slotsMap,
      isFinalized: isFinalized,
    );
    if (isHot) {
      _hotFocus = List<DailyFocus>.from(_hotFocus)
        ..removeWhere((f) => f.logicalDayKey == dayKey)
        ..add(updated);
    } else {
      final monthKey = HistoryWindowHelper.monthKeyForDayKey(dayKey);
      _coldFocusByMonth[monthKey] =
          List<DailyFocus>.from(_coldFocusByMonth[monthKey] ?? const [])
            ..removeWhere((f) => f.logicalDayKey == dayKey)
            ..add(updated);
    }
    _emitMergedFocus();
  }

  Future<void> _commitRemote({
    required String dayKey,
    required List<FocusItem> items,
    bool isFinalized = false,
  }) async {
    final uid = _currentUid;
    if (uid == null) return;

    final validItems = items.where((it) => it.text.trim().isNotEmpty).toList();

    if (validItems.isEmpty) {
      try {
        await _repo.deleteFocus(uid, dayKey);
      } on Fault catch (f) {
        if (!isClosed) {
          emit(state.copyWith(action: state.action.toFailed(fault: f)));
        }
      } catch (e, s) {
        if (!isClosed) {
          emit(
            state.copyWith(
              action: state.action.toFailed(
                fault: Fault.fromObjectAndStackTrace(e, s),
              ),
            ),
          );
        }
      }
      return;
    }

    final slotsMap = <String, FocusItem>{};
    for (var i = 0; i < validItems.length; i++) {
      slotsMap[i.toString()] = validItems[i].copyWith(
        id: validItems[i].id.isNotEmpty ? validItems[i].id : 's$i',
      );
    }

    try {
      final jsonSlots = <String, dynamic>{};
      slotsMap.forEach((k, v) => jsonSlots[k] = v.toJson());
      await _repo.upsertFocus(uid, dayKey, {
        'logicalDayKey': dayKey,
        'slots': jsonSlots,
        if (isFinalized) 'isFinalized': true,
      });
    } on Fault catch (f) {
      if (!isClosed) {
        emit(state.copyWith(action: state.action.toFailed(fault: f)));
      }
    } catch (e, s) {
      if (!isClosed) {
        emit(
          state.copyWith(
            action: state.action.toFailed(
              fault: Fault.fromObjectAndStackTrace(e, s),
            ),
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    unawaited(_sub?.cancel());
    return super.close();
  }
}
