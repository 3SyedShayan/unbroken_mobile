import 'package:flutter/material.dart';
import 'package:unbroken_mobile/configs/configs.dart';

/// Visual styling catalog (circular vector icon + color) for built-in and custom Goal horizons.
abstract final class GoalHorizonStyle {
  const GoalHorizonStyle._();

  static const IconData weeklyIcon = Icons.bolt_rounded;
  static const String weeklyColorHex = '#E2603A';

  static const IconData monthlyIcon = Icons.calendar_month_rounded;
  static const String monthlyColorHex = '#3E7BC4';

  static const String defaultCustomIconKey = 'flag';
  static const String defaultCustomColorHex = '#5E5CE6';

  static const List<String> colorPalette = [
    '#5E5CE6', // Indigo
    '#3E7BC4', // Cobalt Blue
    '#2FA39A', // Teal
    '#4FA96A', // Emerald Green
    '#E0A32E', // Flame Amber
    '#E2603A', // Flame Orange
    '#E15B64', // Rose
    '#8B5C8F', // Violet Plum
    '#38BDF8', // Sky Blue
    '#EAB308', // Gold
  ];

  static const Map<String, IconData> icons = {
    'flag': Icons.flag_rounded,
    'rocket': Icons.rocket_launch_rounded,
    'code': Icons.code_rounded,
    'lightbulb': Icons.lightbulb_rounded,
    'sun': Icons.wb_sunny_rounded,
    'gamepad': Icons.sports_esports_rounded,
    'school': Icons.school_rounded,
    'fitness': Icons.fitness_center_rounded,
    'book': Icons.menu_book_rounded,
    'work': Icons.work_rounded,
    'star': Icons.star_rounded,
    'heart': Icons.favorite_rounded,
    'palette': Icons.palette_rounded,
    'music': Icons.music_note_rounded,
    'wallet': Icons.account_balance_wallet_rounded,
    'globe': Icons.public_rounded,
  };

  static List<String> get iconKeys => icons.keys.toList(growable: false);

  static IconData iconFor(String? key) {
    if (key == null || key.isEmpty) return Icons.flag_rounded;
    return icons[key] ?? Icons.flag_rounded;
  }

  static Color colorForHex(String? hex) {
    if (hex == null || hex.isEmpty) {
      return HabitPalette.parse(defaultCustomColorHex);
    }
    return HabitPalette.parse(hex);
  }
}
