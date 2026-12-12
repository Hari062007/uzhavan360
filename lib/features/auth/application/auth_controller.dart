import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/di/app_providers.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/models/app_user.dart';
import '../../../domain/models/user_role.dart';

enum AuthFlowStatus {
  unauthenticated,
  needsProfile,
  needsLocation,
  needsRoles,
  authenticated,
}

class AuthState {
  final AuthFlowStatus status;
  final bool isLoading;
  final AppUser? currentUser;
  final String? errorMessageKey;
  final String? technicalError;

  const AuthState({
    this.status = AuthFlowStatus.unauthenticated,
    this.isLoading = false,
    this.currentUser,
    this.errorMessageKey,
    this.technicalError,
  });

  AuthState copyWith({
    AuthFlowStatus? status,
    bool? isLoading,
    AppUser? currentUser,
    String? errorMessageKey,
    String? technicalError,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      currentUser: currentUser ?? this.currentUser,
      errorMessageKey:
          clearError ? null : (errorMessageKey ?? this.errorMessageKey),
      technicalError:
          clearError ? null : (technicalError ?? this.technicalError),
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _repo;
  StreamSubscription<dynamic>? _authSub;

  AuthController(this._repo, {bool listenToAuthChanges = true})
      : super(const AuthState()) {
    if (listenToAuthChanges && _repo.isBackendReady) {
      _subscribeAuthStream();
      refreshSession();
    }
  }

  void _subscribeAuthStream() {
    try {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.session != null) {
          refreshSession();
        }
      });
    } catch (_) {}
  }

  Future<AuthFlowStatus> refreshSession() async {
    final uid = _repo.currentUserId;
    if (uid == null) {
      state = state.copyWith(
        status: AuthFlowStatus.unauthenticated,
        clearError: true,
      );
      return AuthFlowStatus.unauthenticated;
    }

    var profile = await _repo.loadCurrentProfile();
    if (profile == null || profile.fullName.trim().isEmpty) {
      state = state.copyWith(
        status: AuthFlowStatus.needsProfile,
        clearError: true,
      );
      return AuthFlowStatus.needsProfile;
    }

    if (profile.panchayat.trim().isEmpty || profile.taluk.trim().isEmpty) {
      state = state.copyWith(
        status: AuthFlowStatus.needsLocation,
        currentUser: profile,
        clearError: true,
      );
      return AuthFlowStatus.needsLocation;
    }

    if (profile.roles.isEmpty) {
      state = state.copyWith(
        status: AuthFlowStatus.needsRoles,
        currentUser: profile,
        clearError: true,
      );
      return AuthFlowStatus.needsRoles;
    }

    final savedRole = _repo.getSavedActiveRole();
    if (savedRole != null && profile.roles.contains(savedRole)) {
      profile = profile.copyWith(activeRole: savedRole);
    }

    state = state.copyWith(
      status: AuthFlowStatus.authenticated,
      currentUser: profile,
      clearError: true,
    );
    return AuthFlowStatus.authenticated;
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.signInWithGoogle();
    state = state.copyWith(isLoading: false);

    if (!outcome.success) {
      state = state.copyWith(
        errorMessageKey: outcome.messageKey ?? 'google_signin_failed',
        technicalError: outcome.technicalDetail,
      );
      return false;
    }
    return true;
  }

  Future<bool> uploadAvatar(Uint8List bytes) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.uploadProfileAvatar(bytes);
    state = state.copyWith(
      isLoading: false,
      currentUser: outcome.user ?? state.currentUser,
    );
    return outcome.success;
  }

  Future<bool> saveProfile({
    required String fullName,
    required int age,
    required String phoneNumber,
    Uint8List? avatarBytes,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.saveProfile(
      fullName: fullName,
      age: age,
      phoneNumber: phoneNumber,
      avatarBytes: avatarBytes,
    );

    if (outcome.success) {
      final user = outcome.user;
      final needsLoc = user == null || user.panchayat.trim().isEmpty;
      state = state.copyWith(
        isLoading: false,
        status: needsLoc ? AuthFlowStatus.needsLocation : AuthFlowStatus.authenticated,
        currentUser: user,
        clearError: true,
      );
      return true;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessageKey: outcome.messageKey ?? 'profile_save_failed',
      technicalError: outcome.technicalDetail,
    );
    return false;
  }

  Future<bool> saveRoles(List<UserRole> roles) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.updateEnabledRoles(roles);
    if (outcome.success) {
      state = state.copyWith(
        isLoading: false,
        status: AuthFlowStatus.authenticated,
        currentUser: outcome.user,
        clearError: true,
      );
      return true;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessageKey: outcome.messageKey ?? 'error_title',
      technicalError: outcome.technicalDetail,
    );
    return false;
  }

  Future<void> switchActiveRole(UserRole role) async {
    final user = state.currentUser;
    if (user == null || !user.roles.contains(role)) return;
    await _repo.setActiveRole(role);
    state = state.copyWith(currentUser: user.copyWith(activeRole: role));
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AuthState(status: AuthFlowStatus.unauthenticated);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});
