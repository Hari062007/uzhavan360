import 'package:flutter/material.dart';

/// Maps persisted icon keys on `trader_crops` to crisp Material agricultural icons.
class CropIconHelper {
  CropIconHelper._();

  static const List<({String key, IconData icon})> options = [
    (key: 'eco', icon: Icons.eco_rounded),
    (key: 'grass', icon: Icons.grass_rounded),
    (key: 'local_florist', icon: Icons.local_florist_rounded),
    (key: 'spa', icon: Icons.spa_rounded),
    (key: 'grain', icon: Icons.grain_rounded),
    (key: 'shopping_basket', icon: Icons.shopping_basket_rounded),
  ];

  static IconData iconForKey(String key) {
    for (final item in options) {
      if (item.key == key) return item.icon;
    }
    return Icons.eco_rounded;
  }
}
