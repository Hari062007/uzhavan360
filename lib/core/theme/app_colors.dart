import 'package:flutter/material.dart';

/// Strict Design System Color Palette for UZHAVAN360 (Section 3).
/// Primary: Natural Green | Background: White | Cards: Light Green
/// Icons: Green | Text: Dark Green / Dark Grey
class AppColors {
  AppColors._();

  // Primary Natural Green Palette
  static const Color primaryGreen = Color(0xFF1B5E20);
  static const Color naturalGreen = Color(0xFF2E7D32);
  static const Color primaryGreenDark = Color(0xFF0D3B12);

  // Backgrounds & Card Surfaces
  static const Color backgroundWhite = Color(0xFFFFFFFF);
  static const Color cardLightGreen = Color(0xFFE8F5E9);
  static const Color cardLightGreenAlt = Color(0xFFF1F8E9);
  static const Color inputSurface = Color(0xFFF7FBF7);
  static const Color borderGreen = Color(0xFFA5D6A7);
  static const Color borderSubtle = Color(0xFFC8E6C9);

  // Icons
  static const Color iconGreen = Color(0xFF1B5E20);
  static const Color iconLightGreen = Color(0xFF388E3C);

  // High-Contrast Text Colors
  static const Color textDarkGreen = Color(0xFF103A14);
  static const Color textDarkGrey = Color(0xFF263238);
  static const Color textSecondaryGrey = Color(0xFF455A64);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Functional Status Colors
  static const Color successGreen = Color(0xFF2E7D32);
  static const Color warningAmber = Color(0xFFE65100);
  static const Color errorRed = Color(0xFFC62828);
  static const Color infoBlue = Color(0xFF1565C0);

  // Status Surface Tints
  static const Color warningBg = Color(0xFFFFF3E0);
  static const Color errorBg = Color(0xFFFFEBEE);
}
