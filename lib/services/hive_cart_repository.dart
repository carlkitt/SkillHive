import 'dart:convert';

import 'package:hive/hive.dart';

class HiveCartRepository {
  static const _boxName = 'hive_cart_box';

  static Future<void> init() async {
    // Hive.init should be called from main via hive_flutter
  }

  static Future<List<Map<String, dynamic>>> load() async {
    final box = await Hive.openBox<String>(_boxName);
    final raw = box.get('items');
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<Map<String, dynamic>> items) async {
    final box = await Hive.openBox<String>(_boxName);
    await box.put('items', jsonEncode(items));
  }

  static Future<void> clear() async {
    final box = await Hive.openBox<String>(_boxName);
    await box.delete('items');
  }
}
