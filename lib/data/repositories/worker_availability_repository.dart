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

  Future<WorkerAvailability> postAvailability({
    required String workerId,
    required String workerName,
    required DateTime availableFrom,
    required DateTime availableTo,
    required String workType,
    required bool isGroup,
    required int groupSize,
    required String district,
    required String taluk,
    required String panchayat,
  }) async {
    final row = await _backend.insertRow('worker_availability', {
      'worker_id': workerId,
      'worker_name': workerName.trim(),
      'available_from': availableFrom.toIso8601String().split('T').first,
      'available_to': availableTo.toIso8601String().split('T').first,
      'work_type': workType.trim(),
      'is_group': isGroup,
      'group_size': isGroup ? groupSize : 1,
      'district': district,
      'taluk': taluk,
      'panchayat': panchayat,
    });
    return WorkerAvailability.fromJson(row);
  }
}
