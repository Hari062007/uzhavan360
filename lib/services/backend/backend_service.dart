import 'dart:typed_data';

/// Abstract backend service contract for UZHAVAN360 (Section 2).
/// Allows seamless migration from Supabase to any custom REST/PostgreSQL backend
/// without modifying UI or domain repositories.
abstract class BackendService {
  bool get isConfigured;
  bool get isInitialized;
  String? get currentUserId;
  String? get currentUserEmail;

  Future<void> initialize();
  Future<bool> checkServerReachable();

  Future<List<Map<String, dynamic>>> fetchTable(
    String table, {
    Map<String, dynamic>? equalsFilters,
    String? orderBy,
    bool ascending = false,
    int? limit,
  });

  Future<Map<String, dynamic>?> fetchSingle(
    String table, {
    required String column,
    required dynamic value,
  });

  Future<Map<String, dynamic>> insertRow(
    String table,
    Map<String, dynamic> data,
  );

  Future<Map<String, dynamic>> updateRow(
    String table, {
    required String idColumn,
    required dynamic idValue,
    required Map<String, dynamic> data,
  });

  Future<void> deleteRow(
    String table, {
    required String idColumn,
    required dynamic idValue,
  });

  Future<String> uploadFile({
    required String bucket,
    required String path,
    required Uint8List bytes,
    String? contentType,
  });
}
