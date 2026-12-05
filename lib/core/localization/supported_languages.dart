import 'package:flutter/material.dart';

/// Supported language metadata for UZHAVAN360 (Section 4).
/// Tamil is the default language.
class SupportedLanguage {
  final String code;
  final String countryCode;
  final String nativeName;
  final String englishName;
  final String ttsLocale;

  const SupportedLanguage({
    required this.code,
    required this.countryCode,
    required this.nativeName,
    required this.englishName,
    required this.ttsLocale,
  });

  Locale get locale => Locale(code, countryCode);
}

class SupportedLanguages {
  SupportedLanguages._();

  static const List<SupportedLanguage> all = [
    SupportedLanguage(
      code: 'ta',
      countryCode: 'IN',
      nativeName: 'தமிழ்',
      englishName: 'Tamil (Default)',
      ttsLocale: 'ta-IN',
    ),
    SupportedLanguage(
      code: 'en',
      countryCode: 'IN',
      nativeName: 'English',
      englishName: 'English',
      ttsLocale: 'en-IN',
    ),
    SupportedLanguage(
      code: 'te',
      countryCode: 'IN',
      nativeName: 'తెలుగు',
      englishName: 'Telugu',
      ttsLocale: 'te-IN',
    ),
    SupportedLanguage(
      code: 'kn',
      countryCode: 'IN',
      nativeName: 'ಕನ್ನಡ',
      englishName: 'Kannada',
      ttsLocale: 'kn-IN',
    ),
    SupportedLanguage(
      code: 'ml',
      countryCode: 'IN',
      nativeName: 'മലയാളം',
      englishName: 'Malayalam',
      ttsLocale: 'ml-IN',
    ),
    SupportedLanguage(
      code: 'hi',
      countryCode: 'IN',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
      ttsLocale: 'hi-IN',
    ),
  ];

  static const List<Locale> supportedLocales = [
    Locale('ta', 'IN'),
    Locale('ta'),
    Locale('en', 'IN'),
    Locale('en'),
    Locale('te', 'IN'),
    Locale('te'),
    Locale('kn', 'IN'),
    Locale('kn'),
    Locale('ml', 'IN'),
    Locale('ml'),
    Locale('hi', 'IN'),
    Locale('hi'),
  ];

  static SupportedLanguage fromCode(String code) {
    return all.firstWhere(
      (lang) => lang.code == code,
      orElse: () => all.first,
    );
  }
}
