import '../../domain/models/location_node.dart';
import '../../services/backend/backend_service.dart';
import '../../services/database/local_storage_service.dart';

/// Database-driven LGD Location Master Repository (Section 1B & Section 4).
/// Contains ZERO hardcoded location arrays in Dart code.
/// All administrative hierarchy records come exclusively from the `locations`
/// database table (imported via official Indian LGD SQL/CSV scripts).
class LocationRepository {
  final BackendService _backend;
  final LocalStorageService _storage;

  static const String _cacheKey = 'lgd_locations_master';

  LocationRepository(
    this._backend, {
    LocalStorageService? storage,
  }) : _storage = storage ?? LocalStorageService.instance;

  Future<List<LocationNode>> fetchVerifiedLocations({
    String? country,
    String? state,
    String? district,
    String? taluk,
  }) async {
    List<LocationNode> nodes = const [];

    if (_backend.isConfigured && _backend.isInitialized) {
      try {
        final filters = <String, dynamic>{'is_verified_lgd': true};
        if (country != null && country.isNotEmpty) filters['country'] = country;
        if (state != null && state.isNotEmpty) filters['state'] = state;
        if (district != null && district.isNotEmpty) filters['district'] = district;
        if (taluk != null && taluk.isNotEmpty) filters['taluk'] = taluk;

        final rows = await _backend.fetchTable(
          'locations',
          equalsFilters: filters,
          orderBy: 'panchayat_village',
          ascending: true,
        );
        nodes = rows
            .map(LocationNode.fromJson)
            .where((n) => n.isVerifiedLgd)
            .toList();

        if (country == null &&
            state == null &&
            district == null &&
            taluk == null &&
            nodes.isNotEmpty) {
          await _storage.putCache(
            _cacheKey,
            nodes.map((e) => e.toJson()).toList(),
          );
        }
        return nodes;
      } catch (_) {}
    }

    // Fallback to previously synced database cache (never hardcoded)
    final cached = _storage.getCache(_cacheKey);
    if (cached is List) {
      nodes = cached
          .whereType<Map>()
          .map((m) => LocationNode.fromJson(Map<String, dynamic>.from(m)))
          .where((n) => n.isVerifiedLgd)
          .toList();
    }

    return nodes.where((n) {
      if (country != null && country.isNotEmpty && n.country != country) {
        return false;
      }
      if (state != null && state.isNotEmpty && n.state != state) return false;
      if (district != null && district.isNotEmpty && n.district != district) {
        return false;
      }
      if (taluk != null && taluk.isNotEmpty && n.taluk != taluk) return false;
      return true;
    }).toList();
  }

  Future<List<LocationNode>> fetchLocations({
    String? country,
    String? state,
    String? district,
    String? taluk,
  }) =>
      fetchVerifiedLocations(
        country: country,
        state: state,
        district: district,
        taluk: taluk,
      );

  Future<void> saveUserLocation({
    required String userId,
    required LocationNode location,
  }) async {
    await _storage.setUserLocation(
      country: location.country,
      state: location.state,
      district: location.district,
      taluk: location.taluk,
      panchayat: location.panchayatVillage,
    );
    if (_backend.isConfigured && _backend.isInitialized) {
      await _backend.updateRow(
        'users',
        idColumn: 'id',
        idValue: userId,
        data: {
          'country': location.country,
          'state': location.state,
          'district': location.district,
          'taluk': location.taluk,
          'panchayat': location.panchayatVillage,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
      );
    }
  }
}
