import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/app_providers.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../domain/models/location_node.dart';

class LocationState {
  final bool isLoading;
  final List<LocationNode> allVerifiedNodes;
  final String? selectedCountry;
  final String? selectedState;
  final String? selectedDistrict;
  final String? selectedTaluk;
  final LocationNode? selectedPanchayat;
  final String? errorKey;

  const LocationState({
    this.isLoading = false,
    this.allVerifiedNodes = const [],
    this.selectedCountry,
    this.selectedState,
    this.selectedDistrict,
    this.selectedTaluk,
    this.selectedPanchayat,
    this.errorKey,
  });

  List<String> get countries => allVerifiedNodes
      .map((e) => e.country)
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<String> get states => allVerifiedNodes
      .where((e) => selectedCountry == null || e.country == selectedCountry)
      .map((e) => e.state)
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<String> get districts => allVerifiedNodes
      .where((e) =>
          (selectedCountry == null || e.country == selectedCountry) &&
          (selectedState == null || e.state == selectedState))
      .map((e) => e.district)
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<String> get taluks => allVerifiedNodes
      .where((e) =>
          (selectedCountry == null || e.country == selectedCountry) &&
          (selectedState == null || e.state == selectedState) &&
          (selectedDistrict == null || e.district == selectedDistrict))
      .map((e) => e.taluk)
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<LocationNode> get panchayats => allVerifiedNodes
      .where((e) =>
          e.isVerifiedLgd &&
          (selectedCountry == null || e.country == selectedCountry) &&
          (selectedState == null || e.state == selectedState) &&
          (selectedDistrict == null || e.district == selectedDistrict) &&
          (selectedTaluk == null || e.taluk == selectedTaluk))
      .toList()
    ..sort((a, b) => a.panchayatVillage.compareTo(b.panchayatVillage));

  LocationState copyWith({
    bool? isLoading,
    List<LocationNode>? allVerifiedNodes,
    String? selectedCountry,
    String? selectedState,
    String? selectedDistrict,
    String? selectedTaluk,
    LocationNode? selectedPanchayat,
    String? errorKey,
    bool resetState = false,
    bool resetDistrict = false,
    bool resetTaluk = false,
    bool resetPanchayat = false,
    bool clearError = false,
  }) {
    return LocationState(
      isLoading: isLoading ?? this.isLoading,
      allVerifiedNodes: allVerifiedNodes ?? this.allVerifiedNodes,
      selectedCountry: selectedCountry ?? this.selectedCountry,
      selectedState: resetState ? null : (selectedState ?? this.selectedState),
      selectedDistrict:
          resetDistrict ? null : (selectedDistrict ?? this.selectedDistrict),
      selectedTaluk: resetTaluk ? null : (selectedTaluk ?? this.selectedTaluk),
      selectedPanchayat:
          resetPanchayat ? null : (selectedPanchayat ?? this.selectedPanchayat),
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }
}

class LocationController extends StateNotifier<LocationState> {
  final LocationRepository _repo;

  LocationController(this._repo) : super(const LocationState());

  Future<void> loadLocations({
    String? initialDistrict,
    String? initialTaluk,
    String? initialPanchayat,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final nodes = await _repo.fetchVerifiedLocations();
      String? country;
      String? st;
      String? dist = initialDistrict;
      String? tlk = initialTaluk;
      LocationNode? pNode;

      if (nodes.isNotEmpty) {
        country = nodes.first.country;
        st = nodes.first.state;
        if (dist != null &&
            !nodes.any((n) => n.district == dist)) {
          dist = null;
        }
        if (tlk != null &&
            !nodes.any((n) => n.taluk == tlk && (dist == null || n.district == dist))) {
          tlk = null;
        }
        if (initialPanchayat != null && tlk != null) {
          final matches = nodes.where(
            (n) => n.taluk == tlk && n.panchayatVillage == initialPanchayat,
          );
          if (matches.isNotEmpty) pNode = matches.first;
        }
      }

      state = state.copyWith(
        isLoading: false,
        allVerifiedNodes: nodes,
        selectedCountry: country,
        selectedState: st,
        selectedDistrict: dist,
        selectedTaluk: tlk,
        selectedPanchayat: pNode,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorKey: 'error_title',
      );
    }
  }

  void selectCountry(String? country) {
    state = state.copyWith(
      selectedCountry: country,
      resetState: true,
      resetDistrict: true,
      resetTaluk: true,
      resetPanchayat: true,
    );
  }

  void selectState(String? stateName) {
    state = state.copyWith(
      selectedState: stateName,
      resetDistrict: true,
      resetTaluk: true,
      resetPanchayat: true,
    );
  }

  void selectDistrict(String? district) {
    state = state.copyWith(
      selectedDistrict: district,
      resetTaluk: true,
      resetPanchayat: true,
    );
  }

  void selectTaluk(String? taluk) {
    state = state.copyWith(
      selectedTaluk: taluk,
      resetPanchayat: true,
    );
  }

  void selectPanchayat(LocationNode? panchayat) {
    state = state.copyWith(selectedPanchayat: panchayat);
  }

  Future<bool> confirmSelection(String? userId) async {
    final chosen = state.selectedPanchayat;
    if (chosen == null) {
      state = state.copyWith(errorKey: 'location_select_panchayat_err');
      return false;
    }
    if (userId != null) {
      try {
        await _repo.saveUserLocation(userId: userId, location: chosen);
      } catch (_) {
        state = state.copyWith(errorKey: 'error_title');
        return false;
      }
    }
    return true;
  }
}

final locationControllerProvider =
    StateNotifierProvider<LocationController, LocationState>((ref) {
  return LocationController(ref.watch(locationRepositoryProvider));
});
