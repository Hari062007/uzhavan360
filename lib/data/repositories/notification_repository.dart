import '../../domain/models/community_entities.dart';
import '../../services/backend/backend_service.dart';

/// Database-driven Notifications Repository (Section 13).
class NotificationRepository {
  final BackendService _backend;

  NotificationRepository(this._backend);

  Future<List<AppNotification>> fetchMyNotifications(String userId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final rows = await _backend.fetchTable(
      'notifications',
      equalsFilters: {'user_id': userId},
      orderBy: 'created_at',
      ascending: false,
    );
    return rows
        .map(
          (r) => AppNotification(
            id: r['id'].toString(),
            userId: r['user_id'].toString(),
            title: (r['title'] as String?) ?? '',
            body: (r['body'] as String?) ?? '',
            type: (r['type'] as String?) ?? 'general',
            isRead: (r['is_read'] as bool?) ?? false,
            createdAt:
                DateTime.tryParse(r['created_at'].toString()) ?? DateTime.now(),
          ),
        )
        .toList();
  }

  Future<void> markAsRead(String notificationId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) return;
    await _backend.updateRow(
      'notifications',
      idColumn: 'id',
      idValue: notificationId,
      data: {'is_read': true},
    );
  }
}
