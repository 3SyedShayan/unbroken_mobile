import 'package:equatable/equatable.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';

/// Time-horizon classification for a [Goal].
enum GoalHorizonType {
  weekly,
  monthly,
  custom;

  String get label {
    switch (this) {
      case GoalHorizonType.weekly:
        return 'Weekly';
      case GoalHorizonType.monthly:
        return 'Monthly';
      case GoalHorizonType.custom:
        return 'Custom';
    }
  }

  String get displayTitle {
    switch (this) {
      case GoalHorizonType.weekly:
        return 'This Week';
      case GoalHorizonType.monthly:
        return 'This Month';
      case GoalHorizonType.custom:
        return 'Custom';
    }
  }
}

/// Identifies a specific horizon target (built-in Weekly/Monthly or a user Custom horizon).
class GoalHorizonRef extends Equatable {
  final GoalHorizonType type;
  final String? customHorizonId;

  const GoalHorizonRef._({
    required this.type,
    this.customHorizonId,
  });

  const GoalHorizonRef.weekly() : this._(type: GoalHorizonType.weekly);

  const GoalHorizonRef.monthly() : this._(type: GoalHorizonType.monthly);

  const GoalHorizonRef.custom(String customHorizonId)
      : this._(
          type: GoalHorizonType.custom,
          customHorizonId: customHorizonId,
        );

  factory GoalHorizonRef.fromGoal(Goal goal) {
    if (goal.horizon == GoalHorizonType.custom &&
        goal.customHorizonId != null &&
        goal.customHorizonId!.trim().isNotEmpty) {
      return GoalHorizonRef.custom(goal.customHorizonId!.trim());
    }
    if (goal.horizon == GoalHorizonType.monthly) {
      return const GoalHorizonRef.monthly();
    }
    return const GoalHorizonRef.weekly();
  }

  bool matchesGoal(Goal goal) {
    if (type != goal.horizon) return false;
    if (type == GoalHorizonType.custom) {
      return goal.customHorizonId == customHorizonId;
    }
    return true;
  }

  @override
  List<Object?> get props => [type, customHorizonId];
}
