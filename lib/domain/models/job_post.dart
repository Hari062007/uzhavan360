/// Job lifecycle statuses (Section 7).
enum JobStatus {
  open('open'),
  partiallyFilled('partially_filled'),
  full('full'),
  closed('closed');

  final String code;
  const JobStatus(this.code);

  static JobStatus fromCode(String code) {
    return JobStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => JobStatus.open,
    );
  }
}

/// Agricultural job posted by a Land Owner (`jobs` table).
class JobPost {
  final String id;
  final String ownerId;
  final String workType;
  final int workersNeeded;
  final int workersHired;
  final int daysCount;
  final DateTime startDate;
  final double dailyWage;
  final String workingHours;
  final bool foodAvailable;
  final bool transportAvailable;
  final String district;
  final String taluk;
  final String panchayatLocation;
  final String description;
  final JobStatus status;
  final DateTime createdAt;

  const JobPost({
    required this.id,
    required this.ownerId,
    required this.workType,
    required this.workersNeeded,
    this.workersHired = 0,
    required this.daysCount,
    required this.startDate,
    required this.dailyWage,
    required this.workingHours,
    required this.foodAvailable,
    required this.transportAvailable,
    required this.district,
    required this.taluk,
    required this.panchayatLocation,
    required this.description,
    this.status = JobStatus.open,
    required this.createdAt,
  });

  int get remainingVacancies =>
      (workersNeeded - workersHired).clamp(0, workersNeeded);

  factory JobPost.fromJson(Map<String, dynamic> json) {
    return JobPost(
      id: json['id'].toString(),
      ownerId: json['owner_id'].toString(),
      workType: (json['work_type'] as String?) ?? '',
      workersNeeded: (json['workers_needed'] as int?) ?? 1,
      workersHired: (json['workers_hired'] as int?) ?? 0,
      daysCount: (json['days_count'] as int?) ?? 1,
      startDate: DateTime.tryParse(json['start_date'].toString()) ?? DateTime.now(),
      dailyWage: (json['daily_wage'] as num).toDouble(),
      workingHours: (json['working_hours'] as String?) ?? '',
      foodAvailable: (json['food_available'] as bool?) ?? false,
      transportAvailable: (json['transport_available'] as bool?) ?? false,
      district: (json['district'] as String?) ?? '',
      taluk: (json['taluk'] as String?) ?? '',
      panchayatLocation: (json['panchayat_location'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      status: JobStatus.fromCode((json['status'] as String?) ?? 'open'),
      createdAt: DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'work_type': workType,
      'workers_needed': workersNeeded,
      'workers_hired': workersHired,
      'days_count': daysCount,
      'start_date': startDate.toIso8601String().split('T').first,
      'daily_wage': dailyWage,
      'working_hours': workingHours,
      'food_available': foodAvailable,
      'transport_available': transportAvailable,
      'district': district,
      'taluk': taluk,
      'panchayat_location': panchayatLocation,
      'description': description,
      'status': status.code,
    };
  }
}

enum ApplicationType {
  individual('individual'),
  group('group');

  final String code;
  const ApplicationType(this.code);

  static ApplicationType fromCode(String code) {
    return ApplicationType.values.firstWhere(
      (t) => t.code == code,
      orElse: () => ApplicationType.individual,
    );
  }
}

enum ApplicationStatus {
  pending('pending'),
  accepted('accepted'),
  rejected('rejected');

  final String code;
  const ApplicationStatus(this.code);

  static ApplicationStatus fromCode(String code) {
    return ApplicationStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => ApplicationStatus.pending,
    );
  }
}

/// Worker application (`job_applications` + optional `groups` data).
class JobApplication {
  final String id;
  final String jobId;
  final String workerId;
  final ApplicationType applicationType;
  final String? groupId;
  final String? groupLeaderName;
  final int groupSize;
  final String? memberDetails;
  final ApplicationStatus status;
  final bool shareContactConsent;
  final String? contactPhone;
  final DateTime appliedAt;

  const JobApplication({
    required this.id,
    required this.jobId,
    required this.workerId,
    required this.applicationType,
    this.groupId,
    this.groupLeaderName,
    this.groupSize = 1,
    this.memberDetails,
    this.status = ApplicationStatus.pending,
    this.shareContactConsent = false,
    this.contactPhone,
    required this.appliedAt,
  });

  factory JobApplication.fromJson(Map<String, dynamic> json) {
    return JobApplication(
      id: json['id'].toString(),
      jobId: json['job_id'].toString(),
      workerId: json['worker_id'].toString(),
      applicationType:
          ApplicationType.fromCode((json['application_type'] as String?) ?? 'individual'),
      groupId: json['group_id']?.toString(),
      groupLeaderName: json['group_leader_name'] as String?,
      groupSize: (json['group_size'] as int?) ?? 1,
      memberDetails: json['member_details'] as String?,
      status: ApplicationStatus.fromCode((json['status'] as String?) ?? 'pending'),
      shareContactConsent: (json['share_contact_consent'] as bool?) ?? false,
      contactPhone: json['contact_phone'] as String?,
      appliedAt: DateTime.tryParse(json['applied_at'].toString()) ?? DateTime.now(),
    );
  }
}
