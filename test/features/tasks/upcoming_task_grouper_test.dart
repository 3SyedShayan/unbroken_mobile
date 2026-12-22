import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';

void main() {
  final today = DateTime(2026, 12, 3); // Thursday

  UpcomingTask makeTask(
    String id,
    String title, {
    String? scheduledDateKey,
    String? rolledFromDayKey,
    String? category,
    DateTime? reminderAt,
    bool isCompleted = false,
    int sortOrder = 0,
  }) {
    return UpcomingTask(
      id: id,
      title: title,
      scheduledDateKey: scheduledDateKey,
      rolledFromDayKey: rolledFromDayKey,
      category: category,
      reminderAt: reminderAt,
      isCompleted: isCompleted,
      sortOrder: sortOrder,
      createdAt: DateTime(2026, 12, 1),
    );
  }

  group('UpcomingTaskGrouper.horizonFor', () {
    test('classifies overdue, today, tomorrow, thisWeek, later, someday', () {
      expect(
        UpcomingTaskGrouper.horizonFor('2026-12-01', today),
        UpcomingHorizon.overdue,
      );
      expect(
        UpcomingTaskGrouper.horizonFor('2026-12-03', today),
        UpcomingHorizon.today,
      );
      expect(
        UpcomingTaskGrouper.horizonFor('2026-12-04', today),
        UpcomingHorizon.tomorrow,
      );
      expect(
        UpcomingTaskGrouper.horizonFor('2026-12-10', today),
        UpcomingHorizon.thisWeek,
      );
      expect(
        UpcomingTaskGrouper.horizonFor('2026-12-11', today),
        UpcomingHorizon.later,
      );
      expect(
        UpcomingTaskGrouper.horizonFor(null, today),
        UpcomingHorizon.someday,
      );
      expect(
        UpcomingTaskGrouper.horizonFor('', today),
        UpcomingHorizon.someday,
      );
    });
  });

  group('UpcomingTaskGrouper.groupActiveTasks', () {
    test('groups active tasks chronologically and excludes completed', () {
      final tasks = [
        makeTask('t1', 'Later item', scheduledDateKey: '2026-12-20'),
        makeTask('t2', 'Someday item'),
        makeTask('t3', 'Done item', scheduledDateKey: '2026-12-03', isCompleted: true),
        makeTask('t4', 'Overdue item', scheduledDateKey: '2026-12-02'),
        makeTask('t5', 'Today item', scheduledDateKey: '2026-12-03'),
        makeTask('t6', 'Tomorrow item', scheduledDateKey: '2026-12-04'),
        makeTask('t7', 'Week item', scheduledDateKey: '2026-12-07'),
      ];

      final groups = UpcomingTaskGrouper.groupActiveTasks(tasks, today);
      expect(
        groups.map((g) => g.horizon).toList(),
        [
          UpcomingHorizon.overdue,
          UpcomingHorizon.today,
          UpcomingHorizon.tomorrow,
          UpcomingHorizon.thisWeek,
          UpcomingHorizon.later,
          UpcomingHorizon.someday,
        ],
      );
      expect(groups[0].tasks.single.id, 't4');
      expect(groups[1].tasks.single.id, 't5');
      expect(groups[5].tasks.single.id, 't2');
    });
  });

  group('UpcomingTaskGrouper.unpushedDueCount & matchSuggestions', () {
    test('counts only incomplete overdue tasks not on activeDayKey', () {
      final tasks = [
        makeTask('t1', 'Pay rent', scheduledDateKey: '2026-12-02'),
        makeTask('t2', 'Call dentist', scheduledDateKey: '2026-12-03'),
        makeTask('t3', 'Overdue 2', scheduledDateKey: '2026-12-01'),
        makeTask('t4', 'Tomorrow task', scheduledDateKey: '2026-12-04'),
        makeTask('t5', 'Done overdue', scheduledDateKey: '2026-12-01', isCompleted: true),
      ];

      final count = UpcomingTaskGrouper.unpushedDueCount(
        tasks: tasks,
        today: today,
        activeDayKey: '2026-12-03',
        activeTaskIds: {'t2'},
      );
      expect(count, 2);
    });

    test('matches live typing suggestions prioritizing prefix and urgency', () {
      final tasks = [
        makeTask('t1', 'Review budget', scheduledDateKey: '2026-12-20'),
        makeTask('t2', 'Buy coffee beans', scheduledDateKey: '2026-12-05'),
        makeTask('t3', 'Buy milk', scheduledDateKey: '2026-12-02'),
        makeTask('t4', 'Buy bread', scheduledDateKey: '2026-12-04'),
        makeTask('t5', 'Already in today buy', scheduledDateKey: '2026-12-03'),
      ];

      final matches = UpcomingTaskGrouper.matchSuggestions(
        tasks: tasks,
        query: 'buy',
        today: today,
        activeDayKey: '2026-12-03',
        activeTaskIds: {'t5'},
        limit: 2,
      );
      expect(matches.map((t) => t.id).toList(), ['t3', 't4']);
    });
  });

  group('UpcomingTaskGrouper.dateBadge, quickPresets & unique IDs', () {
    test('generateTaskId produces unique RFC 4122 UUID v4 IDs within 64 chars', () {
      final uuidPattern = RegExp(
        r'^t_[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final ids = <String>{};
      for (var i = 0; i < 100; i++) {
        final id = UpcomingTaskGrouper.generateTaskId();
        expect(id.length, lessThanOrEqualTo(64));
        expect(uuidPattern.hasMatch(id), isTrue);
        ids.add(id);
      }
      expect(ids.length, 100);
    });

    test('generates urgency badges cleanly', () {
      expect(
        UpcomingTaskGrouper.dateBadge('2026-12-02', today)?.urgency,
        TaskDateUrgency.overdue,
      );
      expect(
        UpcomingTaskGrouper.dateBadge('2026-12-02', today)?.label,
        'Yesterday',
      );
      expect(
        UpcomingTaskGrouper.dateBadge('2026-12-01', today)?.label,
        'Overdue 2d',
      );
      expect(
        UpcomingTaskGrouper.dateBadge('2026-12-03', today)?.urgency,
        TaskDateUrgency.today,
      );
      expect(
        UpcomingTaskGrouper.dateBadge('2026-12-04', today)?.label,
        'Tomorrow',
      );
      expect(UpcomingTaskGrouper.dateBadge(null, today), isNull);
    });

    test('computes Today, Tomorrow, Weekend, Next Week presets without duplicates', () {
      // Thursday Dec 3 -> Today Dec 3, Tomorrow Fri Dec 4, Weekend Sat Dec 5, Next Week Mon Dec 7
      final presets = UpcomingTaskGrouper.quickPresets(
        today,
        weekStartsMonday: true,
      );
      expect(presets.map((p) => p.label).toList(), [
        'Today',
        'Tomorrow',
        'Weekend',
        'Next Week',
      ]);
      expect(presets.map((p) => p.dayKey).toList(), [
        '2026-12-03',
        '2026-12-04',
        '2026-12-05',
        '2026-12-07',
      ]);

      // Friday Dec 4 -> Tomorrow is Saturday Dec 5, so Weekend deduplicates
      final fridayPresets = UpcomingTaskGrouper.quickPresets(
        DateTime(2026, 12, 4),
        weekStartsMonday: true,
      );
      expect(fridayPresets.map((p) => p.label).toList(), [
        'Today',
        'Tomorrow',
        'Next Week',
      ]);
    });
  });

  group('UpcomingHorizon.oldTasks, completed Today sorting & TaskCategory', () {
    test('places unscheduled rolled-over tasks into oldTasks after today', () {
      final tasks = [
        makeTask('t_someday', 'Someday'),
        makeTask('t_old', 'Unfinished yesterday', rolledFromDayKey: '2026-12-02'),
        makeTask('t_today', 'Due today', scheduledDateKey: '2026-12-03'),
        makeTask('t_tomorrow', 'Due tomorrow', scheduledDateKey: '2026-12-04'),
        makeTask(
          't_rescheduled',
          'Old task rescheduled',
          scheduledDateKey: '2026-12-04',
          rolledFromDayKey: '2026-12-01',
        ),
      ];

      final groups = UpcomingTaskGrouper.groupActiveTasks(tasks, today);
      expect(
        groups.map((g) => g.horizon).toList(),
        [
          UpcomingHorizon.today,
          UpcomingHorizon.oldTasks,
          UpcomingHorizon.tomorrow,
          UpcomingHorizon.someday,
        ],
      );
      expect(UpcomingHorizon.today.title, 'Today');
      expect(groups[1].tasks.map((t) => t.id).toList(), ['t_old']);
      expect(
        groups[2].tasks.map((t) => t.id).toList(),
        containsAll(['t_tomorrow', 't_rescheduled']),
      );
    });

    test('includeCompletedToday keeps completed Today tasks inline at the bottom', () {
      final tasks = [
        makeTask('t_done_today', 'Done today', scheduledDateKey: '2026-12-03', isCompleted: true, sortOrder: 0),
        makeTask('t_todo_today', 'Todo today', scheduledDateKey: '2026-12-03', isCompleted: false, sortOrder: 1),
        makeTask('t_done_other', 'Done yesterday', scheduledDateKey: '2026-12-02', isCompleted: true),
      ];

      final groups = UpcomingTaskGrouper.groupActiveTasks(
        tasks,
        today,
        includeCompletedToday: true,
      );
      expect(groups.length, 1);
      expect(groups.single.horizon, UpcomingHorizon.today);
      expect(
        groups.single.tasks.map((t) => t.id).toList(),
        ['t_todo_today', 't_done_today'],
      );
    });

    test('excludes tasks on activeDayKey or in activeTaskIds from due count and suggestions', () {
      final tasks = [
        makeTask('t_1', 'Original title', scheduledDateKey: '2026-12-02'),
        makeTask('t_2', 'Second overdue', scheduledDateKey: '2026-12-01'),
      ];

      expect(
        UpcomingTaskGrouper.unpushedDueCount(
          tasks: tasks,
          today: today,
          activeDayKey: '2026-12-03',
          activeTaskIds: {'t_1'},
        ),
        1,
      );
      expect(
        UpcomingTaskGrouper.matchSuggestions(
          tasks: tasks,
          query: 'Original',
          today: today,
          activeDayKey: '2026-12-03',
          activeTaskIds: {'t_1'},
        ),
        isEmpty,
      );
    });

    test('TaskCategory sanitizes, assigns deterministic colors, and has zero presets', () {
      expect(TaskCategory.sanitize('   '), isNull);
      expect(TaskCategory.sanitize('  Errands  '), 'Errands');
      expect(TaskCategory.sanitize('a' * 50)?.length, TaskCategory.maxLength);

      expect(
        TaskCategory.colorFor('Deep Work'),
        TaskCategory.colorFor('  deep work '),
      );

      expect(TaskCategory.mergeAvailable(const [], const []), isEmpty);
      final merged = TaskCategory.mergeAvailable(
        ['Research', 'ops'],
        [
          makeTask('t1', 'A', category: 'OPS'),
          makeTask('t2', 'B', category: 'Billing'),
        ],
      );
      expect(merged, ['Billing', 'ops', 'Research']);
    });
  });

  group('UpcomingTaskGrouper.groupForTasksScreen', () {
    test('consolidates tasks into Needs Attention, Today, Upcoming, and Someday buckets', () {
      final tasks = [
        makeTask('t_overdue', 'Overdue bill', scheduledDateKey: '2026-12-01'),
        makeTask('t_old', 'Rolled over', rolledFromDayKey: '2026-12-02'),
        makeTask('t_today_todo', 'Today todo', scheduledDateKey: '2026-12-03', sortOrder: 1),
        makeTask('t_today_done', 'Today done', scheduledDateKey: '2026-12-03', isCompleted: true, sortOrder: 0),
        makeTask('t_tomorrow', 'Tomorrow task', scheduledDateKey: '2026-12-04'),
        makeTask('t_week', 'This week task', scheduledDateKey: '2026-12-07'),
        makeTask('t_later', 'Later task', scheduledDateKey: '2027-01-15'),
        makeTask('t_someday', 'Someday idea'),
        makeTask('t_old_done', 'Old done', scheduledDateKey: '2026-12-01', isCompleted: true),
      ];

      final buckets = UpcomingTaskGrouper.groupForTasksScreen(
        tasks,
        today,
        activeDayKey: '2026-12-03',
      );

      expect(
        buckets.needsAttention.map((t) => t.id).toList(),
        ['t_overdue', 't_old'],
      );
      expect(
        buckets.todayTasks.map((t) => t.id).toList(),
        ['t_today_todo', 't_today_done'],
      );
      expect(
        buckets.upcoming.map((t) => t.id).toList(),
        ['t_tomorrow', 't_week', 't_later'],
      );
      expect(
        buckets.someday.map((t) => t.id).toList(),
        ['t_someday'],
      );
      expect(buckets.hasNonTodayTasks, isTrue);
      expect(buckets.isEmpty, isFalse);
    });
  });
}
