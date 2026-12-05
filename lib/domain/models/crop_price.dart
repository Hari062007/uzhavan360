/// Supported crop measurement units (Section 6).
enum CropUnit {
  kg('kg'),
  quintal('quintal'),
  ton('ton'),
  bag('bag');

  final String code;
  const CropUnit(this.code);

  static CropUnit fromCode(String code) {
    return CropUnit.values.firstWhere(
      (u) => u.code == code,
      orElse: () => CropUnit.kg,
    );
  }
}

/// Shared trader crop price entity (`crop_prices` table).
/// Created/updated only by registered Traders; read-only for Owners and Workers.
class CropPrice {
  final String id;
  final String traderId;
  final String traderName;
  final String cropName;
  final CropUnit unit;
  final double quality1Price;
  final double quality2Price;
  final double quality3Price;
  final String district;
  final String taluk;
  final String panchayat;
  final DateTime updatedAt;

  const CropPrice({
    required this.id,
    required this.traderId,
    required this.traderName,
    required this.cropName,
    required this.unit,
    required this.quality1Price,
    required this.quality2Price,
    required this.quality3Price,
    required this.district,
    required this.taluk,
    required this.panchayat,
    required this.updatedAt,
  });

  /// Returns true if the price has not been updated within the past 24 hours.
  bool get isStale => DateTime.now().difference(updatedAt).inHours >= 24;

  factory CropPrice.fromJson(Map<String, dynamic> json) {
    return CropPrice(
      id: json['id'].toString(),
      traderId: json['trader_id'].toString(),
      traderName: (json['trader_name'] as String?) ?? '',
      cropName: (json['crop_name'] as String?) ?? '',
      unit: CropUnit.fromCode((json['unit'] as String?) ?? 'kg'),
      quality1Price: (json['quality_1_price'] as num).toDouble(),
      quality2Price: (json['quality_2_price'] as num).toDouble(),
      quality3Price: (json['quality_3_price'] as num).toDouble(),
      district: (json['district'] as String?) ?? '',
      taluk: (json['taluk'] as String?) ?? '',
      panchayat: (json['panchayat'] as String?) ?? '',
      updatedAt: DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'trader_id': traderId,
      'crop_name': cropName,
      'unit': unit.code,
      'quality_1_price': quality1Price,
      'quality_2_price': quality2Price,
      'quality_3_price': quality3Price,
      'district': district,
      'taluk': taluk,
      'panchayat': panchayat,
    };
  }
}

/// Crop-wise 7-day / 30-day price history record (`price_history` table).
class PriceHistoryEntry {
  final String id;
  final String cropPriceId;
  final String traderId;
  final String cropName;
  final CropUnit unit;
  final double quality1Price;
  final double quality2Price;
  final double quality3Price;
  final DateTime recordedAt;

  const PriceHistoryEntry({
    required this.id,
    required this.cropPriceId,
    required this.traderId,
    required this.cropName,
    required this.unit,
    required this.quality1Price,
    required this.quality2Price,
    required this.quality3Price,
    required this.recordedAt,
  });

  factory PriceHistoryEntry.fromJson(Map<String, dynamic> json) {
    return PriceHistoryEntry(
      id: json['id'].toString(),
      cropPriceId: json['crop_price_id'].toString(),
      traderId: json['trader_id'].toString(),
      cropName: (json['crop_name'] as String?) ?? '',
      unit: CropUnit.fromCode((json['unit'] as String?) ?? 'kg'),
      quality1Price: (json['quality_1_price'] as num).toDouble(),
      quality2Price: (json['quality_2_price'] as num).toDouble(),
      quality3Price: (json['quality_3_price'] as num).toDouble(),
      recordedAt: DateTime.tryParse(json['recorded_at'].toString()) ?? DateTime.now(),
    );
  }
}
