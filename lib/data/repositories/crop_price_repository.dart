import '../../domain/models/crop_price.dart';
import '../../services/backend/backend_service.dart';
import '../../services/database/local_storage_service.dart';

/// Shared database-driven Crop Price Repository (Sections 6, 7, 8, 9).
/// Contains ZERO inbuilt or sample crop names or crop prices.
/// Only registered Traders can write; Owners and Workers read the exact same records.
class CropPriceRepository {
  final BackendService _backend;
  final LocalStorageService _storage;

  CropPriceRepository(
    this._backend, {
    LocalStorageService? storage,
  }) : _storage = storage ?? LocalStorageService.instance;

  Future<List<CropPrice>> fetchTraderPrices({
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
      'crop_prices',
      equalsFilters: filters.isEmpty ? null : filters,
      orderBy: 'updated_at',
      ascending: false,
    );
    return rows.map(CropPrice.fromJson).toList();
  }

  Future<List<CropPrice>> fetchMyPrices(String traderId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final rows = await _backend.fetchTable(
      'crop_prices',
      equalsFilters: {'trader_id': traderId},
      orderBy: 'updated_at',
      ascending: false,
    );
    return rows.map(CropPrice.fromJson).toList();
  }

  Future<List<CropPrice>> fetchCompetitorPrices({
    required String taluk,
    required String excludeTraderId,
  }) async {
    final allInTaluk = await fetchTraderPrices(taluk: taluk);
    return allInTaluk
        .where((p) => p.traderId != excludeTraderId)
        .toList();
  }

  /// Returns crop name suggestions ONLY from actual entries submitted by registered users.
  Future<List<String>> fetchUserEnteredCropSuggestions() async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    try {
      final rows = await _backend.fetchTable(
        'crop_prices',
        orderBy: 'updated_at',
        ascending: false,
        limit: 100,
      );
      return rows
          .map((r) => (r['crop_name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
    } catch (_) {
      return const [];
    }
  }

  Future<List<PriceHistoryEntry>> fetchPriceHistory({
    required String traderId,
    required int days,
    String? cropName,
  }) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final filters = <String, dynamic>{'trader_id': traderId};
    if (cropName != null && cropName.trim().isNotEmpty) {
      filters['crop_name'] = cropName.trim();
    }
    final rows = await _backend.fetchTable(
      'price_history',
      equalsFilters: filters,
      orderBy: 'recorded_at',
      ascending: false,
    );
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return rows
        .map(PriceHistoryEntry.fromJson)
        .where((entry) => entry.recordedAt.isAfter(cutoff))
        .toList();
  }

  Future<CropPrice> saveCropPrice({
    String? existingId,
    required String traderId,
    required String traderName,
    required String cropName,
    required CropUnit unit,
    required double quality1Price,
    required double quality2Price,
    required double quality3Price,
    required String district,
    required String taluk,
    required String panchayat,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final payload = {
      'trader_id': traderId,
      'trader_name': traderName,
      'crop_name': cropName.trim(),
      'unit': unit.code,
      'quality_1_price': quality1Price,
      'quality_2_price': quality2Price,
      'quality_3_price': quality3Price,
      'district': district,
      'taluk': taluk,
      'panchayat': panchayat,
      'updated_at': nowIso,
    };

    final Map<String, dynamic> savedRow;
    if (existingId != null && existingId.isNotEmpty) {
      savedRow = await _backend.updateRow(
        'crop_prices',
        idColumn: 'id',
        idValue: existingId,
        data: payload,
      );
    } else {
      savedRow = await _backend.insertRow('crop_prices', payload);
    }

    final savedPrice = CropPrice.fromJson(savedRow);

    // Record historical snapshot in price_history
    await _backend.insertRow('price_history', {
      'crop_price_id': savedPrice.id,
      'trader_id': traderId,
      'crop_name': savedPrice.cropName,
      'unit': savedPrice.unit.code,
      'quality_1_price': quality1Price,
      'quality_2_price': quality2Price,
      'quality_3_price': quality3Price,
      'recorded_at': nowIso,
    });

    await _storage.putCache('last_trader_price_update', nowIso);
    return savedPrice;
  }

  Future<void> deleteCropPrice(String id) async {
    await _backend.deleteRow(
      'crop_prices',
      idColumn: 'id',
      idValue: id,
    );
  }
}
