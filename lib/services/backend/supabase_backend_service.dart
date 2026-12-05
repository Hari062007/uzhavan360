import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../../core/errors/app_failure.dart';
import 'backend_service.dart';

/// Supabase implementation of [BackendService].
class SupabaseBackendService implements BackendService {
  SupabaseBackendService._();

  static final SupabaseBackendService instance = SupabaseBackendService._();

  bool _initialized = false;

  @override
  bool get isConfigured => SupabaseConfig.isConfigured;

  @override
  bool get isInitialized => _initialized;

  @override
  String? get currentUserId {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  @override
  String? get currentUserEmail {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client.auth.currentUser?.email;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> checkServerReachable() async {
    if (!isConfigured) return false;
    try {
      final host = Uri.parse(SupabaseConfig.supabaseUrl).host;
      if (host.isEmpty) return false;
      final res = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 4));
      return res.isNotEmpty && res.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  SupabaseClient get client {
    if (!isConfigured) {
      throw const ConfigurationFailure();
    }
    if (!_initialized) {
      throw const ConfigurationFailure(
        technicalMessage: 'Supabase client has not been initialized yet.',
      );
    }
    return Supabase.instance.client;
  }

  @override
  Future<void> initialize() async {
    if (!isConfigured || _initialized) {
      return;
    }
    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        publishableKey: SupabaseConfig.supabaseAnonKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Supabase initialization failed: $e');
      _initialized = false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchTable(
    String table, {
    Map<String, dynamic>? equalsFilters,
    String? orderBy,
    bool ascending = false,
    int? limit,
  }) async {
    try {
      dynamic query = client.from(table).select();

      if (equalsFilters != null) {
        equalsFilters.forEach((key, val) {
          query = query.eq(key, val);
        });
      }
      if (orderBy != null) {
        query = query.order(orderBy, ascending: ascending);
      }
      if (limit != null) {
        query = query.limit(limit);
      }

      final response = await query;
      return List<Map<String, dynamic>>.from(response as List);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw DatabaseFailure(technicalMessage: e.toString());
    }
  }

  @override
  Future<Map<String, dynamic>?> fetchSingle(
    String table, {
    required String column,
    required dynamic value,
  }) async {
    try {
      final response = await client
          .from(table)
          .select()
          .eq(column, value)
          .maybeSingle();
      return response;
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw DatabaseFailure(technicalMessage: e.toString());
    }
  }

  @override
  Future<Map<String, dynamic>> insertRow(
    String table,
    Map<String, dynamic> data,
  ) async {
    try {
      final response =
          await client.from(table).insert(data).select().single();
      return response;
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw DatabaseFailure(technicalMessage: e.toString());
    }
  }

  @override
  Future<Map<String, dynamic>> updateRow(
    String table, {
    required String idColumn,
    required dynamic idValue,
    required Map<String, dynamic> data,
  }) async {
    try {
      final response = await client
          .from(table)
          .update(data)
          .eq(idColumn, idValue)
          .select()
          .single();
      return response;
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw DatabaseFailure(technicalMessage: e.toString());
    }
  }

  @override
  Future<void> deleteRow(
    String table, {
    required String idColumn,
    required dynamic idValue,
  }) async {
    try {
      await client.from(table).delete().eq(idColumn, idValue);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw DatabaseFailure(technicalMessage: e.toString());
    }
  }

  @override
  Future<String> uploadFile({
    required String bucket,
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) async {
    try {
      await client.storage.from(bucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: true,
            ),
          );
      return client.storage.from(bucket).getPublicUrl(path);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw DatabaseFailure(technicalMessage: e.toString());
    }
  }
}
