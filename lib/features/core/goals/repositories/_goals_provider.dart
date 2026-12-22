part of 'goals_repo.dart';

class _GoalsProvider {
  static const String _savedCategoriesKey = 'savedGoalCategories';
  static final RegExp _dayKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final RegExp _hexPattern = RegExp(
    r'^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$',
  );

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userHorizons(String uid) =>
      _firestore
          .collection(Collections.users)
          .doc(uid)
          .collection(Collections.goalHorizons);

  CollectionReference<Map<String, dynamic>> _userGoals(String uid) =>
      _firestore
          .collection(Collections.users)
          .doc(uid)
          .collection(Collections.goalItems);

  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) {
    return _userHorizons(uid).snapshots().map((snapshot) {
      SyncStatusTracker.ins.reportSnapshot(
        isFromCache: snapshot.metadata.isFromCache,
        hasPendingWrites: snapshot.metadata.hasPendingWrites,
      );
      return snapshot.docs.map((doc) => _cleanDoc(doc.data())).toList();
    });
  }

  Stream<List<Map<String, dynamic>>> observeGoals(String uid) {
    return _userGoals(uid).snapshots().map((snapshot) {
      SyncStatusTracker.ins.reportSnapshot(
        isFromCache: snapshot.metadata.isFromCache,
        hasPendingWrites: snapshot.metadata.hasPendingWrites,
      );
      return snapshot.docs.map((doc) => _cleanDoc(doc.data())).toList();
    });
  }

  Future<void> upsertHorizon(
    String uid,
    Map<String, dynamic> raw, {
    bool isUpdate = false,
  }) async {
    try {
      final horizonId = raw['id'] as String;
      final docRef = _userHorizons(uid).doc(horizonId);

      final payload = Map<String, dynamic>.from(raw);
      final rawName = (payload['name'] as String? ?? '').trim();
      payload['name'] = rawName.isEmpty
          ? 'Horizon'
          : (rawName.length > 60 ? rawName.substring(0, 60) : rawName);

      final rawIcon = (payload['iconKey'] as String? ?? '').trim();
      payload['iconKey'] = rawIcon.isEmpty
          ? GoalHorizonStyle.defaultCustomIconKey
          : (rawIcon.length > 32 ? rawIcon.substring(0, 32) : rawIcon);

      final rawColor = (payload['colorHex'] as String? ?? '').trim();
      payload['colorHex'] = _hexPattern.hasMatch(rawColor)
          ? rawColor
          : GoalHorizonStyle.defaultCustomColorHex;

      payload['sortOrder'] =
          ((payload['sortOrder'] as num?)?.toInt() ?? 0).clamp(0, 10000);
      payload['updatedAt'] = FieldValue.serverTimestamp();

      if (isUpdate) {
        payload.remove('id');
        payload.remove('createdAt');
        await runOptimisticWrite(
          () => docRef.update(payload),
          tag: 'GOALS',
        );
      } else {
        payload['id'] = horizonId;
        if (payload['createdAt'] is String) {
          payload['createdAt'] = Timestamp.fromDate(
            DateTime.parse(payload['createdAt'] as String),
          );
        } else if (payload['createdAt'] == null) {
          payload['createdAt'] = FieldValue.serverTimestamp();
        }
        await runOptimisticWrite(
          () => docRef.set(payload, SetOptions(merge: false)),
          tag: 'GOALS',
        );
      }
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> deleteHorizon(
    String uid,
    String horizonId, {
    required bool moveGoalsToMonthly,
  }) async {
    try {
      final horizonRef = _userHorizons(uid).doc(horizonId);
      final goalsSnap = await _userGoals(uid)
          .where('customHorizonId', isEqualTo: horizonId)
          .get()
          .timeout(FirebaseConfig.queryTimeout);

      if (moveGoalsToMonthly) {
        const chunkSize = FirebaseConfig.maxDeleteBatchSize;
        final goalDocs = goalsSnap.docs;
        if (goalDocs.isEmpty) {
          await runOptimisticWrite(() => horizonRef.delete(), tag: 'GOALS');
          return;
        }
        for (var i = 0; i < goalDocs.length; i += chunkSize - 1) {
          final end = (i + chunkSize - 1 < goalDocs.length)
              ? i + chunkSize - 1
              : goalDocs.length;
          final batch = _firestore.batch();
          for (var j = i; j < end; j++) {
            batch.update(goalDocs[j].reference, {
              'horizon': 'monthly',
              'customHorizonId': FieldValue.delete(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
          if (end == goalDocs.length) {
            batch.delete(horizonRef);
          }
          await runOptimisticWrite(() => batch.commit(), tag: 'GOALS');
        }
      } else {
        final refs = <DocumentReference<Map<String, dynamic>>>[
          horizonRef,
          ...goalsSnap.docs.map((doc) => doc.reference),
        ];
        await commitChunkedDeletes(_firestore, refs, tag: 'GOALS');
      }
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> upsertGoal(
    String uid,
    Map<String, dynamic> raw, {
    bool isUpdate = false,
  }) async {
    try {
      final goalId = raw['id'] as String;
      final docRef = _userGoals(uid).doc(goalId);

      final payload = Map<String, dynamic>.from(raw);
      final rawTitle = (payload['title'] as String? ?? '').trim();
      payload['title'] = rawTitle.isEmpty
          ? 'Goal'
          : (rawTitle.length > 200 ? rawTitle.substring(0, 200) : rawTitle);

      final rawHorizon = payload['horizon'] as String? ?? 'weekly';
      final horizon = const {'weekly', 'monthly', 'custom'}.contains(rawHorizon)
          ? rawHorizon
          : 'weekly';
      payload['horizon'] = horizon;

      final rawCustomId = (payload['customHorizonId'] as String?)?.trim();
      if (horizon == 'custom' && rawCustomId != null && rawCustomId.isNotEmpty) {
        payload['customHorizonId'] =
            rawCustomId.length > 64 ? rawCustomId.substring(0, 64) : rawCustomId;
      } else if (isUpdate) {
        payload['customHorizonId'] = FieldValue.delete();
      } else {
        payload.remove('customHorizonId');
      }

      final sanitizedCategory = GoalCategory.sanitize(
        payload['category'] as String?,
      );
      if (sanitizedCategory != null) {
        payload['category'] = sanitizedCategory;
      } else if (isUpdate) {
        payload['category'] = FieldValue.delete();
      } else {
        payload.remove('category');
      }

      final rawNotes = (payload['notes'] as String?)?.trim();
      if (rawNotes != null && rawNotes.isNotEmpty) {
        payload['notes'] =
            rawNotes.length > 1000 ? rawNotes.substring(0, 1000) : rawNotes;
      } else if (isUpdate) {
        payload['notes'] = FieldValue.delete();
      } else {
        payload.remove('notes');
      }

      final rawDateKey = (payload['targetDateKey'] as String?)?.trim();
      final validDateKey =
          rawDateKey != null && _dayKeyPattern.hasMatch(rawDateKey);
      if (validDateKey) {
        payload['targetDateKey'] = rawDateKey;
      } else if (isUpdate) {
        payload['targetDateKey'] = FieldValue.delete();
      } else {
        payload.remove('targetDateKey');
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

      payload['sortOrder'] =
          ((payload['sortOrder'] as num?)?.toInt() ?? 0).clamp(0, 10000);
      payload['updatedAt'] = FieldValue.serverTimestamp();

      if (isUpdate) {
        payload.remove('id');
        payload.remove('createdAt');
        await runOptimisticWrite(
          () => docRef.update(payload),
          tag: 'GOALS',
        );
      } else {
        payload['id'] = goalId;
        if (payload['createdAt'] is String) {
          payload['createdAt'] = Timestamp.fromDate(
            DateTime.parse(payload['createdAt'] as String),
          );
        } else if (payload['createdAt'] == null) {
          payload['createdAt'] = FieldValue.serverTimestamp();
        }
        await runOptimisticWrite(
          () => docRef.set(payload, SetOptions(merge: false)),
          tag: 'GOALS',
        );
      }
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> deleteGoal(String uid, String goalId) async {
    try {
      await runOptimisticWrite(
        () => _userGoals(uid).doc(goalId).delete(),
        tag: 'GOALS',
      );
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<void> deleteGoals(String uid, List<String> goalIds) async {
    if (goalIds.isEmpty) return;
    try {
      final col = _userGoals(uid);
      final refs = goalIds.map((id) => col.doc(id)).toList(growable: false);
      await commitChunkedDeletes(_firestore, refs, tag: 'GOALS');
    } catch (e, s) {
      throw Fault.fromObjectAndStackTrace(e, s);
    }
  }

  Future<List<String>> loadSavedCategories() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getStringList(_savedCategoriesKey) ?? const [];
      return GoalCategory.mergeAvailable(raw, const []);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCategories(List<String> categories) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final cleaned = GoalCategory.mergeAvailable(categories, const []);
      await sp.setStringList(_savedCategoriesKey, cleaned);
    } catch (_) {}
  }

  Future<void> clearSavedCategories() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_savedCategoriesKey);
    } catch (_) {}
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
}
