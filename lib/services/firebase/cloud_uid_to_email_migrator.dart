import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/services/firebase/collections.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';

/// One-time cloud migrator that copies any existing `users/{uid}` root document
/// and subcollections (`habits`, `entries`, `focus`, `goal_horizons`, `goal_items`)
/// into `users/{email}`, sanitizing every document to satisfy `firestore.rules`,
/// and deletes migrated legacy `users/{uid}` documents once writes succeed.
abstract final class CloudUidToEmailMigrator {
  const CloudUidToEmailMigrator._();

  static const List<String> subcollections = [
    'habits',
    'entries',
    'focus',
    'goal_horizons',
    'goal_items',
  ];

  static const Set<String> _allowedEntrySources = {
    'manual',
    'cli',
    'shortcuts',
    'mobile',
  };

  static const Set<String> _allowedEntryPlatforms = {
    'macos',
    'ios',
    'android',
    'web',
  };

  static const Set<String> _allowedFrequencies = {
    'daily',
    'weekdays',
    'threePerWeek',
  };

  static const Set<String> _allowedHorizons = {
    'weekly',
    'monthly',
    'custom',
  };

  static final RegExp _dayKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final RegExp _hexPattern =
      RegExp(r'^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$');
  static final Set<String> _pendingMigrations = <String>{};

  /// Runs migration if needed for the given [uid] and [userEmail].
  static Future<void> migrateIfNeeded({
    required String uid,
    required String? userEmail,
    FirebaseFirestore? firestore,
    SharedPreferences? preferences,
  }) async {
    final targetEmail = Collections.userDocumentId(userEmail);
    if (targetEmail == null || uid.isEmpty || uid == targetEmail) {
      return;
    }

    final flagKey = 'cloud_uid_to_email_migrated_v2_${uid}_$targetEmail';
    if (_pendingMigrations.contains(flagKey)) {
      return;
    }
    _pendingMigrations.add(flagKey);

    final prefs = preferences ?? await SharedPreferences.getInstance();
    if (prefs.getBool(flagKey) == true) {
      return;
    }

    final db = firestore ?? FirebaseFirestore.instance;
    final legacyUserRef = db.collection(Collections.users).doc(uid);
    final targetUserRef = db.collection(Collections.users).doc(targetEmail);

    try {
      final legacyUserDoc =
          await legacyUserRef.get(const GetOptions(source: Source.server));

      final legacyDocsByCollection = <String, List<QueryDocumentSnapshot>>{};
      var hasAnyLegacySubcollectionDocs = false;

      for (final name in subcollections) {
        final snap = await legacyUserRef
            .collection(name)
            .get(const GetOptions(source: Source.server));
        legacyDocsByCollection[name] = snap.docs;
        if (snap.docs.isNotEmpty) {
          hasAnyLegacySubcollectionDocs = true;
        }
      }

      if (!legacyUserDoc.exists && !hasAnyLegacySubcollectionDocs) {
        await prefs.setBool(flagKey, true);
        return;
      }

      final targetUserDoc =
          await targetUserRef.get(const GetOptions(source: Source.server));
      final existingTargetIDs = <String, Set<String>>{};
      for (final name in subcollections) {
        final snap = await targetUserRef
            .collection(name)
            .get(const GetOptions(source: Source.server));
        existingTargetIDs[name] = snap.docs.map((d) => d.id).toSet();
      }

      final copyOps = <_CopyOperation>[];
      final deleteRefs = <DocumentReference>[];
      var skippedCount = 0;

      if (legacyUserDoc.exists && legacyUserDoc.data() != null) {
        final legacyData = legacyUserDoc.data()!;
        if (!targetUserDoc.exists) {
          copyOps.add(
            _CopyOperation(
              targetRef: targetUserRef,
              payload: sanitizedUserPayload(legacyData),
              legacyRef: null,
              description: 'users/$targetEmail',
            ),
          );
        } else if (targetUserDoc.data() != null) {
          final targetData = targetUserDoc.data()!;
          final targetOrder = _stringList(targetData['habitOrder']);
          final legacyOrder = _stringList(legacyData['habitOrder']);
          if (targetOrder.isEmpty && legacyOrder.isNotEmpty) {
            final merged = Map<String, dynamic>.from(targetData);
            merged['habitOrder'] = legacyOrder;
            copyOps.add(
              _CopyOperation(
                targetRef: targetUserRef,
                payload: sanitizedUserPayload(merged),
                legacyRef: null,
                description: 'users/$targetEmail (habitOrder)',
              ),
            );
          }
        }
      }

      for (final name in subcollections) {
        final legacyDocs = legacyDocsByCollection[name] ?? [];
        final existingIds = existingTargetIDs[name] ?? {};
        final targetCol = targetUserRef.collection(name);

        for (final doc in legacyDocs) {
          final rawData = doc.data() as Map<String, dynamic>? ?? {};
          final sanitized = sanitizeSubcollectionDoc(
            collection: name,
            docID: doc.id,
            data: rawData,
          );

          if (sanitized == null) {
            skippedCount++;
            if (name == 'focus') {
              // Empty legacy focus docs violate `slots.size() >= 1` and are safe to drop.
              deleteRefs.add(doc.reference);
            }
            continue;
          }

          if (existingIds.contains(sanitized.id)) {
            deleteRefs.add(doc.reference);
            continue;
          }

          copyOps.add(
            _CopyOperation(
              targetRef: targetCol.doc(sanitized.id),
              payload: sanitized.payload,
              legacyRef: doc.reference,
              description: 'users/$targetEmail/$name/${sanitized.id}',
            ),
          );
        }
      }

      var copiedCount = 0;
      var failedCount = 0;

      // Commit in chunks of up to 450 writes.
      for (var start = 0; start < copyOps.length; start += 450) {
        final end = (start + 450 < copyOps.length) ? start + 450 : copyOps.length;
        final chunk = copyOps.sublist(start, end);
        final batch = db.batch();
        for (final op in chunk) {
          batch.set(op.targetRef, op.payload, SetOptions(merge: false));
        }

        try {
          await batch.commit();
          copiedCount += chunk.length;
          for (final op in chunk) {
            if (op.legacyRef != null) {
              deleteRefs.add(op.legacyRef!);
            }
          }
        } catch (e, s) {
          'Batch commit failed (${chunk.length} ops), falling back to per-doc writes: $e'
              .appLog(
            tag: 'CloudMigration',
            level: AppLogLevel.error,
            error: e,
            stackTrace: s,
          );
          for (final op in chunk) {
            try {
              await op.targetRef.set(op.payload, SetOptions(merge: false));
              copiedCount++;
              if (op.legacyRef != null) {
                deleteRefs.add(op.legacyRef!);
              }
            } catch (err, st) {
              failedCount++;
              'Failed writing ${op.description}: $err'.appLog(
                tag: 'CloudMigration',
                level: AppLogLevel.error,
                error: err,
                stackTrace: st,
              );
            }
          }
        }
      }

      if (failedCount == 0 && legacyUserDoc.exists) {
        deleteRefs.add(legacyUserRef);
      }

      var deletedCount = 0;
      for (var start = 0; start < deleteRefs.length; start += 450) {
        final end =
            (start + 450 < deleteRefs.length) ? start + 450 : deleteRefs.length;
        final chunk = deleteRefs.sublist(start, end);
        final batch = db.batch();
        for (final ref in chunk) {
          batch.delete(ref);
        }
        try {
          await batch.commit();
          deletedCount += chunk.length;
        } catch (e, s) {
          'Cleanup delete batch failed: $e'.appLog(
            tag: 'CloudMigration',
            level: AppLogLevel.error,
            error: e,
            stackTrace: s,
          );
        }
      }

      if (failedCount == 0) {
        await prefs.setBool(flagKey, true);
      }

      'users/$uid -> users/$targetEmail: copied=$copiedCount, skipped=$skippedCount, failed=$failedCount, deleted=$deletedCount'
          .appLog(tag: 'CloudMigration');
    } catch (e, s) {
      'Deferred migration users/$uid -> users/$targetEmail: $e'.appLog(
        tag: 'CloudMigration',
        level: AppLogLevel.error,
        error: e,
        stackTrace: s,
      );
    }
  }

  // ── Subcollection Sanitizers ──────────────────────────────────────

  static ({String id, Map<String, dynamic> payload})? sanitizeSubcollectionDoc({
    required String collection,
    required String docID,
    required Map<String, dynamic> data,
  }) {
    return switch (collection) {
      'habits' => sanitizeHabitPayload(docID: docID, data: data),
      'entries' => sanitizeEntryPayload(docID: docID, data: data),
      'focus' => sanitizeFocusPayload(docID: docID, data: data),
      'goal_horizons' => sanitizeGoalHorizonPayload(docID: docID, data: data),
      'goal_items' => sanitizeGoalItemPayload(docID: docID, data: data),
      _ => null,
    };
  }

  static Map<String, dynamic> sanitizedUserPayload(Map<String, dynamic> data) {
    final dayEndHour = ((data['dayEndHour'] as num?)?.toInt() ?? 3).clamp(0, 23);
    final atRiskWindowHours =
        ((data['atRiskWindowHours'] as num?)?.toInt() ?? 4).clamp(1, 8);
    final habitOrder = _stringList(data['habitOrder']).take(100).toList();
    final weekStartMonday = data['weekStartMonday'] as bool? ?? false;
    final hasOnboarded = data['hasOnboarded'] as bool? ?? false;
    final didCheckInOnce = data['didCheckInOnce'] as bool? ?? false;
    final earlyEndedDayKey = _validDayKey(data['earlyEndedDayKey'] as String?);
    final rawSleep = data['sleepTimeMinutes'];
    final sleepTimeMinutes = rawSleep is num
        ? rawSleep.toInt().clamp(0, 1439)
        : null;
    final rawWake = data['wakeTimeMinutes'];
    final wakeTimeMinutes = rawWake is num
        ? rawWake.toInt().clamp(0, 1439)
        : null;

    return <String, dynamic>{
      'dayEndHour': dayEndHour,
      'atRiskWindowHours': atRiskWindowHours,
      'habitOrder': habitOrder,
      'weekStartMonday': weekStartMonday,
      'hasOnboarded': hasOnboarded,
      'didCheckInOnce': didCheckInOnce,
      'earlyEndedDayKey': ?earlyEndedDayKey,
      'sleepTimeMinutes': ?sleepTimeMinutes,
      'wakeTimeMinutes': ?wakeTimeMinutes,
      'schemaVersion': 1,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static ({String id, Map<String, dynamic> payload})? sanitizeHabitPayload({
    required String docID,
    required Map<String, dynamic> data,
  }) {
    final rawId = (data['id'] as String? ?? docID).trim().toLowerCase();
    final id = rawId.length > 64 ? rawId.substring(0, 64) : rawId;
    if (id.isEmpty) return null;

    final trimmedName = (data['name'] as String? ?? '').trim();
    final name = trimmedName.isEmpty
        ? 'Habit'
        : (trimmedName.length > 100
            ? trimmedName.substring(0, 100)
            : trimmedName);
    final rawEmoji = (data['emoji'] as String? ?? '').trim();
    final emoji = rawEmoji.length > 16 ? rawEmoji.substring(0, 16) : rawEmoji;
    final colorHex = _validHex(data['colorHex'] as String?, '#E07A5F');
    final rawFrequency = data['frequency'] as String? ?? 'daily';
    final frequency =
        _allowedFrequencies.contains(rawFrequency) ? rawFrequency : 'daily';
    final sortOrder =
        ((data['sortOrder'] as num?)?.toInt() ?? 0).clamp(0, 10000);
    final isArchived = data['isArchived'] as bool? ?? false;
    final currentStreak = (data['currentStreak'] as num?)?.toInt();
    final bestStreak = (data['bestStreak'] as num?)?.toInt();
    final totalCheckIns = (data['totalCheckIns'] as num?)?.toInt();

    final payload = <String, dynamic>{
      'id': id,
      'name': name,
      'emoji': emoji,
      'colorHex': colorHex,
      'frequency': frequency,
      'sortOrder': sortOrder,
      'isArchived': isArchived,
      'createdAt': _timestampValue(data['createdAt']) ?? Timestamp.now(),
      'updatedAt':
          _timestampValue(data['updatedAt']) ?? FieldValue.serverTimestamp(),
    };

    if (currentStreak != null && currentStreak >= 0) {
      payload['currentStreak'] = currentStreak;
    }
    if (bestStreak != null && bestStreak >= 0) {
      payload['bestStreak'] = bestStreak;
    }
    if (totalCheckIns != null && totalCheckIns >= 0) {
      payload['totalCheckIns'] = totalCheckIns;
    }

    final lastDay = _validDayKey(data['lastCompletedDayKey'] as String?);
    if (lastDay != null) {
      payload['lastCompletedDayKey'] = lastDay;
    }

    final rawNotes = (data['notes'] as String?)?.trim();
    if (rawNotes != null && rawNotes.isNotEmpty) {
      payload['notes'] =
          rawNotes.length > 5000 ? rawNotes.substring(0, 5000) : rawNotes;
    }

    final estimatedMinutes = TaskEstimate.parseDynamic(
      data['estimatedMinutes'],
    );
    if (estimatedMinutes != null) {
      payload['estimatedMinutes'] = estimatedMinutes;
    }

    final rawStartMinutes = data['scheduledStartMinutes'];
    final startMinutes = rawStartMinutes is num
        ? rawStartMinutes.toInt()
        : null;
    if (startMinutes != null && startMinutes >= 0 && startMinutes <= 1439) {
      payload['scheduledStartMinutes'] = startMinutes;
      if (data['reminderEnabled'] == true) {
        payload['reminderEnabled'] = true;
      }
    }

    return (id: id, payload: payload);
  }

  static ({String id, Map<String, dynamic> payload})? sanitizeEntryPayload({
    required String docID,
    required Map<String, dynamic> data,
  }) {
    final parsedFromDocId = _splitEntryDocId(docID);
    final rawHabitId = (data['habitId'] as String? ??
            parsedFromDocId?.habitId ??
            '')
        .trim()
        .toLowerCase();
    final rawDayKey =
        data['logicalDayKey'] as String? ?? parsedFromDocId?.dayKey;

    final dayKey = _validDayKey(rawDayKey);
    if (rawHabitId.isEmpty || rawHabitId.length > 64 || dayKey == null) {
      return null;
    }

    final entryId = '${rawHabitId}_$dayKey';
    if (entryId.length > 80) return null;

    final rawSource = data['source'] as String? ?? 'mobile';
    final source =
        _allowedEntrySources.contains(rawSource) ? rawSource : 'mobile';

    final defaultPlatform = Platform.isIOS ? 'ios' : 'android';
    final rawPlatform = data['platform'] as String? ?? defaultPlatform;
    final platform =
        _allowedEntryPlatforms.contains(rawPlatform) ? rawPlatform : defaultPlatform;

    final payload = <String, dynamic>{
      'id': entryId,
      'habitId': rawHabitId,
      'logicalDayKey': dayKey,
      'source': source,
      'timestamp': _timestampValue(data['timestamp']) ??
          Timestamp.fromDate(DateTime.parse(dayKey)),
      'platform': platform,
    };
    return (id: entryId, payload: payload);
  }

  static ({String id, Map<String, dynamic> payload})? sanitizeFocusPayload({
    required String docID,
    required Map<String, dynamic> data,
  }) {
    final dayKey = _validDayKey(data['logicalDayKey'] as String? ?? docID);
    if (dayKey == null) return null;

    final rawSlots = data['slots'] as Map<String, dynamic>?;
    if (rawSlots == null) return null;

    final cleanedSlots = <String, Map<String, dynamic>>{};
    var nextIndex = 0;

    final sortedKeys = rawSlots.keys.toList()
      ..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));

    for (final key in sortedKeys) {
      final slot = rawSlots[key] as Map<String, dynamic>?;
      if (slot == null) continue;

      final rawText = (slot['text'] as String? ?? '').trim();
      if (rawText.isEmpty) continue;

      final rawSlotId = (slot['id'] as String? ?? '').trim();
      final slotId = rawSlotId.isEmpty
          ? 's$nextIndex'
          : (rawSlotId.length > 64 ? rawSlotId.substring(0, 64) : rawSlotId);
      final text = rawText.length > 300 ? rawText.substring(0, 300) : rawText;
      final done = slot['done'] as bool? ?? false;
      final estimatedMinutes = TaskEstimate.parseDynamic(
        slot['estimatedMinutes'],
      );
      final rawSourceId = (slot['sourceTaskId'] as String?)?.trim();
      final sourceTaskId = (rawSourceId == null || rawSourceId.isEmpty)
          ? null
          : (rawSourceId.length > 64
              ? rawSourceId.substring(0, 64)
              : rawSourceId);

      cleanedSlots['$nextIndex'] = <String, dynamic>{
        'id': slotId,
        'text': text,
        'done': done,
        'estimatedMinutes': ?estimatedMinutes,
        'sourceTaskId': ?sourceTaskId,
      };
      nextIndex++;
    }

    if (cleanedSlots.isEmpty) return null;

    final payload = <String, dynamic>{
      'logicalDayKey': dayKey,
      'slots': cleanedSlots,
      if (data['isFinalized'] == true) 'isFinalized': true,
      'updatedAt':
          _timestampValue(data['updatedAt']) ?? FieldValue.serverTimestamp(),
    };
    return (id: dayKey, payload: payload);
  }

  static ({String id, Map<String, dynamic> payload})? sanitizeGoalHorizonPayload({
    required String docID,
    required Map<String, dynamic> data,
  }) {
    final rawId = (data['id'] as String? ?? docID).trim();
    final id = rawId.length > 64 ? rawId.substring(0, 64) : rawId;
    if (id.isEmpty) return null;

    final startDateKey = _validDayKey(data['startDateKey'] as String?);
    final endDateKey = _validDayKey(data['endDateKey'] as String?);
    if (startDateKey == null || endDateKey == null) return null;

    final trimmedName = (data['name'] as String? ?? '').trim();
    final name = trimmedName.isEmpty
        ? 'Horizon'
        : (trimmedName.length > 60
            ? trimmedName.substring(0, 60)
            : trimmedName);
    final rawIconKey = (data['iconKey'] as String? ?? '').trim();
    final iconKey = rawIconKey.isEmpty
        ? 'flag'
        : (rawIconKey.length > 32 ? rawIconKey.substring(0, 32) : rawIconKey);
    final colorHex = _validHex(data['colorHex'] as String?, '#5E5CE6');
    final sortOrder =
        ((data['sortOrder'] as num?)?.toInt() ?? 0).clamp(0, 10000);

    final payload = <String, dynamic>{
      'id': id,
      'name': name,
      'startDateKey': startDateKey,
      'endDateKey': endDateKey,
      'iconKey': iconKey,
      'colorHex': colorHex,
      'sortOrder': sortOrder,
      'createdAt': _timestampValue(data['createdAt']) ?? Timestamp.now(),
      'updatedAt':
          _timestampValue(data['updatedAt']) ?? FieldValue.serverTimestamp(),
    };
    return (id: id, payload: payload);
  }

  static ({String id, Map<String, dynamic> payload})? sanitizeGoalItemPayload({
    required String docID,
    required Map<String, dynamic> data,
  }) {
    final rawId = (data['id'] as String? ?? docID).trim();
    final id = rawId.length > 64 ? rawId.substring(0, 64) : rawId;
    if (id.isEmpty) return null;

    final rawHorizon = data['horizon'] as String? ?? 'weekly';
    final horizon = _allowedHorizons.contains(rawHorizon)
        ? rawHorizon
        : 'weekly';
    final rawCustomHorizonId = (data['customHorizonId'] as String? ?? '').trim();
    final customHorizonId = rawCustomHorizonId.isEmpty
        ? null
        : (rawCustomHorizonId.length > 64
            ? rawCustomHorizonId.substring(0, 64)
            : rawCustomHorizonId);
    if (horizon == 'custom' && customHorizonId == null) return null;

    final trimmedTitle = (data['title'] as String? ?? '').trim();
    final title = trimmedTitle.isEmpty
        ? 'Goal'
        : (trimmedTitle.length > 200
            ? trimmedTitle.substring(0, 200)
            : trimmedTitle);
    final isCompleted = data['isCompleted'] as bool? ?? false;
    final sortOrder =
        ((data['sortOrder'] as num?)?.toInt() ?? 0).clamp(0, 10000);

    final payload = <String, dynamic>{
      'id': id,
      'title': title,
      'horizon': horizon,
      'isCompleted': isCompleted,
      'sortOrder': sortOrder,
      'createdAt': _timestampValue(data['createdAt']) ?? Timestamp.now(),
      'updatedAt':
          _timestampValue(data['updatedAt']) ?? FieldValue.serverTimestamp(),
    };

    if (horizon == 'custom' && customHorizonId != null) {
      payload['customHorizonId'] = customHorizonId;
    }
    final rawCategory = (data['category'] as String? ?? '').trim();
    if (rawCategory.isNotEmpty) {
      payload['category'] =
          rawCategory.length > 32 ? rawCategory.substring(0, 32) : rawCategory;
    }
    final completedAt = _timestampValue(data['completedAt']);
    if (completedAt != null) {
      payload['completedAt'] = completedAt;
    }
    final rawNotes = data['notes'] as String?;
    if (rawNotes != null) {
      payload['notes'] =
          rawNotes.length > 1000 ? rawNotes.substring(0, 1000) : rawNotes;
    }
    final targetDateKey = _validDayKey(data['targetDateKey'] as String?);
    if (targetDateKey != null) {
      payload['targetDateKey'] = targetDateKey;
    }
    return (id: id, payload: payload);
  }

  // ── Field Helpers ─────────────────────────────────────────────────

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList();
  }

  static Timestamp? _timestampValue(dynamic value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    if (value is String) {
      try {
        return Timestamp.fromDate(DateTime.parse(value));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static String? _validDayKey(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (!_dayKeyPattern.hasMatch(trimmed)) return null;
    try {
      DateTime.parse(trimmed);
      return trimmed;
    } catch (_) {
      return null;
    }
  }

  static ({String habitId, String dayKey})? _splitEntryDocId(String docId) {
    if (docId.length <= 11) return null;
    final lastUnderscore = docId.lastIndexOf('_');
    if (lastUnderscore <= 0 || lastUnderscore + 11 != docId.length) return null;
    final habitId = docId.substring(0, lastUnderscore).toLowerCase();
    final dayKey = docId.substring(lastUnderscore + 1);
    if (_validDayKey(dayKey) == null) return null;
    return (habitId: habitId, dayKey: dayKey);
  }

  static String _validHex(String? raw, String fallback) {
    if (raw == null) return fallback;
    final trimmed = raw.trim();
    final candidate = trimmed.startsWith('#') ? trimmed : '#$trimmed';
    return _hexPattern.hasMatch(candidate) ? candidate : fallback;
  }
}

final class _CopyOperation {
  final DocumentReference<Map<String, dynamic>> targetRef;
  final Map<String, dynamic> payload;
  final DocumentReference? legacyRef;
  final String description;

  const _CopyOperation({
    required this.targetRef,
    required this.payload,
    this.legacyRef,
    required this.description,
  });
}
