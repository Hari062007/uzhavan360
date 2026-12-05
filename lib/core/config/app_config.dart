import 'dart:ui';

/// Core application constants and accessibility configuration for UZHAVAN360.
class AppConfig {
  static const String appName = 'UZHAVAN360';
  static const String appNameTamil = 'உழவன்360';
  static const String appVersion = '1.0.0';

  /// Default localization and country configuration
  static const String defaultLanguageCode = 'ta';
  static const String defaultCountryCode = '+91';
  static const String defaultCountryName = 'India';
  static const String defaultStateName = 'Tamil Nadu';

  /// Senior-friendly accessibility minimums (Section 3 Design System)
  static const double minTouchTargetSize = 56.0;
  static const double minReadableTextSize = 18.0;
  static const double minLargeIconSize = 28.0;
  static const int maxPrimaryDashboardCards = 4;

  static const Locale defaultLocale = Locale('ta', 'IN');
}
