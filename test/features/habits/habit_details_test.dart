import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/models/streak_stats.dart';
import 'package:unbroken_mobile/features/core/habits/repositories/habits_repo.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/views/detail/detail.dart';
import 'package:unbroken_mobile/features/core/habits/views/form/form.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/habit_row_card.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/features/support/settings/repositories/settings_repo.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';

class _RecordingHabitsRepo extends HabitsRepo {
  final List<Map<String, dynamic>> initialHabits;
  final List<({Map<String, dynamic> data, bool isUpdate})> upserts = [];

  _RecordingHabitsRepo({
    this.initialHabits = const [],
  }) : super.test();

  @override
  Stream<List<Map<String, dynamic>>> observeHabits(String uid) =>
      Stream.value(initialHabits);

  @override
  Stream<List<Map<String, dynamic>>> observeEntries(
    String uid, {
    String? windowStartKey,
  }) =>
      Stream.value(const []);

  @override
  Future<void> upsertHabit(
    String uid,
    Map<String, dynamic> habitData, {
    bool isUpdate = false,
    List<String>? appendHabitOrder,
  }) async {
    upserts.add((data: Map<String, dynamic>.from(habitData), isUpdate: isUpdate));
  }
}

class _FakeSettingsRepo extends SettingsRepo {
  final DaySettings settings;

  _FakeSettingsRepo(this.settings) : super.test();

  @override
  Stream<Map<String, dynamic>?> observeSettings(String uid) =>
      Stream.value(settings.toJson());

  @override
  Future<void> updateSettings(String uid, Map<String, dynamic> data) async {}

  @override
  Future<Map<String, dynamic>> loadLocalPreferences() async => {
        'hasOnboarded': true,
        'didCheckInOnce': true,
        'streakSounds': settings.streakSounds,
      };

  @override
  Future<void> updateLocalPreferences(Map<String, dynamic> prefs) async {}

  @override
  Future<void> clearLocalPreferences() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Habit.notes model serialization', () {
    test('round-trips multiline notes and handles null / missing legacy docs', () {
      const multiline = '1. Warm up 5 mins\n2. 20 mins deep focus\n\nNo phone.';
      final habit = Habit(
        id: 'h_focus',
        name: 'Deep Focus',
        notes: multiline,
        createdAt: DateTime(2026, 12, 1),
      );

      expect(habit.hasNotes, isTrue);
      final parsed = Habit.fromJson(habit.toJson());
      expect(parsed.notes, equals(multiline));
      expect(parsed.hasNotes, isTrue);

      final legacyJson = Map<String, dynamic>.from(habit.toJson())
        ..remove('notes');
      final legacy = Habit.fromJson(legacyJson);
      expect(legacy.notes, isNull);
      expect(legacy.hasNotes, isFalse);

      final whitespaceHabit = habit.copyWith(notes: '   \n  ');
      expect(whitespaceHabit.hasNotes, isFalse);
    });
  });

  group('HabitsCubit notes persistence', () {
    test('createHabit trims, normalizes blank to null, and clamps at maxNotesLength', () async {
      final repo = _RecordingHabitsRepo();
      final cubit = HabitsCubit(repo: repo);
      cubit.startObserving('user@example.com');
      await Future<void>.delayed(Duration.zero);

      await cubit.createHabit(
        name: 'Read',
        emoji: '📖',
        colorHex: '#E2603A',
        notes: '  Read 20 pages before sleep.\nHighlight key takeaways.  ',
      );
      expect(repo.upserts.length, 1);
      expect(repo.upserts.last.isUpdate, isFalse);
      expect(
        repo.upserts.last.data['notes'],
        equals('Read 20 pages before sleep.\nHighlight key takeaways.'),
      );

      await cubit.createHabit(
        name: 'Walk',
        emoji: '🏃',
        colorHex: '#4FA96A',
        notes: '   \n  ',
      );
      expect(repo.upserts.last.data['notes'], isNull);

      await cubit.createHabit(
        name: 'Long Protocol',
        emoji: '✍️',
        colorHex: '#3E7BC4',
        notes: 'a' * (Habit.maxNotesLength + 250),
      );
      expect(
        (repo.upserts.last.data['notes'] as String).length,
        equals(Habit.maxNotesLength),
      );

      await cubit.close();
    });

    test('updateHabit normalizes empty notes to null and clamps long text', () async {
      final repo = _RecordingHabitsRepo();
      final cubit = HabitsCubit(repo: repo);
      cubit.startObserving('user@example.com');
      await Future<void>.delayed(Duration.zero);

      final habit = Habit(
        id: 'h_meditate',
        name: 'Meditate',
        notes: '   ',
        createdAt: DateTime(2026, 12, 1),
      );

      await cubit.updateHabit(habit);
      expect(repo.upserts.last.isUpdate, isTrue);
      expect(repo.upserts.last.data['notes'], isNull);

      await cubit.updateHabit(
        habit.copyWith(notes: 'b' * (Habit.maxNotesLength + 50)),
      );
      expect(
        (repo.upserts.last.data['notes'] as String).length,
        equals(Habit.maxNotesLength),
      );

      await cubit.close();
    });
  });

  group('HabitRowCard visibility invariant (Today screen)', () {
    testWidgets('never displays habit.notes on Today habit row card', (tester) async {
      const secretDetails = 'Private long routine details never shown on Today';
      final habit = Habit(
        id: 'h_run',
        name: 'Morning Run',
        emoji: '🏃',
        notes: secretDetails,
        createdAt: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: HabitRowCard(
                habit: habit,
                isDone: false,
                stats: const StreakStats(current: 5, best: 10),
                recentDays: List<bool>.filled(10, true),
                onTap: () {},
                onToggle: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Morning Run'), findsOneWidget);
      expect(find.textContaining('Private long routine'), findsNothing);
      expect(find.text(secretDetails), findsNothing);
    });
  });

  group('HabitDetailScreen details card', () {
    Future<({HabitsCubit habitsCubit, SettingsCubit settingsCubit})>
        pumpDetail(
      WidgetTester tester, {
      required Habit habit,
    }) async {
      const settings = DaySettings(dayEndHour: 3, streakSounds: false);
      final settingsCubit = SettingsCubit(repo: _FakeSettingsRepo(settings));
      final habitsCubit = HabitsCubit(
        repo: _RecordingHabitsRepo(initialHabits: [habit.toJson()]),
      );

      habitsCubit.startObserving('user@example.com');
      await settingsCubit.startObserving('user@example.com');

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<HabitsCubit>.value(value: habitsCubit),
          ],
          child: MaterialApp(home: HabitDetailScreen(habit: habit)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      return (habitsCubit: habitsCubit, settingsCubit: settingsCubit);
    }

    testWidgets('shows quiet Add details prompt when habit has no notes', (tester) async {
      final habit = Habit(
        id: 'h_water',
        name: 'Hydrate',
        emoji: '💧',
        createdAt: DateTime(2026, 12, 1),
      );

      final cubits = await pumpDetail(tester, habit: habit);

      expect(find.text('Add details'), findsOneWidget);
      expect(find.text('DETAILS'), findsNothing);

      await cubits.habitsCubit.close();
      await cubits.settingsCubit.close();
    });

    testWidgets('shows short details in full as SelectableText without Show more toggle', (tester) async {
      const shortNotes = 'Drink 500ml water right after waking up.';
      final habit = Habit(
        id: 'h_water',
        name: 'Hydrate',
        emoji: '💧',
        notes: shortNotes,
        createdAt: DateTime(2026, 12, 1),
      );

      final cubits = await pumpDetail(tester, habit: habit);

      expect(find.text('DETAILS'), findsOneWidget);
      expect(find.text(shortNotes), findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.text('Show more'), findsNothing);

      await cubits.habitsCubit.close();
      await cubits.settingsCubit.close();
    });

    testWidgets('collapses long multi-paragraph details and toggles Show more / Show less', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final longNotes = List.generate(
        12,
        (i) => 'Step ${i + 1}: Complete this detailed part of the daily habit routine carefully.',
      ).join('\n');

      final habit = Habit(
        id: 'h_workout',
        name: 'Strength Training',
        emoji: '💪',
        notes: longNotes,
        createdAt: DateTime(2026, 12, 1),
      );

      final cubits = await pumpDetail(tester, habit: habit);

      expect(find.text('DETAILS'), findsOneWidget);
      expect(find.text('Show more'), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);

      final verticalScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Show more'),
        120,
        scrollable: verticalScrollable,
      );
      await tester.pump();

      await tester.tap(find.text('Show more'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Show less'), findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);

      await tester.ensureVisible(find.text('Show less'));
      await tester.pump();
      await tester.tap(find.text('Show less'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.scrollUntilVisible(
        find.text('Show more'),
        -120,
        scrollable: verticalScrollable,
      );
      await tester.pump();

      expect(find.text('Show more'), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);

      await cubits.habitsCubit.close();
      await cubits.settingsCubit.close();
    });
  });

  group('HabitFormScreen details field', () {
    testWidgets('creates habit with multiline notes', (tester) async {
      final repo = _RecordingHabitsRepo();
      final cubit = HabitsCubit(repo: repo);
      cubit.startObserving('user@example.com');

      await tester.pumpWidget(
        BlocProvider<HabitsCubit>.value(
          value: cubit,
          child: const MaterialApp(home: HabitFormScreen()),
        ),
      );
      await tester.pump();

      await tester.enterText(find.byKey(const ValueKey('name')), 'Journal');
      await tester.pump();

      final listScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      final notesField = find.byKey(const ValueKey('notes'));
      await tester.scrollUntilVisible(
        notesField,
        200,
        scrollable: listScrollable,
      );
      await tester.pump();
      await tester.enterText(
        notesField,
        'Line 1: Gratitude\nLine 2: Top priority',
      );
      await tester.pump();

      await tester.tap(find.byType(AppButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(repo.upserts.length, 1);
      expect(repo.upserts.first.isUpdate, isFalse);
      expect(
        repo.upserts.first.data['notes'],
        equals('Line 1: Gratitude\nLine 2: Top priority'),
      );

      await cubit.close();
    });

    testWidgets('pre-fills existing notes on edit and clears to null when emptied', (tester) async {
      final existing = Habit(
        id: 'h_journal',
        name: 'Journal',
        emoji: '✍️',
        notes: 'Initial morning reflection notes',
        createdAt: DateTime(2026, 12, 1),
      );
      final repo = _RecordingHabitsRepo(initialHabits: [existing.toJson()]);
      final cubit = HabitsCubit(repo: repo);
      cubit.startObserving('user@example.com');

      await tester.pumpWidget(
        BlocProvider<HabitsCubit>.value(
          value: cubit,
          child: MaterialApp(home: HabitFormScreen(habit: existing)),
        ),
      );
      await tester.pump();

      final listScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      final notesField = find.byKey(const ValueKey('notes'));
      await tester.scrollUntilVisible(
        notesField,
        200,
        scrollable: listScrollable,
      );
      await tester.pump();
      expect(find.text('Initial morning reflection notes'), findsOneWidget);

      await tester.enterText(notesField, '   ');
      await tester.pump();

      await tester.tap(find.byType(AppButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(repo.upserts.length, 1);
      expect(repo.upserts.first.isUpdate, isTrue);
      expect(repo.upserts.first.data['notes'], isNull);

      await cubit.close();
    });
  });

  group('Habit.estimatedMinutes model, persistence, and detail display', () {
    test('round-trips estimatedMinutes and handles null on legacy docs', () {
      final habit = Habit(
        id: 'h_meditate',
        name: 'Meditate',
        estimatedMinutes: 20,
        createdAt: DateTime(2026, 12, 1),
      );
      final parsed = Habit.fromJson(habit.toJson());
      expect(parsed.estimatedMinutes, 20);

      final legacyJson = Map<String, dynamic>.from(habit.toJson())
        ..remove('estimatedMinutes');
      final legacy = Habit.fromJson(legacyJson);
      expect(legacy.estimatedMinutes, isNull);
    });

    test('createHabit and updateHabit sanitize and persist estimatedMinutes', () async {
      final repo = _RecordingHabitsRepo();
      final cubit = HabitsCubit(repo: repo);
      cubit.startObserving('user@example.com');
      await Future<void>.delayed(Duration.zero);

      await cubit.createHabit(
        name: 'Deep Work',
        emoji: '🧠',
        colorHex: '#E2603A',
        estimatedMinutes: 45,
      );
      expect(repo.upserts.last.isUpdate, isFalse);
      expect(repo.upserts.last.data['estimatedMinutes'], 45);

      await cubit.createHabit(
        name: 'Invalid Zero',
        emoji: '🌱',
        colorHex: '#E2603A',
        estimatedMinutes: 0,
      );
      expect(repo.upserts.last.data['estimatedMinutes'], isNull);

      await cubit.close();
    });

    testWidgets('HabitDetailScreen shows duration pill when clicking a habit', (tester) async {
      final habit = Habit(
        id: 'h_run',
        name: 'Morning Run',
        emoji: '🏃',
        estimatedMinutes: 45,
        createdAt: DateTime(2026, 12, 1),
      );
      final repo = _RecordingHabitsRepo(initialHabits: [habit.toJson()]);
      final settingsRepo = _FakeSettingsRepo(const DaySettings());
      final habitsCubit = HabitsCubit(repo: repo);
      final settingsCubit = SettingsCubit(repo: settingsRepo);
      habitsCubit.startObserving('user@example.com');
      await settingsCubit.startObserving('user@example.com');

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<HabitsCubit>.value(value: habitsCubit),
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
          ],
          child: MaterialApp(home: HabitDetailScreen(habit: habit)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('45m'), findsOneWidget);

      await habitsCubit.close();
      await settingsCubit.close();
    });
  });
}
