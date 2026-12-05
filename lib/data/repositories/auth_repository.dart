import '../../services/backend/backend_service.dart';

/// Authentication repository interface/scaffold prepared for Phase 2
/// (Phone OTP, Google Sign-In, Email verification code).
class AuthRepository {
  final BackendService _backend;

  AuthRepository(this._backend);

  bool get isBackendReady => _backend.isConfigured && _backend.isInitialized;
  String? get currentUserId => _backend.currentUserId;
}
