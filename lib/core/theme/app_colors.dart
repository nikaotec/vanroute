import 'package:flutter/material.dart';

/// VanRoute App Color Palette
/// Based on the provided design assets with dark mode as default
class AppColors {
  AppColors._();

  // Primary Background Colors
  static const Color backgroundDark = Color(0xFF0F1419);
  static const Color cardDark = Color(0xFF1E2A35);
  static const Color cardLight = Color(0xFF2A3744);

  // Accent Colors
  static const Color accentBlue = Color(0xFF1E90FF);
  static const Color accentBlueDark = Color(0xFF1565C0);
  static const Color accentBlueLight = Color(0xFF42A5F5);

  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8B95A1);
  static const Color textTertiary = Color(0xFF5A6570);

  // Semantic Colors
  static const Color success = Color(0xFF34C759);
  static const Color successDark = Color(0xFF28A745);
  static const Color warning = Color(0xFFFF9500);
  static const Color warningDark = Color(0xFFE68A00);
  static const Color danger = Color(0xFFFF3B30);
  static const Color dangerDark = Color(0xFFDC3545);
  static const Color info = Color(0xFF1E90FF);

  // Map-specific Colors
  static const Color mapRestriction = Color(0xFFFF3B30);
  static const Color mapWarning = Color(0xFFFF9500);
  static const Color mapCamping = Color(0xFF34C759);
  static const Color mapWater = Color(0xFF42A5F5);
  static const Color mapElectric = Color(0xFFFFD700);
  static const Color mapDump = Color(0xFF8B4513);

  // UI Element Colors
  static const Color divider = Color(0xFF2A3744);
  static const Color border = Color(0xFF2A3744);
  static const Color overlay = Color(0x80000000);
  static const Color shimmer = Color(0xFF3A4754);

  // Status Colors
  static const Color online = Color(0xFF34C759);
  static const Color offline = Color(0xFF8B95A1);
}
