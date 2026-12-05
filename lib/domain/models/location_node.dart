/// Official LGD-backed administrative location record (`locations` table).
class LocationNode {
  final String id;
  final String? lgdCode;
  final String country;
  final String state;
  final String district;
  final String taluk;
  final String panchayatVillage;
  final String? pincode;
  final bool isVerifiedLgd;

  const LocationNode({
    required this.id,
    this.lgdCode,
    required this.country,
    required this.state,
    required this.district,
    required this.taluk,
    required this.panchayatVillage,
    this.pincode,
    this.isVerifiedLgd = true,
  });

  factory LocationNode.fromJson(Map<String, dynamic> json) {
    return LocationNode(
      id: json['id'].toString(),
      lgdCode: json['lgd_code']?.toString(),
      country: (json['country'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      district: (json['district'] as String?) ?? '',
      taluk: (json['taluk'] as String?) ?? '',
      panchayatVillage: (json['panchayat_village'] as String?) ?? '',
      pincode: json['pincode']?.toString(),
      isVerifiedLgd: (json['is_verified_lgd'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lgd_code': lgdCode,
      'country': country,
      'state': state,
      'district': district,
      'taluk': taluk,
      'panchayat_village': panchayatVillage,
      'pincode': pincode,
      'is_verified_lgd': isVerifiedLgd,
    };
  }
}
