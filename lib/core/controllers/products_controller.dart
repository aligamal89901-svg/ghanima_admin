import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class ProductsController extends ChangeNotifier {
  final List<Product> _items = [];
  bool _loaded = false;

  List<Product> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    try {
      final rows = await SupabaseService.fetchProducts();
      if (rows.isEmpty) {
        // ترحيل لمرة واحدة: المنتجات المحلية القديمة ترفع للسحابة
        final local = await StorageService.loadProducts();
        if (local.isNotEmpty) {
          for (final p in local) {
            await SupabaseService.insertProduct(p.toJson());
          }
          _items.addAll(local);
        }
      } else {
        _items.clear();
        for (final row in rows) {
          _items.add(Product.fromJson(row));
        }
      }
    } catch (e) {
      debugPrint('Products load error: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> add(Product product) async {
    _items.add(product);
    notifyListeners();
    try {
      await SupabaseService.insertProduct(product.toJson());
    } catch (e) {
      debugPrint('Product add error: $e');
      _items.remove(product);
      notifyListeners();
    }
  }

  Future<void> update(Product product) async {
    final index = _items.indexWhere((p) => p.id == product.id);
    if (index == -1) return;
    final old = _items[index];
    _items[index] = product;
    notifyListeners();
    try {
      await SupabaseService.updateProduct(product.id, product.toJson());
    } catch (e) {
      debugPrint('Product update error: $e');
      _items[index] = old;
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    final removed = _items.where((p) => p.id == id).toList();
    _items.removeWhere((p) => p.id == id);
    notifyListeners();
    try {
      await SupabaseService.deleteProduct(id);
    } catch (e) {
      debugPrint('Product delete error: $e');
      _items.addAll(removed);
      notifyListeners();
    }
  }

  String nextId() => 'p${DateTime.now().millisecondsSinceEpoch}';
}
