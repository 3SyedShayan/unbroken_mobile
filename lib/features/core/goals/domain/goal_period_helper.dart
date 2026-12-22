import 'dart:math';

import 'package:intl/intl.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

enum GoalDateUrgency { normal, dueSoon, overdue }

class GoalDateBadge {
  final String label;
  final GoalDateUrgency urgency;

  const GoalDateBadge({required this.label, required this.urgency});
}

class HorizonTimelinePreset {
  final String label;
  final DateTime startDate;
  final DateTime endDate;

  const HorizonTimelinePreset({
    required this.label,
    required this.startDate,
    required this.endDate,
  });
}

abstract class GoalPeriodHelper {
  static final Random _secureRandom = Random.secure();

  static String generateGoalId() => _generatePrefixedUuid('g_');

  static String generateHorizonId() => _generatePrefixedUuid('gh_');

  static String _generatePrefixedUuid(String prefix) {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hexByte(int b) => b.toRadixString(16).padLeft(2, '0');
    final buffer = StringBuffer(prefix);
    for (var i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        buffer.write('-');
      }
      buffer.write(hexByte(bytes[i]));
    }
    return buffer.toString();
  }

  static String weeklyCountdownLabel(
    DateTime today, {
    bool weekStartsMonday = false,
  }) {
    final d = DateTime(today.year, today.month, today.day);
    final firstWeekday = weekStartsMonday ? DateTime.monday : DateTime.sunday;
    final dayIndex = (d.weekday - firstWeekday + 7) % 7;
    final remaining = 7 - dayIndex;
    return remaining == 1 ? 'Last day of week' : '${remaining}d left';
  }

  static String monthlyCountdownLabel(DateTime today) {
    final d = DateTime(today.year, today.month, today.day);
    final daysInMonth = DateTime(d.year, d.month + 1, 0).day;
    final remaining = daysInMonth - d.day + 1;
    final monthShort = DateFormat('MMM').format(d);
    return remaining == 1
        ? 'Last day of $monthShort'
        : '${remaining}d left in $monthShort';
  }

  static ({String rangeLabel, String countdownLabel, bool isEnded})
      customTimelineSummary(CustomGoalHorizon horizon, DateTime today) {
    final start = DaySettings.startOfDay(horizon.startDateKey);
    final end = DaySettings.startOfDay(horizon.endDateKey);
    if (start == null || end == null) {
      return (rangeLabel: '', countdownLabel: '', isEnded: false);
    }

    final rangeLabel = _formatDateRange(start, end);
    final utcToday = DateTime.utc(today.year, today.month, today.day);
    final utcStart = DateTime.utc(start.year, start.month, start.day);
    final utcEnd = DateTime.utc(end.year, end.month, end.day);

    if (utcToday.isAfter(utcEnd)) {
      return (rangeLabel: rangeLabel, countdownLabel: 'Ended', isEnded: true);
    }
    if (utcToday.isBefore(utcStart)) {
      final untilStart = utcStart.difference(utcToday).inDays;
      return (
        rangeLabel: rangeLabel,
        countdownLabel: untilStart == 1 ? 'Starts tomorrow' : 'Starts in ${untilStart}d',
        isEnded: false,
      );
    }
    final remaining = utcEnd.difference(utcToday).inDays + 1;
    return (
      rangeLabel: rangeLabel,
      countdownLabel: remaining == 1 ? 'Last day' : '${remaining}d left',
      isEnded: false,
    );
  }

  static String _formatDateRange(DateTime start, DateTime end) {
    final sameYear = start.year == end.year;
    final startFmt = DateFormat('MMM d').format(start);
    final endFmt = sameYear
        ? DateFormat('MMM d').format(end)
        : DateFormat('MMM d, y').format(end);
    return '$startFmt – $endFmt';
  }

  static List<HorizonTimelinePreset> customPresets(DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    return [
      HorizonTimelinePreset(
        label: '2 Weeks',
        startDate: start,
        endDate: DateTime(start.year, start.month, start.day + 13),
      ),
      HorizonTimelinePreset(
        label: 'Quarter',
        startDate: start,
        endDate: DateTime(start.year, start.month, start.day + 89),
      ),
      HorizonTimelinePreset(
        label: '6 Months',
        startDate: start,
        endDate: DateTime(start.year, start.month + 6, start.day),
      ),
      HorizonTimelinePreset(
        label: 'This Year',
        startDate: start,
        endDate: DateTime(start.year, 12, 31),
      ),
    ];
  }

  static GoalDateBadge? targetDateBadge(String? targetDateKey, DateTime today) {
    if (targetDateKey == null || targetDateKey.trim().isEmpty) return null;
    final target = DaySettings.startOfDay(targetDateKey);
    if (target == null) return null;

    final utcTarget = DateTime.utc(target.year, target.month, target.day);
    final utcToday = DateTime.utc(today.year, today.month, today.day);
    final diff = utcTarget.difference(utcToday).inDays;

    if (diff < 0) {
      return GoalDateBadge(
        label: diff == -1 ? 'Overdue 1d' : 'Overdue ${-diff}d',
        urgency: GoalDateUrgency.overdue,
      );
    }
    if (diff == 0) {
      return const GoalDateBadge(
        label: 'Due today',
        urgency: GoalDateUrgency.dueSoon,
      );
    }
    if (diff == 1) {
      return const GoalDateBadge(
        label: 'Tomorrow',
        urgency: GoalDateUrgency.dueSoon,
      );
    }
    if (diff <= 7) {
      return GoalDateBadge(
        label: 'In ${diff}d',
        urgency: GoalDateUrgency.normal,
      );
    }
    return GoalDateBadge(
      label: DateFormat('MMM d').format(target),
      urgency: GoalDateUrgency.normal,
    );
  }
}
