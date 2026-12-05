// Remaining normalized entities for Section 11 tables:
// `trader_profiles`, `worker_availability`, `ratings`, `notifications`, `reports`.

class TraderProfile {
  final String userId;
  final String shopOrBusinessName;
  final String district;
  final String taluk;
  final String panchayat;
  final bool isActive;

  const TraderProfile({
    required this.userId,
    required this.shopOrBusinessName,
    required this.district,
    required this.taluk,
    required this.panchayat,
    this.isActive = true,
  });
}

class WorkerAvailability {
  final String id;
  final String workerId;
  final String workerName;
  final DateTime availableFrom;
  final DateTime availableTo;
  final String workType;
  final bool isGroup;
  final int groupSize;
  final String district;
  final String taluk;
  final String panchayat;

  const WorkerAvailability({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.availableFrom,
    required this.availableTo,
    required this.workType,
    this.isGroup = false,
    this.groupSize = 1,
    required this.district,
    required this.taluk,
    required this.panchayat,
  });

  factory WorkerAvailability.fromJson(Map<String, dynamic> json) {
    return WorkerAvailability(
      id: json['id'].toString(),
      workerId: json['worker_id'].toString(),
      workerName: (json['worker_name'] as String?) ?? '',
      availableFrom: DateTime.tryParse(json['available_from'].toString()) ?? DateTime.now(),
      availableTo: DateTime.tryParse(json['available_to'].toString()) ?? DateTime.now(),
      workType: (json['work_type'] as String?) ?? '',
      isGroup: (json['is_group'] as bool?) ?? false,
      groupSize: (json['group_size'] as int?) ?? 1,
      district: (json['district'] as String?) ?? '',
      taluk: (json['taluk'] as String?) ?? '',
      panchayat: (json['panchayat'] as String?) ?? '',
    );
  }
}

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.isRead = false,
    required this.createdAt,
  });
}

class UserRating {
  final String id;
  final String reviewerId;
  final String targetUserId;
  final int score;
  final String? comment;
  final DateTime createdAt;

  const UserRating({
    required this.id,
    required this.reviewerId,
    required this.targetUserId,
    required this.score,
    this.comment,
    required this.createdAt,
  });
}

class ContentReport {
  final String id;
  final String reporterId;
  final String targetType;
  final String targetId;
  final String reason;
  final DateTime createdAt;

  const ContentReport({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.createdAt,
  });
}
