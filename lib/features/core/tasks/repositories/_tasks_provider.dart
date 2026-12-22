part of 'tasks_repo.dart';

class _TasksProvider {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userTasks(String uid) =>
      _firestore
          .collection(Collections.users)
          .doc(uid)
          .collection(Collections.upcomingTasks);

  Stream<List<Map<String, dynamic>>> observeTasks(String uid) {
    return _userTasks(uid).snapshots().map((snapshot) {
      SyncStatusTracker.ins.reportSnapshot(
        isFromCache: snapshot.metadata.isFromCache,
        hasPendingWrites: snapshot.metadata.hasPendingWrites,
      );
      return snapshot.docs.map((doc) => _cleanDoc(doc.data())).toList();
    });
  }

  Future<void> upsertTask(
    String uid,
    Map<String, dynamic> raw, {
    bool isUpdate = false,
  }) async {
    try {
      final taskId = raw['id'] as String;
      final docRef = _userTasks(uid).doc(taskId);

      final payload = Map<String, dynamic>.from(raw);
      final rawTitle = (payload['title'] as String? ?? '').trim();
      payload['title'] = rawTitle.isEmpty
          ? 'Task'
          : (rawTitle.length > 300 ? rawTitle.substring(0, 300) : rawTitle);

      final rawNotes = (payload['notes'] as String?)?.trim();
      if (rawNotes != null && rawNotes.isNotEmpty) {
        payload['notes'] =
            rawNotes.length > 1000 ? rawNotes.substring(0, 1000) : rawNotes;
      } else if (isUpdate) {
        payload['notes'] = FieldValue.delete();
      } else {
        payload.remove('notes');
      }

      final rawScheduledKey = (payload['scheduledDateKey'] as String?)?.trim();
      final validScheduledKey = rawScheduledKey != null &&
          RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawScheduledKey);
      if (validScheduledKey) {
        payload['scheduledDateKey'] = rawScheduledKey;
      } else if (isUpdate) {
        payload['scheduledDateKey'] = FieldValue.delete();
      } else {
        payload.remove('scheduledDateKey');
      }

      final sanitizedStart = DaySchedulePlanner.parseStartMinutes(
        payload['scheduledStartMinutes'],
      );
      if (sanitizedStart != null) {
        payload['scheduledStartMinutes'] = sanitizedStart;
      } else if (isUpdate) {
        payload['scheduledStartMinutes'] = FieldValue.delete();
      } else {
        payload.remove('scheduledStartMinutes');
      }

      final sanitizedEstimate = TaskEstimate.parseDynamic(
        payload['estimatedMinutes'],
      );
      if (sanitizedEstimate != null) {
        payload['estimatedMinutes'] = sanitizedEstimate;
      } else if (isUpdate) {
        payload['estimatedMinutes'] = FieldValue.delete();
      } else {
        payload.remove('estimatedMinutes');
      }

      final sanitizedCategory = TaskCategory.sanitize(
        payload['category'] as String?,
      );
      if (sanitizedCategory != null) {
        payload['category'] = sanitizedCategory;
      } else if (isUpdate) {
        payload['category'] = FieldValue.delete();
      } else {
        payload.remove('category');
      }

      final rawRolledKey = (payload['rolledFromDayKey'] as String?)?.trim();
      final validRolledKey = rawRolledKey != null &&
          RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawRolledKey);
      if (validRolledKey) {
        payload['rolledFromDayKey'] = rawRolledKey;
      } else if (isUpdate) {
        payload['rolledFromDayKey'] = FieldValue.delete();
      } else {
        payload.remove('rolledFromDayKey');
      }

      final rawSourceGoalId = (payload['sourceGoalId'] as String?)?.trim();
      if (rawSourceGoalId != null && rawSourceGoalId.isNotEmpty) {
        payload['sourceGoalId'] = rawSourceGoalId.length > 64
            ? rawSourceGoalId.substring(0, 64)
            : rawSourceGoalId;
      } else if (isUpdate) {
        payload['sourceGoalId'] = FieldValue.delete();
      } else {
        payload.remove('sourceGoalId');
      }

      final rawPushedKey = (payload['pushedToDayKey'] as String?)?.trim();
      final validPushedKey = rawPushedKey != null &&
          RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawPushedKey);
      if (validPushedKey) {
        payload['pushedToDayKey'] = rawPushedKey;
      } else if (isUpdate) {
        payload['pushedToDayKey'] = FieldValue.delete();
      } else {
        payload.remove('pushedToDayKey');
      }

      payload['sortOrder'] =
          ((payload['sortOrder'] as num?)?.toInt() ?? 0).clamp(0, 10000);
      payload['updatedAt'] = FieldValue.serverTimestamp();

      if (payload['reminderAt'] is String) {
        payload['reminderAt'] = Timestamp.fromDate(
          DateTime.parse(payload['reminderAt'] as String),
        );
      } else if (payload['reminderAt'] == null) {
        if (isUpdate) {
          payload['reminderAt'] = FieldValue.delete();
        } else {
          payload.remove('reminderAt');
        }
      }
      if (payload['completedAt'] is String) {
        payload['completedAt'] = Timestamp.fromDate(
          DateTime.parse(payload['completedAt'] as String),
        );
      } else if (payload['completedAt'] == null) {
        if (isUpdate) {
          payload['completedAt'] = FieldValue.delete();
        } else {
          payload.remove('completedAt');
        }
      }

      if (isUpdate) {
        payload.remove('id');
        payload.remove('createdAt');
        await runOptimisticWrite(
          () => docRef.update(payload),
          tag: 'TASKS',
        );
      } else {
        payload['id'] = taskId;
        if (payload['createdAt'] is String) {
          payload['createdAt'] = Timestamp.fromDate(
            DateTime.parse(payload['createdAt'] as String),
          );
        } else if (payload['createdAt'] == null) {
          payload['createdAt'] = FieldValue.serverTimestamp();
        }
        await runOptimisticWrite(
          () => docRef.set(payload, SetOptions(merge: false)),
          tag: 'TASKS',
        );
      }
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> deleteTask(String uid, String taskId) async {
    try {
      await runOptimisticWrite(
        () => _userTasks(uid).doc(taskId).delete(),
        tag: 'TASKS',
      );
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> deleteTasks(String uid, List<String> taskIds) async {
    if (taskIds.isEmpty) return;
    try {
      final refs = taskIds
          .map((id) => _userTasks(uid).doc(id))
          .toList(growable: false);
      await commitChunkedDeletes(_firestore, refs, tag: 'TASKS');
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
    if (copy.containsKey('createdAt') && copy['createdAt'] == null) {
      copy['createdAt'] = DateTime.now().toIso8601String();
    }
    return copy;
  }

  static const String _savedCategoriesKey = 'savedTaskCategories';

  Future<List<String>> loadSavedCategories() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getStringList(_savedCategoriesKey) ?? const [];
      return TaskCategory.mergeAvailable(raw, const []);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCategories(List<String> categories) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final cleaned = TaskCategory.mergeAvailable(categories, const []);
      await sp.setStringList(_savedCategoriesKey, cleaned);
    } catch (_) {}
  }

  Future<void> clearSavedCategories() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_savedCategoriesKey);
    } catch (_) {}
  }
}
