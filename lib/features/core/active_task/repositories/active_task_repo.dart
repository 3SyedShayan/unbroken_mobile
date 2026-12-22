import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/services/fault/faults.dart';
import 'package:unbroken_mobile/services/firebase/collections.dart';
import 'package:unbroken_mobile/services/firebase/firestore_write_helper.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';

/// Tier B compact repository for the active task session.
///
/// - Local copy lives in [SharedPreferences] (survives background isolates).
/// - Cloud copy lives at `users/{uid}/active_task/current` so other devices
///   (e.g. macOS) can mirror it. Follows the Map-only public boundary (ADR-013).
class ActiveTaskRepo {
  static ActiveTaskRepo _instance = ActiveTaskRepo._();
  final bool _isTest;

  ActiveTaskRepo._() : _isTest = false;
  factory ActiveTaskRepo() => _instance;

  @visibleForTesting
  ActiveTaskRepo.test() : _isTest = true;

  static ActiveTaskRepo get ins => _instance;

  @visibleForTesting
  static set ins(ActiveTaskRepo repo) => _instance = repo;

  static const String _sessionKey = 'unbroken_active_task_session_v1';
  static const String _pendingCompletedKey =
      'unbroken_active_task_pending_completed_v1';
  static const String _deviceIdKey = 'unbroken_device_id_v1';

  static const List<String> _timestampFields = ['startedAt', 'targetEndAt'];
  static const List<String> _optionalFields = [
    'durationSeconds',
    'targetEndAt',
    'remainingSecondsWhenPaused',
  ];

  /// Stable per-install identifier used to decide which device may ring.
  Future<String> getDeviceId() async {
    if (_isTest) return 'test_device';
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_deviceIdKey);
      if (existing != null && existing.isNotEmpty) return existing;
      final rnd = Random.secure();
      final suffix = List.generate(
        12,
        (_) => rnd.nextInt(36).toRadixString(36),
      ).join();
      final id = 'd_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}$suffix';
      await prefs.setString(_deviceIdKey, id);
      return id;
    } catch (_) {
      return 'd_unknown';
    }
  }

  DocumentReference<Map<String, dynamic>> _doc(String uid) => FirebaseFirestore
      .instance
      .collection(Collections.users)
      .doc(uid)
      .collection(Collections.activeTask)
      .doc(Collections.activeTaskDocId);

  /// Streams the cloud session (`null` when none is active).
  Stream<Map<String, dynamic>?> observeRemote(String uid) {
    if (_isTest) return const Stream.empty();
    return _doc(uid).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      final out = Map<String, dynamic>.from(data)..remove('updatedAt');
      for (final key in _timestampFields) {
        final v = out[key];
        if (v is Timestamp) out[key] = v.toDate().toIso8601String();
      }
      return out;
    });
  }

  Future<void> upsertRemote(String uid, Map<String, dynamic> session) async {
    if (_isTest) return;
    try {
      final payload = Map<String, dynamic>.from(session);

      final taskId = payload['taskId'];
      if (taskId is String && taskId.length > 64) {
        payload['taskId'] = taskId.substring(0, 64);
      }
      final deviceId = payload['startedOnDeviceId'];
      if (deviceId is String && deviceId.length > 64) {
        payload['startedOnDeviceId'] = deviceId.substring(0, 64);
      }
      final title = payload['taskTitle'];
      if (title is String && title.length > 300) {
        payload['taskTitle'] = title.substring(0, 300);
      }

      final durationSecs = payload['durationSeconds'];
      if (durationSecs is int) {
        if (durationSecs < 1) {
          payload.remove('durationSeconds');
        } else if (durationSecs > 172800) {
          payload['durationSeconds'] = 172800;
        }
      }

      final remainingPaused = payload['remainingSecondsWhenPaused'];
      if (remainingPaused is int) {
        payload['remainingSecondsWhenPaused'] = remainingPaused.clamp(0, 172800);
      }

      for (final key in _optionalFields) {
        if (payload[key] == null) payload.remove(key);
      }
      for (final key in _timestampFields) {
        final v = payload[key];
        if (v is String) {
          payload[key] = Timestamp.fromDate(DateTime.parse(v));
        }
      }
      payload['updatedAt'] = FieldValue.serverTimestamp();
      await runOptimisticWrite(
        () => _doc(uid).set(payload, SetOptions(merge: false)),
        tag: 'ACTIVE_TASK',
      );
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> deleteRemote(String uid) async {
    if (_isTest) return;
    try {
      await runOptimisticWrite(() => _doc(uid).delete(), tag: 'ACTIVE_TASK');
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<Map<String, dynamic>?> loadSession() async {
    if (_isTest) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final raw = prefs.getString(_sessionKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (e, s) {
      'Failed to load active task session: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      return null;
    }
  }

  Future<void> saveSession(Map<String, dynamic> data) async {
    if (_isTest) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(data));
    } catch (e, s) {
      'Failed to save active task session: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> clearSession() async {
    if (_isTest) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
    } catch (e, s) {
      'Failed to clear active task session: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Persists a `{taskId, dayKey}` completion recorded from a background
  /// notification action so [FocusCubit] can mark it done on next app resume.
  Future<void> savePendingCompletion(Map<String, dynamic> data) async {
    if (_isTest) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingCompletedKey, jsonEncode(data));
    } catch (e, s) {
      'Failed to save pending task completion: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<Map<String, dynamic>?> consumePendingCompletion() async {
    if (_isTest) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final raw = prefs.getString(_pendingCompletedKey);
      if (raw == null || raw.isEmpty) return null;
      await prefs.remove(_pendingCompletedKey);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (e, s) {
      'Failed to consume pending task completion: $e'.appLog(
        tag: 'ACTIVE_TASK',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
      return null;
    }
  }

  Future<void> clearPendingCompletion() async {
    if (_isTest) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pendingCompletedKey);
    } catch (_) {}
  }
}
