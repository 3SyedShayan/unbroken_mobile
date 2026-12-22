/// Centralized Cloud Firestore Collections & Path Registry for Unbroken.
///
/// Follows the Firestore backend contract defined in `docs/architecture/FIRESTORE_CONTRACT.md`.
/// Eliminates hardcoded raw string literals across repositories and data providers.
abstract final class Collections {
  const Collections._();

  // ── Root Collections ─────────────────────────────────────────────
  /// Top-level root collection for user profile and document settings.
  static const String users = 'users';

  // ── User Subcollections ──────────────────────────────────────────
  /// User habits subcollection: `users/{uid}/habits`
  static const String habits = 'habits';

  /// User habit check-in entries subcollection: `users/{uid}/entries`
  static const String entries = 'entries';

  /// User Today's 3 focus subcollection: `users/{uid}/focus`
  static const String focus = 'focus';

  /// User custom goal horizons subcollection: `users/{uid}/goal_horizons`
  static const String goalHorizons = 'goal_horizons';

  /// User goal items subcollection: `users/{uid}/goal_items`
  static const String goalItems = 'goal_items';

  /// User upcoming tasks & reminders subcollection: `users/{uid}/upcoming_tasks`
  static const String upcomingTasks = 'upcoming_tasks';

  /// User active ("Currently Doing") task subcollection: `users/{uid}/active_task`
  static const String activeTask = 'active_task';

  /// Single document id inside [activeTask].
  static const String activeTaskDocId = 'current';

  /// User settings alias subcollection: `users/{uid}/settings`
  static const String settings = 'settings';

  // ── Support & Diagnostics Collections ────────────────────────────
  /// Application feedback and bug reports collection.
  static const String appFeedback = 'app_feedback';

  /// Public dynamic app configuration collection.
  static const String appPublicConfig = 'app_public_config';

  // ── Canonical Path Builders ──────────────────────────────────────
  /// Canonical Firestore `users` document ID derived from an authenticated user's email.
  /// Trims whitespace/newlines, lowercases, and rejects empty strings, missing `@`,
  /// path separators (`/`), and reserved segment names (`.` / `..`).
  static String? userDocumentId(String? email) {
    if (email == null) return null;
    final raw = email.trim().toLowerCase();
    if (raw.isEmpty ||
        !raw.contains('@') ||
        raw.contains('/') ||
        raw == '.' ||
        raw == '..') {
      return null;
    }
    return raw;
  }

  /// Canonical path to a user document: `users/{userId}`
  static String userDocPath(String uid) => '$users/$uid';

  /// Canonical path to a user's habits collection: `users/{uid}/habits`
  static String habitsCollectionPath(String uid) => '$users/$uid/$habits';

  /// Canonical path to a specific habit document: `users/{uid}/habits/{habitId}`
  static String habitDocPath(String uid, String habitId) =>
      '$users/$uid/$habits/${habitId.toLowerCase()}';

  /// Canonical path to a user's entries collection: `users/{uid}/entries`
  static String entriesCollectionPath(String uid) => '$users/$uid/$entries';

  /// Canonical path to a specific entry document: `users/{uid}/entries/{habitId}_{logicalDayKey}`
  static String entryDocPath(String uid, String habitId, String logicalDayKey) =>
      '$users/$uid/$entries/${habitId.toLowerCase()}_$logicalDayKey';

  /// Canonical path to a user's focus collection: `users/{uid}/focus`
  static String focusCollectionPath(String uid) => '$users/$uid/$focus';

  /// Canonical path to a specific focus document: `users/{uid}/focus/{logicalDayKey}`
  static String focusDocPath(String uid, String logicalDayKey) =>
      '$users/$uid/$focus/$logicalDayKey';

  /// Canonical path to a user's custom goal horizons collection: `users/{uid}/goal_horizons`
  static String goalHorizonsCollectionPath(String uid) =>
      '$users/$uid/$goalHorizons';

  /// Canonical path to a specific custom goal horizon document: `users/{uid}/goal_horizons/{horizonId}`
  static String goalHorizonDocPath(String uid, String horizonId) =>
      '$users/$uid/$goalHorizons/$horizonId';

  /// Canonical path to a user's goal items collection: `users/{uid}/goal_items`
  static String goalItemsCollectionPath(String uid) =>
      '$users/$uid/$goalItems';

  /// Canonical path to a specific goal item document: `users/{uid}/goal_items/{goalId}`
  static String goalItemDocPath(String uid, String goalId) =>
      '$users/$uid/$goalItems/$goalId';

  /// Canonical path to a user's upcoming tasks collection: `users/{uid}/upcoming_tasks`
  static String upcomingTasksCollectionPath(String uid) =>
      '$users/$uid/$upcomingTasks';

  /// Canonical path to a specific upcoming task document: `users/{uid}/upcoming_tasks/{taskId}`
  static String upcomingTaskDocPath(String uid, String taskId) =>
      '$users/$uid/$upcomingTasks/$taskId';

  /// Canonical path to the active task document: `users/{uid}/active_task/current`
  static String activeTaskDocPath(String uid) =>
      '$users/$uid/$activeTask/$activeTaskDocId';
}
