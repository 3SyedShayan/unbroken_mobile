import 'package:freezed_annotation/freezed_annotation.dart';

part 'upcoming_task.freezed.dart';
part 'upcoming_task.g.dart';

@freezed
abstract class UpcomingTask with _$UpcomingTask {
  const UpcomingTask._();

  const factory UpcomingTask({
    required String id,
    required String title,
    String? notes,
    String? scheduledDateKey,
    int? scheduledStartMinutes,
    DateTime? reminderAt,
    int? estimatedMinutes,
    String? category,
    String? rolledFromDayKey,
    String? sourceGoalId,
    @Default(false) bool isCompleted,
    DateTime? completedAt,
    String? pushedToDayKey,
    @Default(0) int sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _UpcomingTask;

  factory UpcomingTask.fromJson(Map<String, dynamic> json) =>
      _$UpcomingTaskFromJson(json);

  bool get isOldTask =>
      rolledFromDayKey != null && rolledFromDayKey!.trim().isNotEmpty;
}
