import '../../domain/models/community_entities.dart';
import '../../services/backend/backend_service.dart';

/// Database-driven Worker Availability Repository ("I'm Free" & Free Workers Board).
/// Contains ZERO inbuilt or dummy worker availability records.
class WorkerAvailabilityRepository {
  final BackendService _backend;

  WorkerAvailabilityRepository(this._backend);

  Future<List<WorkerAvailability>> fetchAvailableWorkers({
    String? taluk,
    String? panchayat,
  }) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final filters = <String, dynamic>{};
    if (taluk != null && taluk.isNotEmpty) filters['taluk'] = taluk;
    if (panchayat != null && panchayat.isNotEmpty) {
      filters['panchayat'] = panchayat;
    }

    final rows = await _backend.fetchTable(
      'worker_availability',
      equalsFilters: filters.isEmpty ? null : filters,
      orderBy: 'available_from',
      ascending: true,
    );
    return rows.map(WorkerAvailability.fromJson).toList();
  }
}
