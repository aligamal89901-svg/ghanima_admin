import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../services/supabase_service.dart';

class ProductsController extends ChangeNotifier {
  final List<Product> _items = [];
  bool _loaded = false;

  List<Product> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    try {
      final rows = await SupabaseService.fetchProducts();
      _items.clear();
      _items.addAll(rows.map((r) => Product.fromJson(r)));
      _loaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Load products error: $e');
    }
  }

  Future<void> add(Product product) async {
    try {
      await SupabaseService.insertProduct(product.toJson());
      _items.add(product);
      notifyListeners();
    } catch (e) {
      debugPrint('Add product error: $e');
    }
  }

  Future<void> update(Product product) async {
    final index = _items.indexWhere((p) => p.id == product.id);
    if (index == -1) return;
    try {
      await SupabaseService.updateProduct(product.id, product.toJson());
      _items[index] = product;
      notifyListeners();
    } catch (e) {
      debugPrint('Update product error: $e');
    }
  }

  Future<void> delete(String id) async {
    try {
      await SupabaseService.deleteProduct(id);
      _items.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Delete product error: $e');
    }
  }

  String nextId() => 'p${DateTime.now().millisecondsSinceEpoch}';
}