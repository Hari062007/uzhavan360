import '../../domain/models/crop_price.dart';
import '../../services/backend/backend_service.dart';

/// Shared database-driven Crop Price Repository (Sections 6, 7, 8, 9).
/// Contains ZERO inbuilt or sample crop/price data.
class CropPriceRepository {
  final BackendService _backend;

  CropPriceRepository(this._backend);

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
}
