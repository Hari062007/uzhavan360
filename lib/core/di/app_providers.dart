import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/crop_price_repository.dart';
import '../../data/repositories/job_repository.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/worker_availability_repository.dart';
import '../../services/backend/backend_service.dart';
import '../../services/backend/supabase_backend_service.dart';

/// Dependency Injection providers via Riverpod.
/// Replacing [backendServiceProvider] allows migrating away from Supabase
/// without touching repositories or UI layers.
final backendServiceProvider = Provider<BackendService>((ref) {
  return SupabaseBackendService.instance;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(backendServiceProvider));
});

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepository(ref.watch(backendServiceProvider));
});

final cropPriceRepositoryProvider = Provider<CropPriceRepository>((ref) {
  return CropPriceRepository(ref.watch(backendServiceProvider));
});

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  return JobRepository(ref.watch(backendServiceProvider));
});

final workerAvailabilityRepositoryProvider =
    Provider<WorkerAvailabilityRepository>((ref) {
  return WorkerAvailabilityRepository(ref.watch(backendServiceProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(backendServiceProvider));
});
