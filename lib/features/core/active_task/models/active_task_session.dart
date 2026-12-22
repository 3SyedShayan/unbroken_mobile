import 'package:freezed_annotation/freezed_annotation.dart';

part 'active_task_session.freezed.dart';
part 'active_task_session.g.dart';

/// How the user should be alerted when a timed active task finishes.
enum TimerCompletionAlert {
  notification,
  alarm;

  String get label => switch (this) {
    TimerCompletionAlert.notification => 'Notification',
    TimerCompletionAlert.alarm => 'Alarm',
  };
}

/// Device-local session representing the single Today task the user is
/// currently working on, along with optional countdown timer configuration.
@freezed
abstract class ActiveTaskSession with _$ActiveTaskSession {
  const ActiveTaskSession._();

  const factory ActiveTaskSession({
    required String taskId,
    required String taskTitle,
    required String dayKey,
    required DateTime startedAt,
    int? durationSeconds,
    DateTime? targetEndAt,
    int? remainingSecondsWhenPaused,
    @Default(false) bool isPaused,
    @Default(TimerCompletionAlert.notification)
    TimerCompletionAlert completionAlert,
    @Default(false) bool hasCompleted,
    @Default('') String startedOnDeviceId,
    @Default('') String startedOnPlatform,
  }) = _ActiveTaskSession;

  factory ActiveTaskSession.fromJson(Map<String, dynamic> json) =>
      _$ActiveTaskSessionFromJson(json);

  /// Whether [deviceId] is the device that started this session. Only the
  /// originating device posts the persistent notification and rings alerts.
  bool isOriginDevice(String deviceId) =>
      deviceId.isNotEmpty && startedOnDeviceId == deviceId;

  /// Whether a countdown timer is attached to this active task.
  bool get isTimed => durationSeconds != null && durationSeconds! > 0;

  /// Remaining countdown duration at [now]. Returns [Duration.zero] for
  /// untimed or finished sessions.
  Duration remainingDuration(DateTime now) {
    if (!isTimed || hasCompleted) return Duration.zero;
    if (isPaused) {
      final secs = (remainingSecondsWhenPaused ?? 0).clamp(0, durationSeconds!);
      return Duration(seconds: secs);
    }
    final end = targetEndAt;
    if (end == null) return Duration.zero;
    final diff = end.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Elapsed time spent on the task at [now].
  Duration elapsedDuration(DateTime now) {
    if (isTimed) {
      final total = Duration(seconds: durationSeconds!);
      final elapsed = total - remainingDuration(now);
      return elapsed.isNegative ? Duration.zero : elapsed;
    }
    final diff = now.difference(startedAt);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// True when a running countdown timer has reached or passed [targetEndAt].
  bool isExpiredAt(DateTime now) {
    if (!isTimed || isPaused || hasCompleted) return false;
    final end = targetEndAt;
    if (end == null) return false;
    return !now.isBefore(end);
  }

  /// Normalized completion progress in `[0.0, 1.0]` for timed sessions.
  double progress(DateTime now) {
    if (!isTimed) return 0.0;
    final totalMs = durationSeconds! * 1000;
    if (totalMs <= 0) return 0.0;
    final remainingMs = remainingDuration(now).inMilliseconds;
    return (1.0 - (remainingMs / totalMs)).clamp(0.0, 1.0);
  }

  /// Formats a countdown duration as `MM:SS` or `H:MM:SS`, rounding partial
  /// seconds up so `00:00` only displays when time has fully elapsed.
  static String formatCountdown(Duration duration) {
    if (duration <= Duration.zero) return '00:00';
    final totalSeconds = (duration.inMilliseconds + 999) ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mm:$ss';
    return '$mm:$ss';
  }

  /// Formats an untimed elapsed duration into a concise label (`45s`, `12m`, `1h 15m`).
  static String formatElapsed(Duration duration) {
    if (duration <= Duration.zero) return '0s';
    final totalSeconds = duration.inSeconds;
    if (totalSeconds < 60) return '${totalSeconds}s';
    final totalMinutes = totalSeconds ~/ 60;
    if (totalMinutes < 60) return '${totalMinutes}m';
    final hours = totalMinutes ~/ 60;
    final remMinutes = totalMinutes % 60;
    if (remMinutes == 0) return '${hours}h';
    return '${hours}h ${remMinutes}m';
  }
}
