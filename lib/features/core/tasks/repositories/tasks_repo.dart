import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/services/fault/faults.dart';
import 'package:unbroken_mobile/services/firebase/collections.dart';
import 'package:unbroken_mobile/services/firebase/firestore_write_helper.dart';
import 'package:unbroken_mobile/services/firebase/sync_status_tracker.dart';

part '_tasks_provider.dart';

class TasksRepo {
  static TasksRepo _instance = TasksRepo._();
  final bool _isTest;

  TasksRepo._() : _isTest = false;
  factory TasksRepo() => _instance;

  @visibleForTesting
  TasksRepo.test() : _isTest = true;

  static TasksRepo get ins => _instance;

  @visibleForTesting
  static set ins(TasksRepo repo) => _instance = repo;

  final _provider = _TasksProvider();

  Stream<List<Map<String, dynamic>>> observeTasks(String uid) =>
      _provider.observeTasks(uid);

  Future<void> upsertTask(
    String uid,
    Map<String, dynamic> taskData, {
    bool isUpdate = false,
  }) =>
      _provider.upsertTask(uid, taskData, isUpdate: isUpdate);

  Future<void> deleteTask(String uid, String taskId) =>
      _provider.deleteTask(uid, taskId);

  Future<void> deleteTasks(String uid, List<String> taskIds) =>
      _provider.deleteTasks(uid, taskIds);

  Future<List<String>> loadSavedCategories() {
    if (_isTest) return Future.value(const []);
    return _provider.loadSavedCategories();
  }

  Future<void> saveCategories(List<String> categories) {
    if (_isTest) return Future.value();
    return _provider.saveCategories(categories);
  }

  Future<void> clearSavedCategories() {
    if (_isTest) return Future.value();
    return _provider.clearSavedCategories();
  }
}
