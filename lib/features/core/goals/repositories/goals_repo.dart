import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/services/fault/faults.dart';
import 'package:unbroken_mobile/services/firebase/collections.dart';
import 'package:unbroken_mobile/services/firebase/firebase_config.dart';
import 'package:unbroken_mobile/services/firebase/firestore_write_helper.dart';
import 'package:unbroken_mobile/services/firebase/sync_status_tracker.dart';

part '_goals_provider.dart';

class GoalsRepo {
  static GoalsRepo _instance = GoalsRepo._();
  GoalsRepo._() : _isTest = false;
  factory GoalsRepo() => _instance;

  @visibleForTesting
  GoalsRepo.test() : _isTest = true;

  static GoalsRepo get ins => _instance;

  @visibleForTesting
  static set ins(GoalsRepo repo) => _instance = repo;

  final bool _isTest;
  final _provider = _GoalsProvider();

  Stream<List<Map<String, dynamic>>> observeHorizons(String uid) =>
      _provider.observeHorizons(uid);

  Stream<List<Map<String, dynamic>>> observeGoals(String uid) =>
      _provider.observeGoals(uid);

  Future<void> upsertHorizon(
    String uid,
    Map<String, dynamic> horizonData, {
    bool isUpdate = false,
  }) =>
      _provider.upsertHorizon(uid, horizonData, isUpdate: isUpdate);

  Future<void> deleteHorizon(
    String uid,
    String horizonId, {
    required bool moveGoalsToMonthly,
  }) =>
      _provider.deleteHorizon(
        uid,
        horizonId,
        moveGoalsToMonthly: moveGoalsToMonthly,
      );

  Future<void> upsertGoal(
    String uid,
    Map<String, dynamic> goalData, {
    bool isUpdate = false,
  }) =>
      _provider.upsertGoal(uid, goalData, isUpdate: isUpdate);

  Future<void> deleteGoal(String uid, String goalId) =>
      _provider.deleteGoal(uid, goalId);

  Future<void> deleteGoals(String uid, List<String> goalIds) =>
      _provider.deleteGoals(uid, goalIds);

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
