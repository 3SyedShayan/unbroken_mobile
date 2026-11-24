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
          '0': {'id': 's0', 'text': 'Task A', 'done': false},
          '1': {'id': 's1', 'text': '   ', 'done': false}, // empty text
          '2': {'id': 's2', 'text': 'Task C', 'done': true},
        },
      };

      final sanitized = CloudUidToEmailMigrator.sanitizeFocusPayload(
        docID: '2026-11-24',
        data: input,
      );

      expect(sanitized, isNotNull);
      expect(sanitized!.id, equals('2026-11-24'));
      final slots = sanitized.payload['slots'] as Map<String, dynamic>;
      expect(slots.length, equals(2));
      expect(slots['0']['text'], equals('Task A'));
      expect(slots['1']['text'], equals('Task C')); // re-indexed from 2 to 1
    });

    test('sanitizeGoalFolderPayload and sanitizeGoalPayload enforce constraints', () {
      final folderInput = <String, dynamic>{
        'id': 'folder_fitness',
        'name': ' Fitness ',
        'cadence': 'monthly',
        'emoji': '💪',
        'colorHex': '#E07A5F',
        'sortOrder': 1,
      };

      final folder = CloudUidToEmailMigrator.sanitizeGoalFolderPayload(
        docID: 'folder_fitness',
        data: folderInput,
      );
      expect(folder, isNotNull);
      expect(folder!.payload['name'], equals('Fitness'));
      expect(folder.payload['cadence'], equals('monthly'));

      final goalInput = <String, dynamic>{
        'id': 'goal_run_5k',
        'folderId': 'folder_fitness',
        'title': ' Run 5k ',
        'isCompleted': false,
        'sortOrder': 0,
      };

      final goal = CloudUidToEmailMigrator.sanitizeGoalPayload(
        docID: 'goal_run_5k',
        data: goalInput,
      );
      expect(goal, isNotNull);
      expect(goal!.payload['title'], equals('Run 5k'));
      expect(goal.payload['folderId'], equals('folder_fitness'));
    });
  });
}
