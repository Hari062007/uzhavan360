import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/app_config.dart';

/// Local persistence layer using Hive + SharedPreferences.
/// Contains ZERO hardcoded business data or location defaults.
class LocalStorageService {
  LocalStorageService._();

  static final LocalStorageService instance = LocalStorageService._();

  static const String _cacheBoxName = 'uzhavan360_cache';
  static const String _keyLanguage = 'preferred_language';
  static const String _keyVoiceEnabled = 'voice_assistant_enabled';
  static const String _keyActiveRole = 'active_role';

  SharedPreferences? _prefs;
  Box<dynamic>? _cacheBox;

  Future<void> init({bool initializeHive = true}) async {
    _prefs = await SharedPreferences.getInstance();
    if (initializeHive) {
      try {
        await Hive.initFlutter();
        if (!Hive.isBoxOpen(_cacheBoxName)) {
          _cacheBox = await Hive.openBox<dynamic>(_cacheBoxName);
        } else {
          _cacheBox = Hive.box<dynamic>(_cacheBoxName);
        }
      } catch (_) {
        // Fallback safely in headless test environments where path_provider is absent.
      }
    }
  }

  String getLanguageCode() {
    return _prefs?.getString(_keyLanguage) ?? AppConfig.defaultLanguageCode;
  }

  Future<void> setLanguageCode(String code) async {
    await _prefs?.setString(_keyLanguage, code);
  }

  bool isVoiceAssistantEnabled() {
    return _prefs?.getBool(_keyVoiceEnabled) ?? true;
  }

  Future<void> setVoiceAssistantEnabled(bool enabled) async {
    await _prefs?.setBool(_keyVoiceEnabled, enabled);
  }

  String? getActiveRoleCode() {
    return _prefs?.getString(_keyActiveRole);
  }

  Future<void> setActiveRoleCode(String roleCode) async {
    await _prefs?.setString(_keyActiveRole, roleCode);
  }

  Future<void> putCache(String key, dynamic value) async {
    if (_cacheBox != null && _cacheBox!.isOpen) {
      await _cacheBox!.put(key, value);
    }
  }

  dynamic getCache(String key) {
    if (_cacheBox != null && _cacheBox!.isOpen) {
      return _cacheBox!.get(key);
    }
    return null;
  }

  Future<void> clearUserSession() async {
    await _prefs?.remove(_keyActiveRole);
    if (_cacheBox != null && _cacheBox!.isOpen) {
      await _cacheBox!.clear();
    }
  }
}
