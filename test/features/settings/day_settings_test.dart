import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/support/settings/domain/unfinished_tasks_action.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';

class _FakeSettingsRepo extends SettingsRepo {
  _FakeSettingsRepo() : super.test();

  final Map<String, dynamic> localStore = {};
  Map<String, dynamic>? lastRemoteWrite;
  int remoteWriteCount = 0;
  final _ctrl = StreamController<Map<String, dynamic>?>.broadcast();

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async =>
      Map<String, dynamic>.from(localStore);

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {
    localStore.addAll(prefs);
  }

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) => _ctrl.stream;

  @override
  Future<void> updateSettings(
    String uid,
    Map<String, dynamic> settingsData,
  ) async {
    remoteWriteCount++;
    lastRemoteWrite = Map<String, dynamic>.from(settingsData);
  }

  void dispose() => _ctrl.close();
}

void main() {
  group('DaySettings 3:00 AM Day Boundary', () {
    const settings = DaySettings(dayEndHour: 3);

    test('1:30 AM counts towards previous calendar day', () {
      final date = DateTime(2026, 11, 14, 1, 30);
      final logical = settings.logicalDay(date);
      expect(logical, DateTime(2026, 11, 13));
      expect(settings.logicalDayKey(date), '2026-11-13');
    });

    test('3:00 AM counts towards current calendar day', () {
      final date = DateTime(2026, 11, 14, 3, 0);
      final logical = settings.logicalDay(date);
      expect(logical, DateTime(2026, 11, 14));
      expect(settings.logicalDayKey(date), '2026-11-14');
    });

    test('11:59 PM counts towards current calendar day', () {
      final date = DateTime(2026, 11, 14, 23, 59, 59);
      final logical = settings.logicalDay(date);
      expect(logical, DateTime(2026, 11, 14));
      expect(settings.logicalDayKey(date), '2026-11-14');
    });

    test('dayKey and startOfDay roundtrip correctly', () {
      final date = DateTime(2026, 11, 14);
      final key = DaySettings.dayKey(date);
      expect(key, '2026-11-14');
      final parsed = DaySettings.startOfDay(key);
      expect(parsed, DateTime(2026, 11, 14));
    });

    test('startOfDay rejects invalid formats', () {
      expect(DaySettings.startOfDay('invalid'), isNull);
      expect(DaySettings.startOfDay('2026-13-01'), isNull);
      expect(DaySettings.startOfDay('2026-02-32'), isNull);
    });
  });

  group('DaySettings Early Day End (Plan Tomorrow)', () {
    test('normal day without earlyEndedDayKey uses logicalDay', () {
      const settings = DaySettings(dayEndHour: 3);
      final evening = DateTime(2026, 11, 14, 21, 0);
      expect(settings.isDayEndedEarly(evening), isFalse);
      expect(settings.activeDay(evening), DateTime(2026, 11, 14));
      expect(settings.activeDayKey(evening), '2026-11-14');
    });

    test('ending day early advances activeDay by +1 while leaving logicalDay pure', () {
      const settings = DaySettings(
        dayEndHour: 3,
        earlyEndedDayKey: '2026-11-14',
      );
      final evening = DateTime(2026, 11, 14, 21, 0);
      expect(settings.isDayEndedEarly(evening), isTrue);
      expect(settings.logicalDay(evening), DateTime(2026, 11, 14));
      expect(settings.activeDay(evening), DateTime(2026, 11, 15));
      expect(settings.activeDayKey(evening), '2026-11-15');
    });

    test('remains stable past midnight before dayEndHour and auto-expires at dayEndHour', () {
      const settings = DaySettings(
        dayEndHour: 3,
        earlyEndedDayKey: '2026-11-14',
      );
      final lateNight = DateTime(2026, 11, 15, 1, 30);
      expect(settings.isDayEndedEarly(lateNight), isTrue);
      expect(settings.activeDay(lateNight), DateTime(2026, 11, 15));

      final morning = DateTime(2026, 11, 15, 3, 0);
      expect(settings.isDayEndedEarly(morning), isFalse);
      expect(settings.activeDay(morning), DateTime(2026, 11, 15));
    });

    test('handles month-end boundary cleanly without double-advancing', () {
      const settings = DaySettings(
        dayEndHour: 3,
        earlyEndedDayKey: '2026-11-30',
      );
      final evening = DateTime(2026, 11, 30, 22, 0);
      expect(settings.isDayEndedEarly(evening), isTrue);
      expect(settings.activeDay(evening), DateTime(2026, 12, 1));
      expect(settings.activeDayKey(evening), '2026-12-01');
    });

    test('canEndDayEarly only allows 11:00 PM through dayEndHour', () {
      const settings = DaySettings(dayEndHour: 3);

      expect(settings.canEndDayEarly(DateTime(2026, 11, 14, 3, 0)), isFalse);
      expect(settings.canEndDayEarly(DateTime(2026, 11, 14, 14, 30)), isFalse);
      expect(
        settings.canEndDayEarly(DateTime(2026, 11, 14, 22, 59, 59)),
        isFalse,
      );

      expect(settings.canEndDayEarly(DateTime(2026, 11, 14, 23, 0)), isTrue);
      expect(settings.canEndDayEarly(DateTime(2026, 11, 14, 23, 45)), isTrue);
      expect(settings.canEndDayEarly(DateTime(2026, 11, 15, 0, 0)), isTrue);
      expect(settings.canEndDayEarly(DateTime(2026, 11, 15, 1, 30)), isTrue);
      expect(
        settings.canEndDayEarly(DateTime(2026, 11, 15, 2, 59, 59)),
        isTrue,
      );

      // Next logical day begins at 3:00 AM
      expect(settings.canEndDayEarly(DateTime(2026, 11, 15, 3, 0)), isFalse);
    });

    test('canEndDayEarly respects midnight (0) and 6 AM dayEndHour', () {
      const midnightSettings = DaySettings(dayEndHour: 0);
      expect(
        midnightSettings.canEndDayEarly(DateTime(2026, 11, 14, 22, 59)),
        isFalse,
      );
      expect(
        midnightSettings.canEndDayEarly(DateTime(2026, 11, 14, 23, 0)),
        isTrue,
      );
      expect(
        midnightSettings.canEndDayEarly(DateTime(2026, 11, 14, 23, 59)),
        isTrue,
      );
      expect(
        midnightSettings.canEndDayEarly(DateTime(2026, 11, 15, 0, 0)),
        isFalse,
      );

      const sixAmSettings = DaySettings(dayEndHour: 6);
      expect(
        sixAmSettings.canEndDayEarly(DateTime(2026, 11, 14, 22, 59)),
        isFalse,
      );
      expect(
        sixAmSettings.canEndDayEarly(DateTime(2026, 11, 15, 5, 59)),
        isTrue,
      );
      expect(
        sixAmSettings.canEndDayEarly(DateTime(2026, 11, 15, 6, 0)),
        isFalse,
      );
    });

    test('SettingsCubit.endDayEarly is permanent for the current logical day, ignores stale null snapshots, and clears only on next day', () async {
      final repo = _FakeSettingsRepo();
      final cubit = SettingsCubit(
        repo: repo,
        clock: () => DateTime(2026, 11, 14, 23, 15),
      );
      await cubit.startObserving('u1@example.com');

      await cubit.endDayEarly(
        now: DateTime(2026, 11, 14, 15, 0),
        uid: 'u1@example.com',
      );
      await cubit.endDayEarly(
        now: DateTime(2026, 11, 14, 22, 59, 59),
        uid: 'u1@example.com',
      );
      expect(cubit.state.settings.earlyEndedDayKey, isNull);
      expect(repo.remoteWriteCount, 0);

      await cubit.endDayEarly(
        now: DateTime(2026, 11, 14, 23, 0),
        uid: 'u1@example.com',
      );
      expect(cubit.state.settings.earlyEndedDayKey, '2026-11-14');
      expect(repo.remoteWriteCount, 1);

      // Stale remote snapshot with earlyEndedDayKey == null must not roll back the ended day
      repo._ctrl.add({'dayEndHour': 3, 'earlyEndedDayKey': null});
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.settings.earlyEndedDayKey, '2026-11-14');

      // Pruning on the same logical day (late night 1:30 AM) keeps earlyEndedDayKey set
      await cubit.pruneExpiredEarlyEnd(
        now: DateTime(2026, 11, 15, 1, 30),
        uid: 'u1@example.com',
      );
      expect(cubit.state.settings.earlyEndedDayKey, '2026-11-14');

      // Once next logical day arrives (3:00 AM), expired earlyEndedDayKey is pruned
      await cubit.pruneExpiredEarlyEnd(
        now: DateTime(2026, 11, 15, 3, 0),
        uid: 'u1@example.com',
      );
      expect(cubit.state.settings.earlyEndedDayKey, isNull);

      await cubit.close();
      repo.dispose();
    });

    test('SettingsCubit.hasInitialSnapshot tracks first remote snapshot and respects remote dayEndHour for earlyEndedDayKey', () async {
      final repo = _FakeSettingsRepo();
      repo.localStore['earlyEndedDayKey'] = '2026-11-14';
      // 4:30 AM on Nov 15: logical day is Nov 15 with default dayEndHour=3,
      // but STILL Nov 14 when remote dayEndHour=6.
      final cubit = SettingsCubit(
        repo: repo,
        clock: () => DateTime(2026, 11, 15, 4, 30),
      );
      expect(cubit.hasInitialSnapshot, isFalse);

      final observeFuture = cubit.startObserving('u1@example.com');
      await Future<void>.delayed(Duration.zero);
      repo._ctrl.add({'dayEndHour': 6, 'earlyEndedDayKey': null});
      await observeFuture;

      expect(cubit.hasInitialSnapshot, isTrue);
      expect(cubit.state.settings.dayEndHour, 6);
      expect(cubit.state.settings.earlyEndedDayKey, '2026-11-14');

      await cubit.close();
      repo.dispose();
    });
  });

  group('UnfinishedTasksAction Settings & Migration', () {
    test('defaults to sendToTasks and parses storage keys cleanly', () {
      const settings = DaySettings();
      expect(settings.unfinishedTasksAction, UnfinishedTasksAction.sendToTasks);
      expect(
        UnfinishedTasksAction.fromStorageKey('rolloverToToday'),
        UnfinishedTasksAction.rolloverToToday,
      );
      expect(
        UnfinishedTasksAction.fromStorageKey('off'),
        UnfinishedTasksAction.off,
      );
      expect(
        UnfinishedTasksAction.fromStorageKey('unknown'),
        UnfinishedTasksAction.sendToTasks,
      );
    });

    test('SettingsCubit.setUnfinishedTasksAction persists locally', () async {
      final repo = _FakeSettingsRepo();
      repo.localStore['unfinishedTasksAction'] = 'rolloverToToday';
      final cubit = SettingsCubit(repo: repo);
      await cubit.loadLocal();
      expect(
        cubit.state.settings.unfinishedTasksAction,
        UnfinishedTasksAction.rolloverToToday,
      );

      await cubit.setUnfinishedTasksAction(UnfinishedTasksAction.off);
      expect(
        cubit.state.settings.unfinishedTasksAction,
        UnfinishedTasksAction.off,
      );
      expect(repo.localStore['unfinishedTasksAction'], 'off');
      expect(repo.remoteWriteCount, 0);

      await cubit.close();
      repo.dispose();
    });
  });

  group('Sleep Schedule Settings (Local Cache + Firestore Sync)', () {
    test('defaults to 11:00 PM – 7:00 AM, loads from local cache, and syncs updates to both local and Firestore', () async {
      final repo = _FakeSettingsRepo();
      repo.localStore['sleepTimeMinutes'] = 22 * 60 + 30;
      repo.localStore['wakeTimeMinutes'] = 6 * 60 + 45;
      final cubit = SettingsCubit(repo: repo);
      await cubit.loadLocal();
      expect(cubit.state.settings.sleepTimeMinutes, 22 * 60 + 30);
      expect(cubit.state.settings.wakeTimeMinutes, 6 * 60 + 45);

      await cubit.setSleepTimeMinutes(23 * 60 + 15, 'u1@example.com');
      expect(cubit.state.settings.sleepTimeMinutes, 23 * 60 + 15);
      expect(repo.localStore['sleepTimeMinutes'], 23 * 60 + 15);
      expect(repo.lastRemoteWrite?['sleepTimeMinutes'], 23 * 60 + 15);
      expect(repo.remoteWriteCount, 1);

      await cubit.setWakeTimeMinutes(7 * 60 + 30, 'u1@example.com');
      expect(cubit.state.settings.wakeTimeMinutes, 7 * 60 + 30);
      expect(repo.localStore['wakeTimeMinutes'], 7 * 60 + 30);
      expect(repo.lastRemoteWrite?['wakeTimeMinutes'], 7 * 60 + 30);
      expect(repo.remoteWriteCount, 2);

      await cubit.close();
      repo.dispose();
    });
  });
}

