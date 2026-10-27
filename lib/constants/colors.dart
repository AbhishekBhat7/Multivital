import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF009688);
  static const MaterialColor primarySwatch = Colors.teal;
  static const Color primaryLight = Color(0xFFB2DFDB);
  static const Color primaryDark = Color(0xFF00796B);

  // Scaffold
  static const Color scaffoldBackground = Color(0xFFF5F7FA);

  // Status
  static const Color connectedBg = Color(0xFFE8F5E9);
  static const Color connectedIcon = Color(0xFF4CAF50);
  static const Color disconnectedBg = Color(0xFFFFEBEE);
  static const Color disconnectedIcon = Color(0xFFF44336);

  // Controls (Pause, Record)
  static const Color recordRed = Color(0xFFE53935);
  static const Color recordBg = Color(0xFFFFEBEE);
  static const Color pausedAmber = Color(0xFFF57C00);
  static const Color pausedBg = Color(0xFFFFF3E0);

  // Chart
  static const Color chartLine = Color(0xFF009688);
  static const Color chartFill = Color(0x26009688); // 15% opacity teal
  static Color chartGrid = const Color(0xFF009688).withOpacity(0.15);
  static Color chartBorder = const Color(0xFF009688).withOpacity(0.25);

  // Vital tiles
  static const Color vitalTileColor = Color(0xFF009688);
  static const Color extraTileColor = Color(0xFF673AB7);

  // Vital tile backgrounds
  static Color vitalTileBg = const Color(0xFF009688).withOpacity(0.08);
  static Color vitalTileBorder = const Color(0xFF009688).withOpacity(0.3);
  static Color extraTileBg = const Color(0xFF673AB7).withOpacity(0.08);
  static Color extraTileBorder = const Color(0xFF673AB7).withOpacity(0.3);

  // Text
  static const Color textPrimary = Color(0xDD000000); // 87%
  static const Color textSecondary = Color(0x8A000000); // 54%
  static const Color textHint = Color(0x61000000); // 38%

  // Profile
  static const Color profileHeader = Color(0xFF009688);
  static const Color profileAvatarBg = Color(0xFFE0F2F1);
  static const Color profileAvatarIcon = Color(0xFF00796B);

  // Input
  static const Color inputFill = Color(0xFFF5F5F5);
  static Color inputBorder = Colors.grey.shade300;

  // Splash
  static const Color splashBackground = Color(0xFF009688);
  static const Color splashText = Colors.white;

  // Bottom nav
  static const Color navSelected = Color(0xFF009688);
  static const Color navUnselected = Color(0xFF9E9E9E);

  // Misc
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color divider = Color(0xFFE0E0E0);
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
}
