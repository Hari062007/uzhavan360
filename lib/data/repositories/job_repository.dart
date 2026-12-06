import '../../core/errors/app_failure.dart';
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
    return rows
        .map(JobPost.fromJson)
        .where((j) =>
            j.status == JobStatus.open ||
            j.status == JobStatus.partiallyFilled)
        .toList();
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

  Future<JobPost> createJobPost({
    required String ownerId,
    required String workType,
    required int workersNeeded,
    required int daysCount,
    required DateTime startDate,
    required double dailyWage,
    required String workingHours,
    required bool foodAvailable,
    required bool transportAvailable,
    required String district,
    required String taluk,
    required String panchayatLocation,
    required String description,
  }) async {
    final saved = await _backend.insertRow('jobs', {
      'owner_id': ownerId,
      'work_type': workType.trim(),
      'workers_needed': workersNeeded,
      'workers_hired': 0,
      'days_count': daysCount,
      'start_date': startDate.toIso8601String().split('T').first,
      'daily_wage': dailyWage,
      'working_hours': workingHours.trim(),
      'food_available': foodAvailable,
      'transport_available': transportAvailable,
      'district': district,
      'taluk': taluk,
      'panchayat_location': panchayatLocation,
      'description': description.trim(),
      'status': JobStatus.open.code,
    });
    return JobPost.fromJson(saved);
  }

  Future<void> updateJobStatus({
    required String jobId,
    required JobStatus status,
  }) async {
    await _backend.updateRow(
      'jobs',
      idColumn: 'id',
      idValue: jobId,
      data: {
        'status': status.code,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<List<JobApplication>> fetchJobApplicants(String jobId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final rows = await _backend.fetchTable(
      'job_applications',
      equalsFilters: {'job_id': jobId},
      orderBy: 'applied_at',
      ascending: false,
    );
    return rows.map(JobApplication.fromJson).toList();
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

  /// Validates remaining vacancies before submitting an Individual or Group application.
  Future<JobApplication> submitApplication({
    required JobPost job,
    required String workerId,
    required ApplicationType applicationType,
    String? groupLeaderName,
    int groupSize = 1,
    String? memberDetails,
    required bool shareContactConsent,
    String? contactPhone,
  }) async {
    final requestedWorkers =
        applicationType == ApplicationType.group ? groupSize : 1;

    if (requestedWorkers <= 0) {
      throw const ValidationFailure(
        messageKey: 'group_size_invalid',
        technicalMessage: 'Requested worker count must be positive.',
      );
    }
    if (requestedWorkers > job.remainingVacancies) {
      throw const ValidationFailure(
        messageKey: 'vacancy_exceeded_error',
        technicalMessage: 'Group size exceeds remaining job vacancies.',
      );
    }

    String? createdGroupId;
    if (applicationType == ApplicationType.group) {
      if (groupSize < 2) {
        throw const ValidationFailure(
          messageKey: 'group_size_min_two',
          technicalMessage: 'Group application requires at least 2 workers.',
        );
      }
      final groupRow = await _backend.insertRow('groups', {
        'leader_id': workerId,
        'leader_name': (groupLeaderName ?? '').trim(),
        'group_size': groupSize,
        'member_details': memberDetails?.trim(),
      });
      createdGroupId = groupRow['id']?.toString();
    }

    final savedApp = await _backend.insertRow('job_applications', {
      'job_id': job.id,
      'worker_id': workerId,
      'application_type': applicationType.code,
      'group_id': createdGroupId,
      'group_leader_name':
          applicationType == ApplicationType.group ? groupLeaderName?.trim() : null,
      'group_size': requestedWorkers,
      'member_details':
          applicationType == ApplicationType.group ? memberDetails?.trim() : null,
      'share_contact_consent': shareContactConsent,
      'contact_phone': shareContactConsent ? contactPhone : null,
      'status': ApplicationStatus.pending.code,
    });

    // Notify job owner
    try {
      await _backend.insertRow('notifications', {
        'user_id': job.ownerId,
        'title': job.workType,
        'body': 'New ${applicationType.code} application ($requestedWorkers)',
        'type': 'new_application',
      });
    } catch (_) {}

    return JobApplication.fromJson(savedApp);
  }

  /// Owner accepts or rejects an application and automatically updates job status.
  Future<JobStatus> respondToApplication({
    required JobApplication application,
    required JobPost job,
    required ApplicationStatus decision,
  }) async {
    await _backend.updateRow(
      'job_applications',
      idColumn: 'id',
      idValue: application.id,
      data: {
        'status': decision.code,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );

    var updatedStatus = job.status;
    if (decision == ApplicationStatus.accepted) {
      final newHired =
          (job.workersHired + application.groupSize).clamp(0, job.workersNeeded);
      updatedStatus = newHired >= job.workersNeeded
          ? JobStatus.full
          : JobStatus.partiallyFilled;

      await _backend.updateRow(
        'jobs',
        idColumn: 'id',
        idValue: job.id,
        data: {
          'workers_hired': newHired,
          'status': updatedStatus.code,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
      );

      if (updatedStatus == JobStatus.full) {
        try {
          await _backend.insertRow('notifications', {
            'user_id': job.ownerId,
            'title': job.workType,
            'body': 'Job fully filled (${job.workersNeeded}/${job.workersNeeded})',
            'type': 'job_filled',
          });
        } catch (_) {}
      }
    }

    try {
      await _backend.insertRow('notifications', {
        'user_id': application.workerId,
        'title': job.workType,
        'body': decision == ApplicationStatus.accepted
            ? 'Application accepted'
            : 'Application rejected',
        'type': decision == ApplicationStatus.accepted
            ? 'application_accepted'
            : 'application_rejected',
      });
    } catch (_) {}

    return updatedStatus;
  }
}
