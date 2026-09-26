import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../services/storage_service.dart';

class ProductsController extends ChangeNotifier {
  final List<Product> _items = [];
  bool _loaded = false;

  List<Product> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    _items.addAll(await StorageService.loadProducts());
    _loaded = true;
    notifyListeners();
  }

  Future<void> add(Product product) async {
    _items.add(product);
    notifyListeners();
    await StorageService.saveProducts(_items);
  }

  Future<void> update(Product product) async {
    final index = _items.indexWhere((p) => p.id == product.id);
    if (index == -1) return;
    _items[index] = product;
    notifyListeners();
    await StorageService.saveProducts(_items);
  }

  Future<void> delete(String id) async {
    _items.removeWhere((p) => p.id == id);
    notifyListeners();
    await StorageService.saveProducts(_items);
  }

  String nextId() => 'p${DateTime.now().millisecondsSinceEpoch}';
}