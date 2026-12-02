import 'package:flutter/material.dart';
import 'yeroo_design_system.dart';

/// Backward-compatible alias mapping legacy SimboTheme tokens
/// onto the official Yeroo Solutions brand identity (#101820, #FEE715, #FFFFFF).
class SimboTheme {
  static const Color primaryOrange = YerooColors.vividYellow;
  static const Color primaryGold = YerooColors.vividYellow;
  static const Color backgroundDark = YerooColors.richBlack;
  static const Color surfaceDark = YerooColors.darkSurface;
  static const Color surfaceElevated = YerooColors.darkElevated;
  static const Color textPrimary = YerooColors.white;
  static const Color textSecondary = YerooColors.mutedOnDark;
  static const Color textMuted = YerooColors.mutedOnDark;
  static const Color successGreen = YerooColors.vividYellow;
  static const Color accentGreen = YerooColors.vividYellow;
  static const Color errorRed = YerooColors.darkElevated;
  static const Color secondaryCharcoal = YerooColors.darkSurface;
  static const Color surfaceWhite = YerooColors.darkSurface;
  static const Color textDark = YerooColors.white;
  static const Color backgroundLight = YerooColors.richBlack;

  static ThemeData get darkTheme => YerooTheme.darkTheme;
  static ThemeData get lightTheme => YerooTheme.darkTheme;
}
