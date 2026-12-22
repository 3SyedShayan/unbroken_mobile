import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';

/// User-created task category utilities.
///
/// Categories have no built-in or suggested defaults; they come exclusively
/// from categories created by the user.
abstract final class TaskCategory {
  const TaskCategory._();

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

  /// Deterministic palette color for a given user-created category [name].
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

  /// Merges [saved] categories with any non-null categories present on [tasks],
  /// deduplicating case-insensitively while preserving the first seen casing.
  static List<String> mergeAvailable(
    Iterable<String> saved,
    Iterable<UpcomingTask> tasks,
  ) {
    final byKey = <String, String>{};
    for (final raw in saved) {
      final clean = sanitize(raw);
      if (clean == null) continue;
      byKey.putIfAbsent(normalizeKey(clean), () => clean);
    }
    for (final task in tasks) {
      final clean = sanitize(task.category);
      if (clean == null) continue;
      byKey.putIfAbsent(normalizeKey(clean), () => clean);
    }
    final result = byKey.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }
}
