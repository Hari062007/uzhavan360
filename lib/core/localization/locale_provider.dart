import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/database/local_storage_service.dart';
import 'supported_languages.dart';

class LocaleNotifier extends StateNotifier<Locale> {
  final LocalStorageService _storage;

  LocaleNotifier(this._storage)
      : super(SupportedLanguages.fromCode(_storage.getLanguageCode()).locale);

  Future<void> setLanguage(String languageCode) async {
    final lang = SupportedLanguages.fromCode(languageCode);
    await _storage.setLanguageCode(lang.code);
    state = lang.locale;
  }
}

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService.instance;
});

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return LocaleNotifier(storage);
});
