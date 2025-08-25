import 'package:flutter/foundation.dart';
import '../services/hive_cart_repository.dart';

class CartProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _items = [];

  List<Map<String, dynamic>> get items => List.unmodifiable(_items);

  Future<void> load() async {
    _items = await HiveCartRepository.load();
    notifyListeners();
  }

  Future<void> add(Map<String, dynamic> item) async {
    _items.add(item);
    await HiveCartRepository.save(_items);
    notifyListeners();
  }

  Future<void> removeAt(int index) async {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      await HiveCartRepository.save(_items);
      notifyListeners();
    }
  }

  Future<void> clear() async {
    _items.clear();
    await HiveCartRepository.clear();
    notifyListeners();
  }
}
