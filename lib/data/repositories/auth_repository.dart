import 'dart:io';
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
  Future<void> signInWithGoogleOAuth();
  Future<void> sendEmailVerificationCode(String email);
  Future<bool> verifyEmailCode({required String email, required String code});
  Future<Map<String, dynamic>?> fetchUserRow(String userId);
  Future<List<UserRole>> fetchUserRoles(String userId);
  Future<Map<String, dynamic>> upsertUserRow(Map<String, dynamic> data);
  Future<void> signOut();
}

/// Production Supabase authentication gateway using Gmail (Google OAuth & Email Code).
/// Phone OTP verification is intentionally excluded; phone numbers are saved in profile.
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
  Future<void> signInWithGoogleOAuth() async {
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'com.uzhavan360.uzhavan360://login-callback',
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  @override
  Future<void> sendEmailVerificationCode(String email) async {
    await Supabase.instance.client.auth.signInWithOtp(
      email: email,
      shouldCreateUser: true,
    );
  }

  @override
  Future<bool> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final res = await Supabase.instance.client.auth.verifyOTP(
      email: email,
      token: code,
      type: OtpType.email,
    );
    return res.session != null && res.user != null;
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
  Future<Map<String, dynamic>> upsertUserRow(Map<String, dynamic> data) async {
    final response = await Supabase.instance.client
        .from('users')
        .upsert(data)
        .select()
        .single();
    return response;
  }

  @override
  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
  }
}

/// Phase 2 Authentication & Profile Repository.
/// Uses Gmail authentication only; phone numbers are collected directly in profile.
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
  String? get currentUserId => _gateway.currentUserId;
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
        technicalDetail: 'Cannot resolve host ${Uri.tryParse(SupabaseConfig.supabaseUrl)?.host ?? SupabaseConfig.supabaseUrl}',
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
      final msg = e.message.toLowerCase();
      if (msg.contains('expired') || msg.contains('invalid')) {
        return AuthOutcome(
          success: false,
          messageKey: 'email_code_invalid',
          technicalDetail: e.message,
        );
      }
      if (msg.contains('provider is not enabled')) {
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

    try {
      await _gateway.signInWithGoogleOAuth();
      return const AuthOutcome(success: true);
    } catch (e) {
      return _mapError(e, fallbackKey: 'google_signin_failed');
    }
  }

  Future<AuthOutcome> sendGmailVerificationCode(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!Validators.isValidEmail(cleanEmail)) {
      return const AuthOutcome(
        success: false,
        messageKey: 'email_invalid',
      );
    }

    final failure = await _preFlightCheck();
    if (failure != null) return failure;

    try {
      await _gateway.sendEmailVerificationCode(cleanEmail);
      await _storage.setEmail(cleanEmail);
      return const AuthOutcome(success: true);
    } catch (e) {
      return _mapError(e, fallbackKey: 'email_send_failed');
    }
  }

  Future<AuthOutcome> verifyGmailCode({
    required String email,
    required String code,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim();
    if (!Validators.isValidOtp(cleanCode)) {
      return const AuthOutcome(
        success: false,
        messageKey: 'email_code_invalid',
      );
    }

    final failure = await _preFlightCheck();
    if (failure != null) return failure;

    try {
      final ok = await _gateway.verifyEmailCode(
        email: cleanEmail,
        code: cleanCode,
      );
      if (!ok) {
        return const AuthOutcome(
          success: false,
          messageKey: 'email_code_invalid',
        );
      }
      await _storage.setEmail(cleanEmail);
      return const AuthOutcome(success: true);
    } catch (e) {
      return _mapError(e, fallbackKey: 'email_code_invalid');
    }
  }

  Future<AppUser?> loadCurrentProfile() async {
    final uid = _gateway.currentUserId;
    if (uid == null) return null;

    try {
      final row = await _gateway.fetchUserRow(uid);
      if (row == null) return null;
      final roles = await _gateway.fetchUserRoles(uid);
      final user = AppUser.fromJson(row, roles: roles);
      await _storage.setFullName(user.fullName);
      if (user.age != null) await _storage.setAge(user.age!);
      if (user.phoneNumber != null) await _storage.setPhoneNumber(user.phoneNumber!);
      if (user.email != null) await _storage.setEmail(user.email!);
      await _storage.setProfileComplete(user.fullName.trim().isNotEmpty);
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<AuthOutcome> saveProfile({
    required String fullName,
    required int age,
    required String phoneNumber,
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

    try {
      final payload = {
        'id': uid,
        'full_name': cleanName,
        'age': age,
        'phone_number': formattedPhone,
        'email': email,
        'country': AppConfig.defaultCountryName,
        'state': AppConfig.defaultStateName,
        'preferred_language': _storage.getLanguageCode(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      final savedRow = await _gateway.upsertUserRow(payload);
      final roles = await _gateway.fetchUserRoles(uid);
      final user = AppUser.fromJson(savedRow, roles: roles);

      await _storage.setFullName(cleanName);
      await _storage.setAge(age);
      await _storage.setPhoneNumber(formattedPhone);
      if (email.isNotEmpty) await _storage.setEmail(email);
      await _storage.setProfileComplete(true);

      return AuthOutcome(success: true, user: user);
    } catch (e) {
      return _mapError(e, fallbackKey: 'profile_save_failed');
    }
  }

  Future<void> signOut() async {
    try {
      await _gateway.signOut();
    } catch (_) {}
    await _storage.clearUserSession();
  }
}
