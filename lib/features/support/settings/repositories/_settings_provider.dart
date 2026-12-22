part of 'settings_repo.dart';

class _SettingsProvider {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection(Collections.users).doc(uid);

  Stream<Map<String, dynamic>?> observeSettings(String uid) {
    return _userDoc(uid).snapshots().map((snapshot) {
      SyncStatusTracker.ins.reportSnapshot(
        isFromCache: snapshot.metadata.isFromCache,
        hasPendingWrites: snapshot.metadata.hasPendingWrites,
      );
      if (!snapshot.exists || snapshot.data() == null) return null;
      return _cleanDoc(snapshot.data()!);
    });
  }

  Future<void> updateSettings(String uid, Map<String, dynamic> raw) async {
    try {
      // In firestore.rules, users doc permits ONLY these 11 fields:
      const allowedKeys = {
        'dayEndHour',
        'atRiskWindowHours',
        'habitOrder',
        'weekStartMonday',
        'hasOnboarded',
        'didCheckInOnce',
        'earlyEndedDayKey',
        'sleepTimeMinutes',
        'wakeTimeMinutes',
        'schemaVersion',
        'updatedAt',
      };

      final payload = <String, dynamic>{};
      for (final entry in raw.entries) {
        if (allowedKeys.contains(entry.key)) {
          payload[entry.key] = entry.value;
        }
      }
      if (payload.containsKey('earlyEndedDayKey')) {
        final rawEarlyKey = payload['earlyEndedDayKey'];
        if (rawEarlyKey is String &&
            RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawEarlyKey)) {
          payload['earlyEndedDayKey'] = rawEarlyKey;
        } else {
          payload['earlyEndedDayKey'] = null;
        }
      }
      if (payload.containsKey('sleepTimeMinutes')) {
        final rawSleep = payload['sleepTimeMinutes'];
        if (rawSleep is num) {
          payload['sleepTimeMinutes'] = rawSleep.toInt().clamp(0, 1439);
        } else {
          payload.remove('sleepTimeMinutes');
        }
      }
      if (payload.containsKey('wakeTimeMinutes')) {
        final rawWake = payload['wakeTimeMinutes'];
        if (rawWake is num) {
          payload['wakeTimeMinutes'] = rawWake.toInt().clamp(0, 1439);
        } else {
          payload.remove('wakeTimeMinutes');
        }
      }
      payload['schemaVersion'] = 1;
      payload['updatedAt'] = FieldValue.serverTimestamp();

      await runOptimisticWrite(
        () => _userDoc(uid).set(payload, SetOptions(merge: true)),
        tag: 'SETTINGS',
      );
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (prefs.containsKey('hasOnboarded')) {
        await sp.setBool('hasOnboarded', prefs['hasOnboarded'] as bool);
      }
      if (prefs.containsKey('didCheckInOnce')) {
        await sp.setBool('didCheckInOnce', prefs['didCheckInOnce'] as bool);
      }
      if (prefs.containsKey('sinkCompletedHabits')) {
        await sp.setBool(
          'sinkCompletedHabits',
          prefs['sinkCompletedHabits'] as bool,
        );
      }
      if (prefs.containsKey('unfinishedTasksAction')) {
        await sp.setString(
          'unfinishedTasksAction',
          prefs['unfinishedTasksAction'] as String,
        );
      }
      if (prefs.containsKey('streakSounds')) {
        await sp.setBool('streakSounds', prefs['streakSounds'] as bool);
      }
      if (prefs.containsKey('reminders')) {
        await sp.setBool('reminders', prefs['reminders'] as bool);
      }
      if (prefs.containsKey('notificationsEnabled')) {
        await sp.setBool(
          'notificationsEnabled',
          prefs['notificationsEnabled'] as bool,
        );
      }
      if (prefs.containsKey('scheduledTaskNotificationsEnabled')) {
        await sp.setBool(
          'scheduledTaskNotificationsEnabled',
          prefs['scheduledTaskNotificationsEnabled'] as bool,
        );
      }
      if (prefs.containsKey('taskRemindersEnabled')) {
        await sp.setBool(
          'taskRemindersEnabled',
          prefs['taskRemindersEnabled'] as bool,
        );
      }
      if (prefs.containsKey('habitRemindersEnabled')) {
        await sp.setBool(
          'habitRemindersEnabled',
          prefs['habitRemindersEnabled'] as bool,
        );
      }
      if (prefs.containsKey('morningReminderEnabled')) {
        await sp.setBool(
          'morningReminderEnabled',
          prefs['morningReminderEnabled'] as bool,
        );
      }
      if (prefs.containsKey('morningReminderTime')) {
        await sp.setString(
          'morningReminderTime',
          prefs['morningReminderTime'] as String,
        );
      }
      if (prefs.containsKey('nightReminderEnabled')) {
        await sp.setBool(
          'nightReminderEnabled',
          prefs['nightReminderEnabled'] as bool,
        );
      }
      if (prefs.containsKey('nightReminderTime')) {
        await sp.setString(
          'nightReminderTime',
          prefs['nightReminderTime'] as String,
        );
      }
      if (prefs.containsKey('activeTaskOngoingEnabled')) {
        await sp.setBool(
          'activeTaskOngoingEnabled',
          prefs['activeTaskOngoingEnabled'] as bool,
        );
      }
      if (prefs.containsKey('activeTaskTimerAlertsEnabled')) {
        await sp.setBool(
          'activeTaskTimerAlertsEnabled',
          prefs['activeTaskTimerAlertsEnabled'] as bool,
        );
      }
      if (prefs.containsKey('progressRange')) {
        await sp.setString(
          'progressRange',
          prefs['progressRange'] as String,
        );
      }
      if (prefs.containsKey('themeMode')) {
        await sp.setString(
          'themeMode',
          prefs['themeMode'] as String,
        );
      }
      if (prefs.containsKey('earlyEndedDayKey')) {
        final rawKey = prefs['earlyEndedDayKey'] as String?;
        if (rawKey != null && rawKey.isNotEmpty) {
          await sp.setString('earlyEndedDayKey', rawKey);
        } else {
          await sp.remove('earlyEndedDayKey');
        }
      }
      if (prefs.containsKey('sleepTimeMinutes')) {
        final rawSleep = prefs['sleepTimeMinutes'];
        if (rawSleep is int) {
          await sp.setInt('sleepTimeMinutes', rawSleep.clamp(0, 1439));
        } else {
          await sp.remove('sleepTimeMinutes');
        }
      }
      if (prefs.containsKey('wakeTimeMinutes')) {
        final rawWake = prefs['wakeTimeMinutes'];
        if (rawWake is int) {
          await sp.setInt('wakeTimeMinutes', rawWake.clamp(0, 1439));
        } else {
          await sp.remove('wakeTimeMinutes');
        }
      }
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<Map<String, dynamic>> loadLocalPreferences() async {
    try {
      final sp = await SharedPreferences.getInstance();
      return {
        'hasOnboarded': sp.getBool('hasOnboarded') ?? false,
        'didCheckInOnce': sp.getBool('didCheckInOnce') ?? false,
        'sinkCompletedHabits': sp.getBool('sinkCompletedHabits') ?? true,
        'unfinishedTasksAction': sp.getString('unfinishedTasksAction') ??
            ((sp.getBool('rolloverTasks') ?? false)
                ? 'rolloverToToday'
                : 'sendToTasks'),
        'streakSounds': sp.getBool('streakSounds') ?? true,
        'reminders': sp.getBool('reminders') ?? false,
        'notificationsEnabled': sp.getBool('notificationsEnabled') ?? true,
        'scheduledTaskNotificationsEnabled':
            sp.getBool('scheduledTaskNotificationsEnabled') ?? true,
        'taskRemindersEnabled': sp.getBool('taskRemindersEnabled') ?? true,
        'habitRemindersEnabled': sp.getBool('habitRemindersEnabled') ?? true,
        'morningReminderEnabled': sp.getBool('morningReminderEnabled') ?? false,
        'morningReminderTime': sp.getString('morningReminderTime') ?? '09:00',
        'nightReminderEnabled': sp.getBool('nightReminderEnabled') ?? false,
        'nightReminderTime': sp.getString('nightReminderTime') ?? '21:00',
        'activeTaskOngoingEnabled':
            sp.getBool('activeTaskOngoingEnabled') ?? true,
        'activeTaskTimerAlertsEnabled':
            sp.getBool('activeTaskTimerAlertsEnabled') ?? true,
        'progressRange': sp.getString('progressRange') ?? '1m',
        'themeMode': sp.getString('themeMode') ?? 'system',
        'earlyEndedDayKey': sp.getString('earlyEndedDayKey'),
        'sleepTimeMinutes': sp.getInt('sleepTimeMinutes'),
        'wakeTimeMinutes': sp.getInt('wakeTimeMinutes'),
      };
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> clearLocalPreferences() async {
    try {
      final sp = await SharedPreferences.getInstance();
      const userScopedKeys = [
        'hasOnboarded',
        'didCheckInOnce',
        'sinkCompletedHabits',
        'rolloverTasks',
        'unfinishedTasksAction',
        'savedTaskCategories',
        'lastDailyRolloverDayKey',
        'streakSounds',
        'reminders',
        'notificationsEnabled',
        'scheduledTaskNotificationsEnabled',
        'taskRemindersEnabled',
        'habitRemindersEnabled',
        'morningReminderEnabled',
        'morningReminderTime',
        'nightReminderEnabled',
        'nightReminderTime',
        'activeTaskOngoingEnabled',
        'activeTaskTimerAlertsEnabled',
        'progressRange',
        'earlyEndedDayKey',
        'sleepTimeMinutes',
        'wakeTimeMinutes',
      ];
      for (final key in userScopedKeys) {
        await sp.remove(key);
      }
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Map<String, dynamic> _cleanDoc(Map<String, dynamic> data) {
    final copy = Map<String, dynamic>.from(data);
    copy.forEach((key, value) {
      if (value is Timestamp) {
        copy[key] = value.toDate().toIso8601String();
      }
    });
    return copy;
  }
}

