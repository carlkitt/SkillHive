import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CartService {
  static const String _key = 'hive_cart';

  /// Loads the cart from SharedPreferences. Returns a list of maps.
  static Future<List<Map<String, dynamic>>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final data = jsonDecode(raw) as List<dynamic>;
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Saves the provided cart list to SharedPreferences.
  static Future<void> saveCart(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items);
    await prefs.setString(_key, encoded);
  }

  /// Adds a single item to the cart and persists it.
  static Future<void> addItem(Map<String, dynamic> item) async {
    final list = await loadCart();
    list.add(item);
    await saveCart(list);
  }

  /// Removes the item at [index] and persists.
  static Future<void> removeAt(int index) async {
    final list = await loadCart();
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      await saveCart(list);
    }
  }

  /// Clears the cart.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
