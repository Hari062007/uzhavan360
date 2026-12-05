import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/di/app_providers.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/models/app_user.dart';

enum AuthFlowStatus {
  unauthenticated,
  awaitingEmailCode,
  needsProfile,
  authenticated,
}

class AuthState {
  final AuthFlowStatus status;
  final bool isLoading;
  final String? pendingEmail;
  final AppUser? currentUser;
  final String? errorMessageKey;
  final String? technicalError;
  final int resendSeconds;

  const AuthState({
    this.status = AuthFlowStatus.unauthenticated,
    this.isLoading = false,
    this.pendingEmail,
    this.currentUser,
    this.errorMessageKey,
    this.technicalError,
    this.resendSeconds = 0,
  });

  AuthState copyWith({
    AuthFlowStatus? status,
    bool? isLoading,
    String? pendingEmail,
    AppUser? currentUser,
    String? errorMessageKey,
    String? technicalError,
    int? resendSeconds,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      pendingEmail: pendingEmail ?? this.pendingEmail,
      currentUser: currentUser ?? this.currentUser,
      errorMessageKey: clearError ? null : (errorMessageKey ?? this.errorMessageKey),
      technicalError: clearError ? null : (technicalError ?? this.technicalError),
      resendSeconds: resendSeconds ?? this.resendSeconds,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _repo;
  StreamSubscription<dynamic>? _authSub;
  Timer? _resendTimer;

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

  Future<void> refreshSession() async {
    final uid = _repo.currentUserId;
    if (uid == null) {
      state = state.copyWith(
        status: AuthFlowStatus.unauthenticated,
        clearError: true,
      );
      return;
    }

    final profile = await _repo.loadCurrentProfile();
    if (profile == null || profile.fullName.trim().isEmpty) {
      state = state.copyWith(
        status: AuthFlowStatus.needsProfile,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        status: AuthFlowStatus.authenticated,
        currentUser: profile,
        clearError: true,
      );
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.signInWithGoogle();
    state = state.copyWith(isLoading: false);

    if (!outcome.success) {
      state = state.copyWith(
        errorMessageKey: outcome.messageKey ?? 'error_title',
        technicalError: outcome.technicalDetail,
      );
      return false;
    }
    return true;
  }

  Future<bool> sendGmailCode(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.sendGmailVerificationCode(email);
    if (outcome.success) {
      _startResendCountdown();
      state = state.copyWith(
        isLoading: false,
        status: AuthFlowStatus.awaitingEmailCode,
        pendingEmail: email.trim().toLowerCase(),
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

  Future<AuthFlowStatus?> verifyGmailCode(String code) async {
    final email = state.pendingEmail ?? '';
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.verifyGmailCode(email: email, code: code);
    if (!outcome.success) {
      state = state.copyWith(
        isLoading: false,
        errorMessageKey: outcome.messageKey ?? 'email_code_invalid',
        technicalError: outcome.technicalDetail,
      );
      return null;
    }

    final profile = await _repo.loadCurrentProfile();
    final nextStatus = (profile == null || profile.fullName.trim().isEmpty)
        ? AuthFlowStatus.needsProfile
        : AuthFlowStatus.authenticated;

    state = state.copyWith(
      isLoading: false,
      status: nextStatus,
      currentUser: profile,
      clearError: true,
    );
    return nextStatus;
  }

  Future<bool> saveProfile({
    required String fullName,
    required int age,
    required String phoneNumber,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final outcome = await _repo.saveProfile(
      fullName: fullName,
      age: age,
      phoneNumber: phoneNumber,
    );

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
      errorMessageKey: outcome.messageKey ?? 'profile_save_failed',
      technicalError: outcome.technicalDetail,
    );
    return false;
  }

  Future<void> signOut() async {
    await _repo.signOut();
    _resendTimer?.cancel();
    state = const AuthState(status: AuthFlowStatus.unauthenticated);
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    state = state.copyWith(resendSeconds: 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.resendSeconds <= 1) {
        timer.cancel();
        state = state.copyWith(resendSeconds: 0);
      } else {
        state = state.copyWith(resendSeconds: state.resendSeconds - 1);
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _resendTimer?.cancel();
    super.dispose();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});
