/// Base failure hierarchy for clean error handling across backend, database,
/// authentication, and validation layers.
sealed class AppFailure implements Exception {
  final String messageKey;
  final String technicalMessage;

  const AppFailure({
    required this.messageKey,
    required this.technicalMessage,
  });

  @override
  String toString() => '$runtimeType($messageKey): $technicalMessage';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure({
    super.messageKey = 'network_error',
    super.technicalMessage = 'No internet connection available.',
  });
}

class ConfigurationFailure extends AppFailure {
  const ConfigurationFailure({
    super.messageKey = 'backend_not_configured',
    super.technicalMessage = 'Backend configuration is incomplete.',
  });
}

class AuthFailure extends AppFailure {
  const AuthFailure({
    required super.messageKey,
    required super.technicalMessage,
  });
}

class DatabaseFailure extends AppFailure {
  const DatabaseFailure({
    super.messageKey = 'database_error',
    required super.technicalMessage,
  });
}

class ValidationFailure extends AppFailure {
  const ValidationFailure({
    required super.messageKey,
    required super.technicalMessage,
  });
}
