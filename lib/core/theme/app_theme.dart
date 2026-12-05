import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/app_config.dart';
import 'app_colors.dart';

/// Material 3 Senior-Friendly Theme for UZHAVAN360.
/// Enforces minimum 18sp readable text and minimum 56dp touch targets.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.notoSansTamilTextTheme().copyWith(
      headlineMedium: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.bold,
        color: AppColors.textDarkGreen,
        height: 1.3,
      ),
      headlineSmall: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: AppColors.textDarkGreen,
        height: 1.3,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.textDarkGreen,
        height: 1.3,
      ),
      titleMedium: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: AppColors.textDarkGrey,
        height: 1.3,
      ),
      bodyLarge: const TextStyle(
        fontSize: AppConfig.minReadableTextSize,
        fontWeight: FontWeight.w500,
        color: AppColors.textDarkGrey,
        height: 1.4,
      ),
      bodyMedium: const TextStyle(
        fontSize: AppConfig.minReadableTextSize,
        fontWeight: FontWeight.normal,
        color: AppColors.textDarkGrey,
        height: 1.4,
      ),
      labelLarge: const TextStyle(
        fontSize: AppConfig.minReadableTextSize,
        fontWeight: FontWeight.bold,
        color: AppColors.textOnPrimary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.backgroundWhite,
      primaryColor: AppColors.primaryGreen,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryGreen,
        primary: AppColors.primaryGreen,
        secondary: AppColors.naturalGreen,
        surface: AppColors.backgroundWhite,
        surfaceContainerLow: AppColors.cardLightGreen,
        error: AppColors.errorRed,
        onPrimary: AppColors.textOnPrimary,
        onSurface: AppColors.textDarkGrey,
      ),
      textTheme: baseTextTheme,
      iconTheme: const IconThemeData(
        color: AppColors.iconGreen,
        size: AppConfig.minLargeIconSize,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundWhite,
        foregroundColor: AppColors.textDarkGreen,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 64,
        iconTheme: IconThemeData(
          color: AppColors.iconGreen,
          size: AppConfig.minLargeIconSize,
        ),
        titleTextStyle: TextStyle(
          color: AppColors.textDarkGreen,
          fontSize: 21,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: AppColors.textOnPrimary,
          minimumSize: const Size(double.infinity, AppConfig.minTouchTargetSize),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: AppConfig.minReadableTextSize,
            fontWeight: FontWeight.bold,
          ),
          elevation: 2,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryGreen,
          backgroundColor: AppColors.backgroundWhite,
          minimumSize: const Size(double.infinity, AppConfig.minTouchTargetSize),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.primaryGreen, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: AppConfig.minReadableTextSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppConfig.minTouchTargetSize,
            AppConfig.minTouchTargetSize,
          ),
          foregroundColor: AppColors.iconGreen,
          iconSize: AppConfig.minLargeIconSize,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardLightGreen,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1.5),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        hintStyle: const TextStyle(
          color: AppColors.textSecondaryGrey,
          fontSize: AppConfig.minReadableTextSize,
        ),
        labelStyle: const TextStyle(
          color: AppColors.textDarkGreen,
          fontSize: AppConfig.minReadableTextSize,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderGreen, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderGreen, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.errorRed, width: 2),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.backgroundWhite,
        selectedItemColor: AppColors.primaryGreen,
        unselectedItemColor: AppColors.textSecondaryGrey,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        unselectedLabelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        elevation: 8,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.textOnPrimary,
        shape: CircleBorder(),
      ),
    );
  }
}
