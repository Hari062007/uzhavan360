import '../../domain/models/crop_price.dart';
import '../../services/backend/backend_service.dart';
import '../../services/database/local_storage_service.dart';

/// Shared database-driven Crop Price & Trader Crops Repository (Sections 6, 7, 8, 9).
/// Contains ZERO inbuilt or sample crop names or crop prices.
/// Only registered Traders can write; Owners and Workers read the exact same records.
class CropPriceRepository {
  final BackendService _backend;
  final LocalStorageService _storage;

  CropPriceRepository(
    this._backend, {
    LocalStorageService? storage,
  }) : _storage = storage ?? LocalStorageService.instance;

  /// Fetches the specific crops configured by this Trader in their Trader Profile.
  Future<List<TraderCrop>> fetchMyTradedCrops(String traderId) async {
    final cacheKey = 'trader_crops_$traderId';
    if (_backend.isConfigured && _backend.isInitialized) {
      try {
        final rows = await _backend.fetchTable(
          'trader_crops',
          equalsFilters: {'trader_id': traderId},
          orderBy: 'created_at',
          ascending: true,
        );
        final list = rows.map(TraderCrop.fromJson).toList();
        await _storage.putCache(cacheKey, list.map((e) => e.toJson()).toList());
        return list;
      } catch (_) {}
    }

    final cached = _storage.getCache(cacheKey);
    if (cached is List) {
      return cached
          .whereType<Map>()
          .map((m) => TraderCrop.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    return const [];
  }

  Future<TraderCrop> addTradedCrop({
    required String traderId,
    required String cropName,
    required CropUnit defaultUnit,
    String iconKey = 'eco',
  }) async {
    final saved = await _backend.insertRow('trader_crops', {
      'trader_id': traderId,
      'crop_name': cropName.trim(),
      'default_unit': defaultUnit.code,
      'icon_key': iconKey,
    });
    return TraderCrop.fromJson(saved);
  }

  Future<void> deleteTradedCrop(String cropId) async {
    await _backend.deleteRow(
      'trader_crops',
      idColumn: 'id',
      idValue: cropId,
    );
  }

  Future<void> saveTraderShopProfile({
    required String userId,
    required String shopName,
    required String district,
    required String taluk,
    required String panchayat,
  }) async {
    final existing = await _backend.fetchSingle(
      'trader_profiles',
      column: 'user_id',
      value: userId,
    );
    final payload = {
      'user_id': userId,
      'shop_name': shopName.trim(),
      'district': district,
      'taluk': taluk,
      'panchayat': panchayat,
      'is_active': true,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (existing != null) {
      await _backend.updateRow(
        'trader_profiles',
        idColumn: 'user_id',
        idValue: userId,
        data: payload,
      );
    } else {
      await _backend.insertRow('trader_profiles', payload);
    }
  }

  Future<String?> fetchTraderShopName(String traderId) async {
    if (!_backend.isConfigured || !_backend.isInitialized) return null;
    try {
      final row = await _backend.fetchSingle(
        'trader_profiles',
        column: 'user_id',
        value: traderId,
      );
      return row?['shop_name'] as String?;
    } catch (_) {
      return null;
    }
  }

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
    return allInTaluk.where((p) => p.traderId != excludeTraderId).toList();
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
    String? traderAvatarUrl,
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
      if (traderAvatarUrl != null && traderAvatarUrl.isNotEmpty)
        'trader_avatar_url': traderAvatarUrl,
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
