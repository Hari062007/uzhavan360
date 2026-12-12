import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/config/supabase_config.dart';
import '../../core/utils/validators.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/user_role.dart';
import '../../services/backend/backend_service.dart';
import '../../services/connectivity/connectivity_service.dart';
import '../../services/database/local_storage_service.dart';

class AuthOutcome {
  final bool success;
  final String? messageKey;
  final String? technicalDetail;
  final AppUser? user;

  const AuthOutcome({
    required this.success,
    this.messageKey,
    this.technicalDetail,
    this.user,
  });
}

/// Abstract authentication gateway allowing backend independence and clean testing.
abstract class AuthGateway {
  bool get isReady;
  String? get currentUserId;
  String? get currentUserEmail;

  Future<bool> checkServerReachable();
  Future<bool> isGoogleProviderEnabled();
  Future<void> signInWithGoogleOAuth();
  Future<Map<String, dynamic>?> fetchUserRow(String userId);
  Future<List<UserRole>> fetchUserRoles(String userId);
  Future<void> saveUserRoles(String userId, List<UserRole> roles);
  Future<Map<String, dynamic>> upsertUserRow(Map<String, dynamic> data);
  Future<String?> uploadAvatarBytes(String userId, Uint8List bytes);
  Future<void> signOut();
}

/// Production Supabase authentication gateway using Google OAuth only.
class SupabaseAuthGateway implements AuthGateway {
  final BackendService _backend;

  SupabaseAuthGateway(this._backend);

  @override
  bool get isReady => _backend.isConfigured && _backend.isInitialized;

  @override
  String? get currentUserId => _backend.currentUserId;

  @override
  String? get currentUserEmail => _backend.currentUserEmail;

  @override
  Future<bool> checkServerReachable() => _backend.checkServerReachable();

  @override
  Future<bool> isGoogleProviderEnabled() async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('${SupabaseConfig.supabaseUrl}/auth/v1/settings');
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
      req.headers.set('apikey', SupabaseConfig.supabaseAnonKey);
      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return true;
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final external = decoded['external'] as Map<String, dynamic>?;
      if (external == null) return true;
      return external['google'] == true;
    } catch (_) {
      return true;
    } finally {
      client.close();
    }
  }

  @override
  Future<void> signInWithGoogleOAuth() async {
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'com.uzhavan360.uzhavan360://login-callback',
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  @override
  Future<Map<String, dynamic>?> fetchUserRow(String userId) {
    return _backend.fetchSingle('users', column: 'id', value: userId);
  }

  @override
  Future<List<UserRole>> fetchUserRoles(String userId) async {
    final rows = await _backend.fetchTable(
      'user_roles',
      equalsFilters: {'user_id': userId, 'is_active': true},
    );
    return rows
        .map((r) => UserRole.fromCode((r['role'] as String?) ?? 'worker'))
        .toList();
  }

  @override
  Future<void> saveUserRoles(String userId, List<UserRole> roles) async {
    final activeCodes = roles.map((r) => r.code).toSet();
    for (final role in UserRole.values) {
      await Supabase.instance.client.from('user_roles').upsert(
        {
          'user_id': userId,
          'role': role.code,
          'is_active': activeCodes.contains(role.code),
        },
        onConflict: 'user_id,role',
      );
    }
  }

  @override
  Future<Map<String, dynamic>> upsertUserRow(Map<String, dynamic> data) async {
    final response = await Supabase.instance.client
        .from('users')
        .upsert(data)
        .select()
        .single();
    return response;
  }

  @override
  Future<String?> uploadAvatarBytes(String userId, Uint8List bytes) async {
    final path = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return _backend.uploadFile(
      bucket: 'avatars',
      path: path,
      bytes: bytes,
      contentType: 'image/jpeg',
    );
  }

  @override
  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
  }
}

/// Phase 2+ Simple Google Sign-In, Auto-Login Session, Avatar Upload & Profile Repository.
class AuthRepository {
  final AuthGateway _gateway;
  final LocalStorageService _storage;

  AuthRepository(
    BackendService backend, {
    AuthGateway? gateway,
    LocalStorageService? storage,
  })  : _gateway = gateway ?? SupabaseAuthGateway(backend),
        _storage = storage ?? LocalStorageService.instance;

  bool get isBackendReady => _gateway.isReady;
  String? get currentUserId => _gateway.currentUserId ?? _storage.getUserId();
  String? get currentUserEmail => _gateway.currentUserEmail ?? _storage.getEmail();

  Future<AuthOutcome?> _preFlightCheck() async {
    final hasInternet = await ConnectivityService.hasInternet();
    if (!hasInternet) {
      return const AuthOutcome(
        success: false,
        messageKey: 'network_error',
      );
    }
    if (!SupabaseConfig.isConfigured || !_gateway.isReady) {
      return const AuthOutcome(
        success: false,
        messageKey: 'backend_not_configured',
      );
    }
    final reachable = await _gateway.checkServerReachable();
    if (!reachable) {
      return AuthOutcome(
        success: false,
        messageKey: 'supabase_unreachable',
        technicalDetail:
            'Cannot reach ${Uri.tryParse(SupabaseConfig.supabaseUrl)?.host ?? SupabaseConfig.supabaseUrl}',
      );
    }
    return null;
  }

  AuthOutcome _mapError(Object e, {String fallbackKey = 'error_title'}) {
    if (e is SocketException) {
      return AuthOutcome(
        success: false,
        messageKey: 'supabase_unreachable',
        technicalDetail: e.message,
      );
    }
    if (e is AuthException) {
      if (e.message.toLowerCase().contains('provider is not enabled')) {
        return AuthOutcome(
          success: false,
          messageKey: 'google_provider_disabled',
          technicalDetail: e.message,
        );
      }
      return AuthOutcome(
        success: false,
        messageKey: fallbackKey,
        technicalDetail: e.message,
      );
    }
    return AuthOutcome(
      success: false,
      messageKey: fallbackKey,
      technicalDetail: e.toString(),
    );
  }

  Future<AuthOutcome> signInWithGoogle() async {
    final failure = await _preFlightCheck();
    if (failure != null) return failure;

    final googleEnabled = await _gateway.isGoogleProviderEnabled();
    if (!googleEnabled) {
      return const AuthOutcome(
        success: false,
        messageKey: 'google_provider_disabled',
        technicalDetail:
            'Supabase Dashboard -> Authentication -> Providers -> Google -> Enable + Redirect URL: com.uzhavan360.uzhavan360://login-callback',
      );
    }

    try {
      await _gateway.signInWithGoogleOAuth();
      return const AuthOutcome(success: true);
    } catch (e) {
      return _mapError(e, fallbackKey: 'google_signin_failed');
    }
  }

  Future<AppUser?> loadCurrentProfile() async {
    final uid = _gateway.currentUserId;
    if (uid == null) return null;

    await _storage.setUserId(uid);

    try {
      final row = await _gateway.fetchUserRow(uid);
      if (row == null) return null;
      final roles = await _gateway.fetchUserRoles(uid);
      final user = AppUser.fromJson(row, roles: roles);
      await _storage.setFullName(user.fullName);
      if (user.age != null) await _storage.setAge(user.age!);
      if (user.phoneNumber != null) {
        await _storage.setPhoneNumber(user.phoneNumber!);
      }
      if (user.email != null) await _storage.setEmail(user.email!);
      if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
        await _storage.setAvatarUrl(user.avatarUrl);
      }
      await _storage.setProfileComplete(user.fullName.trim().isNotEmpty);
      await _storage.setUserLocation(
        country: user.country,
        state: user.state,
        district: user.district,
        taluk: user.taluk,
        panchayat: user.panchayat,
      );
      if (roles.isNotEmpty) {
        await _storage.setEnabledRoleCodes(roles.map((r) => r.code).toList());
      }
      return user;
    } catch (_) {
      // Offline / transient network fallback using cached authenticated profile
      return _storage.getCachedUser(uid);
    }
  }

  Future<AuthOutcome> uploadProfileAvatar(Uint8List bytes) async {
    final uid = _gateway.currentUserId;
    if (uid == null) {
      return const AuthOutcome(
        success: false,
        messageKey: 'auth_session_missing',
      );
    }

    // Save locally immediately so avatar displays even offline
    await _storage.setLocalAvatarBytes(bytes);

    String? uploadedUrl;
    try {
      uploadedUrl = await _gateway.uploadAvatarBytes(uid, bytes);
      if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
        await _storage.setAvatarUrl(uploadedUrl);
        await _gateway.upsertUserRow({
          'id': uid,
          'full_name': _storage.getFullName() ?? '',
          'avatar_url': uploadedUrl,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
    } catch (_) {
      // Keep local avatar safely if storage bucket or internet isn't ready yet
    }

    final refreshed = await loadCurrentProfile();
    return AuthOutcome(
      success: true,
      user: refreshed?.copyWith(avatarUrl: uploadedUrl ?? refreshed.avatarUrl),
    );
  }

  Future<AuthOutcome> saveProfile({
    required String fullName,
    required int age,
    required String phoneNumber,
    Uint8List? avatarBytes,
  }) async {
    final uid = _gateway.currentUserId;
    if (uid == null) {
      return const AuthOutcome(
        success: false,
        messageKey: 'auth_session_missing',
      );
    }

    final cleanName = fullName.trim();
    final cleanDigits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (cleanName.isEmpty) {
      return const AuthOutcome(
        success: false,
        messageKey: 'name_invalid',
      );
    }
    if (!Validators.isValidAge(age.toString())) {
      return const AuthOutcome(
        success: false,
        messageKey: 'age_invalid',
      );
    }
    if (!Validators.isValidIndianPhone(cleanDigits)) {
      return const AuthOutcome(
        success: false,
        messageKey: 'phone_invalid',
      );
    }

    final formattedPhone = '${AppConfig.defaultCountryCode}$cleanDigits';
    final email = _gateway.currentUserEmail ?? _storage.getEmail() ?? '';

    final failure = await _preFlightCheck();
    if (failure != null) return failure;

    String? avatarUrl = _storage.getAvatarUrl();
    if (avatarBytes != null && avatarBytes.isNotEmpty) {
      await _storage.setLocalAvatarBytes(avatarBytes);
      try {
        avatarUrl = await _gateway.uploadAvatarBytes(uid, avatarBytes);
      } catch (_) {}
    }

    try {
      final payload = {
        'id': uid,
        'full_name': cleanName,
        'age': age,
        'phone_number': formattedPhone,
        'email': email,
        if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatar_url': avatarUrl,
        'country': AppConfig.defaultCountryName,
        'state': AppConfig.defaultStateName,
        'preferred_language': _storage.getLanguageCode(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      final savedRow = await _gateway.upsertUserRow(payload);
      final roles = await _gateway.fetchUserRoles(uid);
      final user = AppUser.fromJson(savedRow, roles: roles);

      await _storage.setUserId(uid);
      await _storage.setFullName(cleanName);
      await _storage.setAge(age);
      await _storage.setPhoneNumber(formattedPhone);
      if (email.isNotEmpty) await _storage.setEmail(email);
      if (avatarUrl != null) await _storage.setAvatarUrl(avatarUrl);
      await _storage.setProfileComplete(true);
      await _storage.setHasChosenLanguage(true);

      return AuthOutcome(success: true, user: user);
    } catch (e) {
      return _mapError(e, fallbackKey: 'profile_save_failed');
    }
  }

  Future<AuthOutcome> updateEnabledRoles(List<UserRole> roles) async {
    final uid = _gateway.currentUserId;
    if (uid == null) {
      return const AuthOutcome(
        success: false,
        messageKey: 'auth_session_missing',
      );
    }
    if (roles.isEmpty) {
      return const AuthOutcome(
        success: false,
        messageKey: 'role_select_min_one',
      );
    }

    final failure = await _preFlightCheck();
    if (failure != null) return failure;

    try {
      await _gateway.saveUserRoles(uid, roles);
      await _storage.setEnabledRoleCodes(roles.map((r) => r.code).toList());
      await _storage.setActiveRoleCode(roles.first.code);
      final updated = await loadCurrentProfile();
      return AuthOutcome(success: true, user: updated);
    } catch (e) {
      return _mapError(e, fallbackKey: 'error_title');
    }
  }

  Future<void> setActiveRole(UserRole role) async {
    await _storage.setActiveRoleCode(role.code);
  }

  UserRole? getSavedActiveRole() {
    final code = _storage.getActiveRoleCode();
    return code != null ? UserRole.fromCode(code) : null;
  }

  Future<void> signOut() async {
    try {
      await _gateway.signOut();
    } catch (_) {}
    await _storage.clearUserSession();
  }
}
