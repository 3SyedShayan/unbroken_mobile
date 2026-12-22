import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';

part 'goal.freezed.dart';
part 'goal.g.dart';

@freezed
abstract class Goal with _$Goal {
  const Goal._();

  const factory Goal({
    required String id,
    required String title,
    @Default(GoalHorizonType.weekly) GoalHorizonType horizon,
    String? customHorizonId,
    String? category,
    String? notes,
    String? targetDateKey,
    @Default(false) bool isCompleted,
    DateTime? completedAt,
    @Default(0) int sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Goal;

  factory Goal.fromJson(Map<String, dynamic> json) => _$GoalFromJson(json);
}
