abstract final class TaskEstimate {
  static const int minMinutes = 1;
  static const int maxMinutes = 1440;

  static const List<int> quickPresets = [
    5,
    10,
    15,
    30,
    45,
    60,
    90,
    120,
    180,
  ];

  static int? sanitize(int? raw) {
    if (raw == null || raw < minMinutes) return null;
    if (raw > maxMinutes) return maxMinutes;
    return raw;
  }

  static int? parseDynamic(dynamic raw) {
    if (raw is int) return sanitize(raw);
    if (raw is num) return sanitize(raw.toInt());
    return null;
  }

  /// Formats a positive duration in minutes into a compact label:
  /// e.g. 15 -> "15m", 60 -> "1h", 90 -> "1h 30m".
  static String format(int minutes) {
    final safe = minutes.clamp(minMinutes, maxMinutes);
    if (safe < 60) return '${safe}m';
    final hours = safe ~/ 60;
    final rem = safe % 60;
    if (rem == 0) return '${hours}h';
    return '${hours}h ${rem}m';
  }

  /// Formats any non-negative cumulative duration in minutes without a 24h cap:
  /// e.g. 0 -> "0m", 45 -> "45m", 120 -> "2h", 150 -> "2h 30m".
  static String formatTotal(int minutes) {
    final safe = minutes < 0 ? 0 : minutes;
    if (safe < 60) return '${safe}m';
    final hours = safe ~/ 60;
    final rem = safe % 60;
    if (rem == 0) return '${hours}h';
    return '${hours}h ${rem}m';
  }
}
