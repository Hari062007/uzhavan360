import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'supported_languages.dart';

class AppLocalizations {
  final Locale locale;
  late Map<String, String> _localizedStrings;

  static final Map<String, Map<String, String>> _cache = {};

  AppLocalizations(this.locale) {
    final cached = _cache[locale.languageCode];
    if (cached != null) {
      _localizedStrings = cached;
    }
  }

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  Future<bool> load() async {
    final code = locale.languageCode;
    final cached = _cache[code];
    if (cached != null) {
      _localizedStrings = cached;
      return true;
    }

    String jsonString;
    try {
      jsonString = await rootBundle.loadString('assets/translations/$code.json');
    } catch (_) {
      jsonString = await rootBundle.loadString('assets/translations/ta.json');
    }

    final Map<String, dynamic> jsonMap = json.decode(jsonString);
    _localizedStrings =
        jsonMap.map((key, value) => MapEntry(key, value.toString()));
    _cache[code] = _localizedStrings;
    return true;
  }

  String translate(String key, {Map<String, String>? params}) {
    String value = _localizedStrings[key] ?? key;
    if (params != null) {
      params.forEach((paramKey, paramValue) {
        value = value.replaceAll('{$paramKey}', paramValue);
      });
    }
    return value;
  }

  String tr(String key) => translate(key);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return SupportedLanguages.all
        .any((lang) => lang.code == locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    final localizations = AppLocalizations(locale);
    if (AppLocalizations._cache.containsKey(locale.languageCode)) {
      return SynchronousFuture<AppLocalizations>(localizations);
    }
    return localizations.load().then((_) => localizations);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension LocalizationExtension on BuildContext {
  String tr(String key, {Map<String, String>? params}) {
    return AppLocalizations.of(this)?.translate(key, params: params) ?? key;
  }
}
