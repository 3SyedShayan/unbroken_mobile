import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';

UpcomingTask _task(
  String id, {
  String title = 'Task',
  String? dayKey = '2026-12-17',
  int? startMinutes,
  int? estimatedMinutes,
  bool isCompleted = false,
  int sortOrder = 0,
}) {
  return UpcomingTask(
    id: id,
    title: title,
    scheduledDateKey: dayKey,
    scheduledStartMinutes: startMinutes,
    estimatedMinutes: estimatedMinutes,
    isCompleted: isCompleted,
    sortOrder: sortOrder,
  );
}

void main() {
  const settings = DaySettings(dayEndHour: 3, sleepTimeMinutes: 23 * 60);

  group('DaySchedulePlanner sanitization & formatting', () {
    test('sanitizeStartMinutes and parseStartMinutes enforce 0..1439', () {
      expect(DaySchedulePlanner.sanitizeStartMinutes(null), isNull);
      expect(DaySchedulePlanner.sanitizeStartMinutes(-1), isNull);
      expect(DaySchedulePlanner.sanitizeStartMinutes(1440), isNull);
      expect(DaySchedulePlanner.sanitizeStartMinutes(0), 0);
      expect(DaySchedulePlanner.sanitizeStartMinutes(1439), 1439);
      expect(DaySchedulePlanner.parseStartMinutes(840.0), 840);
      expect(DaySchedulePlanner.parseStartMinutes('840'), isNull);
    });

    test('formatTimeOfDay and formatTimeRange format AM/PM cleanly', () {
      expect(DaySchedulePlanner.formatTimeOfDay(0), '12:00 AM');
      expect(DaySchedulePlanner.formatTimeOfDay(9 * 60 + 30), '9:30 AM');
      expect(DaySchedulePlanner.formatTimeOfDay(12 * 60), '12:00 PM');
      expect(DaySchedulePlanner.formatTimeOfDay(14 * 60), '2:00 PM');

      expect(
        DaySchedulePlanner.formatTimeRange(
          startMinutes: 14 * 60,
          estimatedMinutes: null,
        ),
        '2:00 PM',
      );
      expect(
        DaySchedulePlanner.formatTimeRange(
          startMinutes: 14 * 60,
          estimatedMinutes: 45,
        ),
        '2:00 – 2:45 PM',
      );
      expect(
        DaySchedulePlanner.formatTimeRange(
          startMinutes: 11 * 60 + 30,
          estimatedMinutes: 45,
        ),
        '11:30 AM – 12:15 PM',
      );
    });
  });

  group('Logical day offsets, sleep time, past time & DateTime resolution', () {
    test('logicalOffsetMinutes wraps late-night hours after dayEndHour', () {
      expect(
        DaySchedulePlanner.logicalOffsetMinutes(3 * 60, dayEndHour: 3),
        0,
      );
      expect(
        DaySchedulePlanner.logicalOffsetMinutes(14 * 60, dayEndHour: 3),
        11 * 60,
      );
      expect(
        DaySchedulePlanner.logicalOffsetMinutes(30, dayEndHour: 3),
        21 * 60 + 30,
      );
      expect(
        DaySchedulePlanner.wallClockMinutesFromLogicalOffset(
          21 * 60 + 30,
          dayEndHour: 3,
        ),
        30,
      );
    });

    test('sleepLogicalIntervals handles standard wrap, night-owl, daytime sleep, and equal sleep/wake', () {
      // Standard 11 PM - 7 AM with dayEndHour 3 -> [0..240) and [1200..1440)
      expect(
        DaySchedulePlanner.sleepLogicalIntervals(
          const DaySettings(
            dayEndHour: 3,
            sleepTimeMinutes: 23 * 60,
            wakeTimeMinutes: 7 * 60,
          ),
        ),
        [(start: 0, end: 240), (start: 1200, end: 1440)],
      );

      // Night owl 1 AM - 9 AM with dayEndHour 3 -> [0..360) and [1320..1440)
      expect(
        DaySchedulePlanner.sleepLogicalIntervals(
          const DaySettings(
            dayEndHour: 3,
            sleepTimeMinutes: 1 * 60,
            wakeTimeMinutes: 9 * 60,
          ),
        ),
        [(start: 0, end: 360), (start: 1320, end: 1440)],
      );

      // Contiguous morning sleep 4 AM - 11 AM with dayEndHour 3 -> [(start: 60, end: 480)]
      expect(
        DaySchedulePlanner.sleepLogicalIntervals(
          const DaySettings(
            dayEndHour: 3,
            sleepTimeMinutes: 4 * 60,
            wakeTimeMinutes: 11 * 60,
          ),
        ),
        [(start: 60, end: 480)],
      );

      // Equal sleep and wake disables sleep crossing-out
      expect(
        DaySchedulePlanner.sleepLogicalIntervals(
          const DaySettings(
            dayEndHour: 3,
            sleepTimeMinutes: 23 * 60,
            wakeTimeMinutes: 23 * 60,
          ),
        ),
        isEmpty,
      );

      // Morning sleep before 7 AM wake time is flagged
      expect(
        DaySchedulePlanner.overlapsSleepTime(
          startMinutes: 6 * 60 + 30,
          durationMinutes: 45,
          settings: settings,
        ),
        isTrue,
      );
      expect(
        DaySchedulePlanner.overlapsSleepTime(
          startMinutes: 7 * 60,
          durationMinutes: 45,
          settings: settings,
        ),
        isFalse,
      );
      expect(
        DaySchedulePlanner.overlapsSleepTime(
          startMinutes: 22 * 60 + 45,
          durationMinutes: 30,
          settings: settings,
        ),
        isTrue,
      );
    });

    test('isInPast blocks earlier times on Today and allows all times on Tomorrow', () {
      final now = DateTime(2026, 12, 17, 14, 20);
      expect(
        DaySchedulePlanner.isInPast(
          startMinutes: 14 * 60,
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isTrue,
      );
      expect(
        DaySchedulePlanner.isInPast(
          startMinutes: 14 * 60 + 30,
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isFalse,
      );
      expect(
        DaySchedulePlanner.isInPast(
          startMinutes: 9 * 60,
          now: now,
          settings: settings,
          isPlanningTomorrow: true,
        ),
        isFalse,
      );
    });

    test('resolveStartDateTime maps hours before dayEndHour to next calendar day', () {
      final normal = DaySchedulePlanner.resolveStartDateTime(
        scheduledDateKey: '2026-12-17',
        startMinutes: 14 * 60,
        dayEndHour: 3,
      );
      expect(normal, DateTime(2026, 12, 17, 14, 0));

      final lateNight = DaySchedulePlanner.resolveStartDateTime(
        scheduledDateKey: '2026-12-17',
        startMinutes: 30,
        dayEndHour: 3,
      );
      expect(lateNight, DateTime(2026, 12, 18, 0, 30));
    });
  });

  group('Conflict detection, hour snapping & shift chains', () {
    test('findConflict detects incomplete overlaps and ignores completed tasks', () {
      final tasks = [
        _task('done', startMinutes: 14 * 60, estimatedMinutes: 60, isCompleted: true),
        _task('busy', startMinutes: 15 * 60, estimatedMinutes: 30),
      ];

      // Completed task at 2:00 PM does NOT block 2:00-2:30 PM
      expect(
        DaySchedulePlanner.findConflict(
          dayTasks: tasks,
          startMinutes: 14 * 60,
          durationMinutes: 30,
          dayEndHour: 3,
        ),
        isNull,
      );

      // Incomplete task at 3:00-3:30 PM blocks 3:15-3:45 PM
      final conflict = DaySchedulePlanner.findConflict(
        dayTasks: tasks,
        startMinutes: 15 * 60 + 15,
        durationMinutes: 30,
        dayEndHour: 3,
      );
      expect(conflict?.id, 'busy');

      // Adjacent 3:30-4:00 PM is free
      expect(
        DaySchedulePlanner.findConflict(
          dayTasks: tasks,
          startMinutes: 15 * 60 + 30,
          durationMinutes: 30,
          dayEndHour: 3,
        ),
        isNull,
      );
    });

    test('resolveFreeStartInHour snaps to 2:30 PM when 2:00-2:30 PM is occupied, and returns null when full or past', () {
      final now = DateTime(2026, 12, 17, 13, 10);
      final tasks = [
        _task('a', startMinutes: 14 * 60, estimatedMinutes: 30),
        _task('b', startMinutes: 16 * 60, estimatedMinutes: 60),
      ];

      expect(
        DaySchedulePlanner.resolveFreeStartInHour(
          dayTasks: tasks,
          hourWallMinutes: 14 * 60,
          durationMinutes: 30,
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        14 * 60 + 30,
      );

      // Full 4 PM hour returns null
      expect(
        DaySchedulePlanner.resolveFreeStartInHour(
          dayTasks: tasks,
          hourWallMinutes: 16 * 60,
          durationMinutes: 30,
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isNull,
      );

      // Past 12 PM hour returns null on Today
      expect(
        DaySchedulePlanner.resolveFreeStartInHour(
          dayTasks: tasks,
          hourWallMinutes: 12 * 60,
          durationMinutes: 30,
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isNull,
      );
    });

    test('computeShiftChain pushes following tasks sequentially and ignores non-colliding later tasks', () {
      final tasks = [
        _task('t1', startMinutes: 14 * 60, estimatedMinutes: 30),
        _task('t2', startMinutes: 14 * 60 + 30, estimatedMinutes: 30),
        _task('t3', startMinutes: 15 * 60, estimatedMinutes: 30),
        _task('t4', startMinutes: 17 * 60, estimatedMinutes: 30),
      ];

      // Extend t1 from 30m to 45m -> t2 shifts to 2:45, t3 shifts to 3:15, t4 stays at 5:00
      final chain = DaySchedulePlanner.computeShiftChain(
        dayTasks: tasks,
        anchorTaskId: 't1',
        newStartMinutes: 14 * 60,
        newDurationMinutes: 45,
        settings: settings,
      );

      expect(chain, isNotNull);
      expect(chain!.deltaMinutes, 15);
      expect(chain.crossesSleepTime, isFalse);
      expect(chain.shifts.map((s) => s.task.id).toList(), ['t2', 't3']);
      expect(chain.shifts[0].startMinutes, 14 * 60 + 45);
      expect(chain.shifts[1].startMinutes, 15 * 60 + 15);
    });
  });

  group('layoutBlocks sequential full-width', () {
    test('sorts chronologically and clips completed task visual duration before reclaimed incomplete task', () {
      final tasks = [
        _task('done', startMinutes: 14 * 60, estimatedMinutes: 60, isCompleted: true),
        _task('next', startMinutes: 14 * 60 + 30, estimatedMinutes: 30),
      ];

      final layouts = DaySchedulePlanner.layoutBlocks(
        dayTasks: tasks,
        dayEndHour: 3,
      );
      expect(layouts.length, 2);
      expect(layouts[0].task.id, 'done');
      expect(layouts[0].durationMinutes, 60);
      expect(layouts[0].displayDurationMinutes, 30);
      expect(layouts[1].task.id, 'next');
      expect(layouts[1].displayDurationMinutes, 30);
    });
  });

  group('computeAutoFill', () {
    test('skips occupied intervals and stops before sleepTimeMinutes', () {
      final now = DateTime(2026, 12, 17, 22, 10); // next 15m slot = 22:15
      final tasks = [
        _task('u1', estimatedMinutes: 30), // 22:15 - 22:45 (fits before 23:00)
        _task('u2', estimatedMinutes: 30), // 22:45 - 23:15 -> exceeds 23:00 sleep -> skipped
      ];

      final assignments = DaySchedulePlanner.computeAutoFill(
        dayTasks: tasks,
        now: now,
        settings: settings,
        isPlanningTomorrow: false,
      );

      expect(assignments.length, 1);
      expect(assignments[0].task.id, 'u1');
      expect(assignments[0].startMinutes, 22 * 60 + 15);
    });

    test('anchors at wakeTimeMinutes when planning tomorrow and skips morning + night sleep', () {
      final now = DateTime(2026, 12, 17, 23, 20);
      final tasks = [
        _task('u1', dayKey: '2026-12-18', estimatedMinutes: 45),
        _task('u2', dayKey: '2026-12-18', estimatedMinutes: 30),
      ];

      final assignments = DaySchedulePlanner.computeAutoFill(
        dayTasks: tasks,
        now: now,
        settings: settings,
        isPlanningTomorrow: true,
      );

      expect(assignments.length, 2);
      expect(assignments[0].startMinutes, 7 * 60);
      expect(assignments[1].startMinutes, 7 * 60 + 45);
    });

    test('computeAutoFill reschedules passed/overdue tasks into upcoming free slots', () {
      final now = DateTime(2026, 12, 17, 14, 10); // next 15m slot = 14:15
      final tasks = [
        _task('missed', startMinutes: 10 * 60, estimatedMinutes: 30), // ended 10:30 <= 14:10
        _task('upcoming', startMinutes: 14 * 60 + 30, estimatedMinutes: 30),
        _task('unsched', estimatedMinutes: 30),
      ];

      final assignments = DaySchedulePlanner.computeAutoFill(
        dayTasks: tasks,
        now: now,
        settings: settings,
        isPlanningTomorrow: false,
      );

      expect(assignments.map((a) => a.task.id).toList(), ['missed', 'unsched']);
      // 14:15-14:45 overlaps upcoming 14:30-15:00, so jumps to 15:00.
      expect(assignments[0].startMinutes, 15 * 60);
      expect(assignments[1].startMinutes, 15 * 60 + 30);
    });
  });

  group('isBlockPassed', () {
    test('flags only incomplete tasks whose end time has elapsed on Today', () {
      final now = DateTime(2026, 12, 17, 14, 0);
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('past', startMinutes: 13 * 60, estimatedMinutes: 45),
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isTrue,
      );
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('exact_end', startMinutes: 13 * 60 + 30, estimatedMinutes: 30),
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isTrue,
      );
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('in_progress', startMinutes: 13 * 60 + 45, estimatedMinutes: 30),
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isFalse,
      );
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('future', startMinutes: 15 * 60, estimatedMinutes: 30),
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isFalse,
      );
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('done_past', startMinutes: 10 * 60, estimatedMinutes: 30, isCompleted: true),
          now: now,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isFalse,
      );
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('tomorrow_past_hour', startMinutes: 9 * 60, estimatedMinutes: 30),
          now: now,
          settings: settings,
          isPlanningTomorrow: true,
        ),
        isFalse,
      );
    });

    test('handles late-night hours after midnight before dayEndHour', () {
      final lateNight = DateTime(2026, 12, 18, 1, 30);
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('earlier_night', startMinutes: 23 * 60, estimatedMinutes: 30),
          now: lateNight,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isTrue,
      );
      expect(
        DaySchedulePlanner.isBlockPassed(
          task: _task('later_night', startMinutes: 2 * 60, estimatedMinutes: 30),
          now: lateNight,
          settings: settings,
          isPlanningTomorrow: false,
        ),
        isFalse,
      );
    });
  });
}
