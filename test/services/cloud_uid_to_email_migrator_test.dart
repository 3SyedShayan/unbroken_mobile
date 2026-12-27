import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/auth/models/auth_user.dart';
import 'package:unbroken_mobile/services/firebase/cloud_uid_to_email_migrator.dart';
import 'package:unbroken_mobile/services/firebase/collections.dart';

void main() {
  group('Collections.userDocumentId & AuthUser.firestoreDocumentId', () {
    test('normalizes valid emails to lowercase trimmed document ID', () {
      expect(
        Collections.userDocumentId(' User.Name@Example.COM \n'),
        equals('user.name@example.com'),
      );
      expect(
        Collections.userDocumentId('test+1@domain.co.uk'),
        equals('test+1@domain.co.uk'),
      );
    });

    test('rejects invalid email formats', () {
      expect(Collections.userDocumentId(null), isNull);
      expect(Collections.userDocumentId(''), isNull);
      expect(Collections.userDocumentId('   '), isNull);
      expect(Collections.userDocumentId('notanemail'), isNull);
      expect(Collections.userDocumentId('user@domain/sub'), isNull);
      expect(Collections.userDocumentId('.'), isNull);
      expect(Collections.userDocumentId('..'), isNull);
    });

    test('AuthUser exposes canonical firestoreDocumentId', () {
      const user = AuthUser(
        uid: 'uid_12345',
        email: 'Hello@World.com',
        displayName: 'Tester',
      );
      expect(user.firestoreDocumentId, equals('hello@world.com'));

      const userNoEmail = AuthUser(uid: 'uid_anon');
      expect(userNoEmail.firestoreDocumentId, isNull);
    });
  });

  group('CloudUidToEmailMigrator Sanitizers', () {
    test('sanitizedUserPayload clamps ranges and enforces schemaVersion 1', () {
      final input = <String, dynamic>{
        'dayEndHour': 25,
        'atRiskWindowHours': 0,
        'habitOrder': List.generate(150, (i) => 'habit_$i'),
        'weekStartMonday': true,
        'hasOnboarded': true,
        'didCheckInOnce': true,
      };

      final sanitized = CloudUidToEmailMigrator.sanitizedUserPayload(input);
      expect(sanitized['dayEndHour'], equals(23));
      expect(sanitized['atRiskWindowHours'], equals(1));
      expect(sanitized['schemaVersion'], equals(1));
      expect((sanitized['habitOrder'] as List).length, equals(100));
      expect(sanitized['weekStartMonday'], isTrue);
      expect(sanitized['hasOnboarded'], isTrue);
      expect(sanitized['didCheckInOnce'], isTrue);
    });

    test('sanitizeHabitPayload validates frequency, color, and streak counts', () {
      final input = <String, dynamic>{
        'id': 'H_MEDITATION_1',
        'name': ' Meditation ',
        'emoji': '🧘',
        'colorHex': '#ff5733',
        'frequency': 'weekly_unknown', // invalid frequency
        'sortOrder': 5,
        'currentStreak': 12,
        'bestStreak': 20,
        'totalCheckIns': 45,
        'lastCompletedDayKey': '2026-11-20',
      };

      final sanitized = CloudUidToEmailMigrator.sanitizeHabitPayload(
        docID: 'H_MEDITATION_1',
        data: input,
      );

      expect(sanitized, isNotNull);
      expect(sanitized!.id, equals('h_meditation_1'));
      expect(sanitized.payload['name'], equals('Meditation'));
      expect(sanitized.payload['frequency'], equals('daily')); // fallback
      expect(sanitized.payload['colorHex'], equals('#ff5733'));
      expect(sanitized.payload['currentStreak'], equals(12));
      expect(sanitized.payload['lastCompletedDayKey'], equals('2026-11-20'));
      expect(sanitized.payload.containsKey('notes'), isFalse);
    });

    test('sanitizeHabitPayload preserves notes, clamps at 5000 chars, and omits blanks', () {
      final longNotes = 'x' * 5500;
      final sanitizedLong = CloudUidToEmailMigrator.sanitizeHabitPayload(
        docID: 'h_read',
        data: <String, dynamic>{
          'id': 'h_read',
          'name': 'Read',
          'notes': '  $longNotes  ',
        },
      );
      expect(sanitizedLong, isNotNull);
      expect(sanitizedLong!.payload['notes'], equals('x' * 5000));

      final sanitizedBlank = CloudUidToEmailMigrator.sanitizeHabitPayload(
        docID: 'h_walk',
        data: <String, dynamic>{
          'id': 'h_walk',
          'name': 'Walk',
          'notes': '   \n\t  ',
        },
      );
      expect(sanitizedBlank, isNotNull);
      expect(sanitizedBlank!.payload.containsKey('notes'), isFalse);
    });

    test('sanitizeHabitPayload preserves valid scheduledStartMinutes & reminderEnabled and strips invalid values', () {
      final valid = CloudUidToEmailMigrator.sanitizeHabitPayload(
        docID: 'h_run',
        data: <String, dynamic>{
          'id': 'h_run',
          'name': 'Morning run',
          'scheduledStartMinutes': 450,
          'reminderEnabled': true,
        },
      );
      expect(valid, isNotNull);
      expect(valid!.payload['scheduledStartMinutes'], equals(450));
      expect(valid.payload['reminderEnabled'], isTrue);

      final unscheduledWithReminder =
          CloudUidToEmailMigrator.sanitizeHabitPayload(
            docID: 'h_stretch',
            data: <String, dynamic>{
              'id': 'h_stretch',
              'name': 'Stretch',
              'scheduledStartMinutes': 2000, // out of range
              'reminderEnabled': true,
            },
          );
      expect(unscheduledWithReminder, isNotNull);
      expect(
        unscheduledWithReminder!.payload.containsKey('scheduledStartMinutes'),
        isFalse,
      );
      expect(
        unscheduledWithReminder.payload.containsKey('reminderEnabled'),
        isFalse,
      );
    });

    test('sanitizeEntryPayload parses composite docID and validates fields', () {
      final input = <String, dynamic>{
        'source': 'shortcuts',
        'platform': 'macos',
      };

      final sanitized = CloudUidToEmailMigrator.sanitizeEntryPayload(
        docID: 'h_read_2026-11-24',
        data: input,
      );

      expect(sanitized, isNotNull);
      expect(sanitized!.id, equals('h_read_2026-11-24'));
      expect(sanitized.payload['habitId'], equals('h_read'));
      expect(sanitized.payload['logicalDayKey'], equals('2026-11-24'));
      expect(sanitized.payload['source'], equals('shortcuts'));
      expect(sanitized.payload['platform'], equals('macos'));
    });

    test('sanitizeFocusPayload cleans empty slots and re-indexes sequentially', () {
      final input = <String, dynamic>{
        'logicalDayKey': '2026-11-24',
        'slots': <String, dynamic>{
          '0': {'id': 's0', 'text': 'Task A', 'done': false, 'estimatedMinutes': 30},
          '1': {'id': 's1', 'text': '   ', 'done': false}, // empty text
          '2': {'id': 's2', 'text': 'Task C', 'done': true, 'estimatedMinutes': 5000},
          '3': {'id': 's3', 'text': 'Task D', 'done': false, 'estimatedMinutes': 0},
        },
      };

      final sanitized = CloudUidToEmailMigrator.sanitizeFocusPayload(
        docID: '2026-11-24',
        data: input,
      );

      expect(sanitized, isNotNull);
      expect(sanitized!.id, equals('2026-11-24'));
      final slots = sanitized.payload['slots'] as Map<String, dynamic>;
      expect(slots.length, equals(3));
      expect(slots['0']['text'], equals('Task A'));
      expect(slots['0']['estimatedMinutes'], equals(30));
      expect(slots['1']['text'], equals('Task C')); // re-indexed from 2 to 1
      expect(slots['1']['estimatedMinutes'], equals(1440)); // clamped
      expect(slots['2']['text'], equals('Task D'));
      expect(slots['2'].containsKey('estimatedMinutes'), isFalse);
      expect(sanitized.payload.containsKey('isFinalized'), isFalse);

      final finalized = CloudUidToEmailMigrator.sanitizeFocusPayload(
        docID: '2026-11-24',
        data: {...input, 'isFinalized': true},
      );
      expect(finalized, isNotNull);
      expect(finalized!.payload['isFinalized'], isTrue);
    });

    test('sanitizeGoalHorizonPayload and sanitizeGoalItemPayload enforce constraints', () {
      final horizonInput = <String, dynamic>{
        'id': 'gh_fitness',
        'name': ' Fitness Sprint ',
        'startDateKey': '2026-04-01',
        'endDateKey': '2026-06-30',
        'iconKey': 'fitness',
        'colorHex': '#4FA96A',
        'sortOrder': 1,
      };

      final horizon = CloudUidToEmailMigrator.sanitizeGoalHorizonPayload(
        docID: 'gh_fitness',
        data: horizonInput,
      );
      expect(horizon, isNotNull);
      expect(horizon!.payload['name'], equals('Fitness Sprint'));
      expect(horizon.payload['iconKey'], equals('fitness'));
      expect(horizon.payload['startDateKey'], equals('2026-04-01'));
      expect(horizon.payload['endDateKey'], equals('2026-06-30'));

      final goalInput = <String, dynamic>{
        'id': 'g_run_5k',
        'horizon': 'custom',
        'customHorizonId': 'gh_fitness',
        'category': ' Health ',
        'title': ' Run 5k ',
        'isCompleted': false,
        'sortOrder': 0,
      };

      final goal = CloudUidToEmailMigrator.sanitizeGoalItemPayload(
        docID: 'g_run_5k',
        data: goalInput,
      );
      expect(goal, isNotNull);
      expect(goal!.payload['title'], equals('Run 5k'));
      expect(goal.payload['horizon'], equals('custom'));
      expect(goal.payload['customHorizonId'], equals('gh_fitness'));
      expect(goal.payload['category'], equals('Health'));
    });
  });
}
