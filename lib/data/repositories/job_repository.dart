import '../../domain/models/job_post.dart';
import '../../services/backend/backend_service.dart';

/// Database-driven Agricultural Job Repository (Sections 6, 7, 8).
/// Contains ZERO inbuilt or sample jobs or applications.
class JobRepository {
  final BackendService _backend;

  JobRepository(this._backend);

  Future<List<JobPost>> fetchJobs({
    String? taluk,
    String? panchayat,
  }) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final filters = <String, dynamic>{};
    if (taluk != null && taluk.isNotEmpty) filters['taluk'] = taluk;
    if (panchayat != null && panchayat.isNotEmpty) {
      filters['panchayat_location'] = panchayat;
    }

    final rows = await _backend.fetchTable(
      'jobs',
      equalsFilters: filters.isEmpty ? null : filters,
      orderBy: 'created_at',
      ascending: false,
    );
    return rows.map(JobPost.fromJson).toList();
  }

  Future<List<JobPost>> fetchOwnerJobs(String ownerId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final rows = await _backend.fetchTable(
      'jobs',
      equalsFilters: {'owner_id': ownerId},
      orderBy: 'created_at',
      ascending: false,
    );
    return rows.map(JobPost.fromJson).toList();
  }

  Future<List<JobApplication>> fetchMyApplications(String workerId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final rows = await _backend.fetchTable(
      'job_applications',
      equalsFilters: {'worker_id': workerId},
      orderBy: 'applied_at',
      ascending: false,
    );
    return rows.map(JobApplication.fromJson).toList();
  }
}
