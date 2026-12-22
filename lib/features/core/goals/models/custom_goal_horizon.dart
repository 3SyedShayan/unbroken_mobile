import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';

part 'custom_goal_horizon.freezed.dart';
part 'custom_goal_horizon.g.dart';

@freezed
abstract class CustomGoalHorizon with _$CustomGoalHorizon {
  const CustomGoalHorizon._();

  const factory CustomGoalHorizon({
    required String id,
    required String name,
    required String startDateKey,
    required String endDateKey,
    @Default(GoalHorizonStyle.defaultCustomIconKey) String iconKey,
    @Default(GoalHorizonStyle.defaultCustomColorHex) String colorHex,
    @Default(0) int sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _CustomGoalHorizon;

  factory CustomGoalHorizon.fromJson(Map<String, dynamic> json) =>
      _$CustomGoalHorizonFromJson(json);
}
