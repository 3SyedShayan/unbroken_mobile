import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';

/// Circular Apple-Reminders-style vector icon badge for a Goal horizon.
class GoalHorizonBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final Color? iconColor;

  const GoalHorizonBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 34,
    this.iconColor,
  });

  factory GoalHorizonBadge.forHorizon({
    Key? key,
    required GoalHorizonType type,
    CustomGoalHorizon? customHorizon,
    double size = 34,
  }) {
    switch (type) {
      case GoalHorizonType.weekly:
        return GoalHorizonBadge(
          key: key,
          icon: GoalHorizonStyle.weeklyIcon,
          color: GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex),
          size: size,
        );
      case GoalHorizonType.monthly:
        return GoalHorizonBadge(
          key: key,
          icon: GoalHorizonStyle.monthlyIcon,
          color: GoalHorizonStyle.colorForHex(GoalHorizonStyle.monthlyColorHex),
          size: size,
        );
      case GoalHorizonType.custom:
        return GoalHorizonBadge(
          key: key,
          icon: GoalHorizonStyle.iconFor(customHorizon?.iconKey),
          color: GoalHorizonStyle.colorForHex(customHorizon?.colorHex),
          size: size,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: size * 0.54,
        color: iconColor ?? Colors.white,
      ),
    );
  }
}
