import '../../domain/models/location_node.dart';
import '../../services/backend/backend_service.dart';

/// Database-driven LGD Location Master Repository (Section 1B & Section 4).
/// Contains ZERO hardcoded location records in Dart code.
class LocationRepository {
  final BackendService _backend;

  LocationRepository(this._backend);

  Future<List<LocationNode>> fetchLocations({
    String? country,
    String? state,
    String? district,
    String? taluk,
  }) async {
    if (!_backend.isConfigured || !_backend.isInitialized) {
      return const [];
    }
    final filters = <String, dynamic>{};
    if (country != null && country.isNotEmpty) filters['country'] = country;
    if (state != null && state.isNotEmpty) filters['state'] = state;
    if (district != null && district.isNotEmpty) filters['district'] = district;
    if (taluk != null && taluk.isNotEmpty) filters['taluk'] = taluk;

    final rows = await _backend.fetchTable(
      'locations',
      equalsFilters: filters.isEmpty ? null : filters,
      orderBy: 'panchayat_village',
      ascending: true,
    );
    return rows.map(LocationNode.fromJson).toList();
  }
}
