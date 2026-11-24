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

  /// User goal folders subcollection: `users/{uid}/goal_folders`
  static const String goalFolders = 'goal_folders';

  /// User goals subcollection: `users/{uid}/goals`
  static const String goals = 'goals';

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

  /// Canonical path to a user's goal folders collection: `users/{uid}/goal_folders`
  static String goalFoldersCollectionPath(String uid) =>
      '$users/$uid/$goalFolders';

  /// Canonical path to a specific goal folder document: `users/{uid}/goal_folders/{folderId}`
  static String goalFolderDocPath(String uid, String folderId) =>
      '$users/$uid/$goalFolders/$folderId';

  /// Canonical path to a user's goals collection: `users/{uid}/goals`
  static String goalsCollectionPath(String uid) => '$users/$uid/$goals';

  /// Canonical path to a specific goal document: `users/{uid}/goals/{goalId}`
  static String goalDocPath(String uid, String goalId) =>
      '$users/$uid/$goals/$goalId';
}
