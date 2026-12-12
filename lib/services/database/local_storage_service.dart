import 'dart:convert';
import 'dart:typed_data';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/app_config.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/user_role.dart';

/// Local persistence layer using Hive + SharedPreferences.
/// Contains ZERO hardcoded business data or location defaults.
class LocalStorageService {
  LocalStorageService._();

  static final LocalStorageService instance = LocalStorageService._();

  static const String _cacheBoxName = 'uzhavan360_cache';
  static const String _keyLanguage = 'preferred_language';
  static const String _keyHasChosenLang = 'has_chosen_language';
  static const String _keyVoiceEnabled = 'voice_assistant_enabled';
  static const String _keyActiveRole = 'active_role';
  static const String _keyEnabledRoles = 'enabled_roles';
  static const String _keyProfileComplete = 'is_profile_complete';
  static const String _keyUserId = 'user_id';
  static const String _keyFullName = 'user_full_name';
  static const String _keyPhoneNumber = 'user_phone_number';
  static const String _keyEmail = 'user_email';
  static const String _keyAvatarUrl = 'user_avatar_url';
  static const String _keyAvatarBase64 = 'user_avatar_base64';
  static const String _keyAge = 'user_age';
  static const String _keyCountry = 'user_country';
  static const String _keyState = 'user_state';
  static const String _keyDistrict = 'user_district';
  static const String _keyTaluk = 'user_taluk';
  static const String _keyPanchayat = 'user_panchayat';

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

  bool hasChosenLanguage() => _prefs?.getBool(_keyHasChosenLang) ?? false;
  Future<void> setHasChosenLanguage(bool chosen) async {
    await _prefs?.setBool(_keyHasChosenLang, chosen);
  }

  bool isVoiceAssistantEnabled() {
    return _prefs?.getBool(_keyVoiceEnabled) ?? true;
  }

  Future<void> setVoiceAssistantEnabled(bool enabled) async {
    await _prefs?.setBool(_keyVoiceEnabled, enabled);
  }

  String? getActiveRoleCode() => _prefs?.getString(_keyActiveRole);
  Future<void> setActiveRoleCode(String roleCode) async {
    await _prefs?.setString(_keyActiveRole, roleCode);
  }

  List<String> getEnabledRoleCodes() =>
      _prefs?.getStringList(_keyEnabledRoles) ?? const [];
  Future<void> setEnabledRoleCodes(List<String> codes) async {
    await _prefs?.setStringList(_keyEnabledRoles, codes);
  }

  bool isProfileComplete() => _prefs?.getBool(_keyProfileComplete) ?? false;
  Future<void> setProfileComplete(bool complete) async {
    await _prefs?.setBool(_keyProfileComplete, complete);
  }

  String? getUserId() => _prefs?.getString(_keyUserId);
  Future<void> setUserId(String id) async {
    await _prefs?.setString(_keyUserId, id);
  }

  String? getFullName() => _prefs?.getString(_keyFullName);
  Future<void> setFullName(String name) async {
    await _prefs?.setString(_keyFullName, name);
  }

  String? getPhoneNumber() => _prefs?.getString(_keyPhoneNumber);
  Future<void> setPhoneNumber(String phone) async {
    await _prefs?.setString(_keyPhoneNumber, phone);
  }

  String? getEmail() => _prefs?.getString(_keyEmail);
  Future<void> setEmail(String email) async {
    await _prefs?.setString(_keyEmail, email);
  }

  String? getAvatarUrl() => _prefs?.getString(_keyAvatarUrl);
  Future<void> setAvatarUrl(String? url) async {
    if (url == null || url.isEmpty) {
      await _prefs?.remove(_keyAvatarUrl);
    } else {
      await _prefs?.setString(_keyAvatarUrl, url);
    }
  }

  Uint8List? getLocalAvatarBytes() {
    final b64 = _prefs?.getString(_keyAvatarBase64);
    if (b64 == null || b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  Future<void> setLocalAvatarBytes(Uint8List? bytes) async {
    if (bytes == null || bytes.isEmpty) {
      await _prefs?.remove(_keyAvatarBase64);
    } else {
      await _prefs?.setString(_keyAvatarBase64, base64Encode(bytes));
    }
  }

  int? getAge() => _prefs?.getInt(_keyAge);
  Future<void> setAge(int age) async {
    await _prefs?.setInt(_keyAge, age);
  }

  String getCountry() => _prefs?.getString(_keyCountry) ?? '';
  String getState() => _prefs?.getString(_keyState) ?? '';
  String getDistrict() => _prefs?.getString(_keyDistrict) ?? '';
  String getTaluk() => _prefs?.getString(_keyTaluk) ?? '';
  String getPanchayat() => _prefs?.getString(_keyPanchayat) ?? '';

  Future<void> setUserLocation({
    required String country,
    required String state,
    required String district,
    required String taluk,
    required String panchayat,
  }) async {
    await _prefs?.setString(_keyCountry, country);
    await _prefs?.setString(_keyState, state);
    await _prefs?.setString(_keyDistrict, district);
    await _prefs?.setString(_keyTaluk, taluk);
    await _prefs?.setString(_keyPanchayat, panchayat);
  }

  /// Restores cached user profile when returning offline so session opens cleanly.
  AppUser? getCachedUser(String userId) {
    final name = getFullName() ?? '';
    if (name.trim().isEmpty) return null;
    final roleCodes = getEnabledRoleCodes();
    final roles = roleCodes.map(UserRole.fromCode).toList();
    final savedActive = getActiveRoleCode();
    final activeRole = savedActive != null
        ? UserRole.fromCode(savedActive)
        : (roles.isNotEmpty ? roles.first : UserRole.worker);

    return AppUser(
      id: userId,
      fullName: name,
      age: getAge(),
      phoneNumber: getPhoneNumber(),
      email: getEmail(),
      avatarUrl: getAvatarUrl(),
      country: getCountry(),
      state: getState(),
      district: getDistrict(),
      taluk: getTaluk(),
      panchayat: getPanchayat(),
      preferredLanguage: getLanguageCode(),
      roles: roles,
      activeRole: activeRole,
    );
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
    await _prefs?.remove(_keyEnabledRoles);
    await _prefs?.remove(_keyProfileComplete);
    await _prefs?.remove(_keyUserId);
    await _prefs?.remove(_keyFullName);
    await _prefs?.remove(_keyPhoneNumber);
    await _prefs?.remove(_keyEmail);
    await _prefs?.remove(_keyAvatarUrl);
    await _prefs?.remove(_keyAvatarBase64);
    await _prefs?.remove(_keyAge);
    await _prefs?.remove(_keyDistrict);
    await _prefs?.remove(_keyTaluk);
    await _prefs?.remove(_keyPanchayat);
    if (_cacheBox != null && _cacheBox!.isOpen) {
      await _cacheBox!.clear();
    }
  }
}
