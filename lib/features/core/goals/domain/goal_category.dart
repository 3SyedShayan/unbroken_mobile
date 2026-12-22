import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';

/// User-created Goal category utilities, kept strictly separate from Task categories.
///
/// Categories have no built-in or suggested defaults; they come exclusively
/// from categories created by the user for Goals.
abstract final class GoalCategory {
  const GoalCategory._();

  static const int maxLength = 32;

  /// Trims [raw], returns `null` when empty, and truncates to [maxLength].
  static String? sanitize(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > maxLength
        ? trimmed.substring(0, maxLength)
        : trimmed;
  }

  /// Normalized case-insensitive comparison key.
  static String normalizeKey(String name) => name.trim().toLowerCase();

  /// Deterministic palette color for a given user-created goal category [name].
  static Color colorFor(String name) {
    final key = normalizeKey(name);
    var hash = 2166136261;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    final hex = HabitPalette.colors[hash % HabitPalette.colors.length];
    return HabitPalette.parse(hex);
  }

  /// Merges [saved] goal categories with any non-null categories present on [goals],
  /// deduplicating case-insensitively while preserving the first seen casing.
  static List<String> mergeAvailable(
    Iterable<String> saved,
    Iterable<Goal> goals,
  ) {
    final byKey = <String, String>{};
    for (final raw in saved) {
      final clean = sanitize(raw);
      if (clean == null) continue;
      byKey.putIfAbsent(normalizeKey(clean), () => clean);
    }
    for (final goal in goals) {
      final clean = sanitize(goal.category);
      if (clean == null) continue;
      byKey.putIfAbsent(normalizeKey(clean), () => clean);
    }
    final result = byKey.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }
}
