import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../services/supabase_service.dart';

class ProductsController extends ChangeNotifier {
  final List<Product> _items = [];
  bool _loaded = false; bool _refreshing = false;
  DateTime? _lastLoad;
  String? loadError;

  List<Product> get items => List.unmodifiable(_items);
  bool get isLoaded => _loaded;

  Future<void> load({bool force = false}) async {
    final now = DateTime.now();
    if (!force && _loaded && _items.isNotEmpty && _lastLoad != null && now.difference(_lastLoad!) < const Duration(minutes: 5)) { if (now.difference(_lastLoad!) > const Duration(seconds: 45) && !_refreshing) { _refreshing = true; load(force: true).whenComplete(() => _refreshing = false); } return; }
    _lastLoad = now;
    try {
      final rows = await SupabaseService.fetchProducts();
      _items.clear();
      final errors = <String>[];
      for (final r in rows) {
        try {
          _items.add(Product.fromJson(r));
        } catch (e) {
          errors.add('${r['id']}: $e');
        }
      }
      loadError = errors.isEmpty ? null : 'تعذر قراءة ${errors.length} صف — الأول: ${errors.first}';
      _loaded = true;
      notifyListeners();
    } catch (e) {
      loadError = 'فشل جلب المنتجات: $e';
      _loaded = false;
      _lastLoad = null;
      debugPrint('Load products error: $e');
      notifyListeners();
    }
  }

  Future<void> setHidden(Product product, bool hidden) => update(product.copyWith(isHidden: hidden)); Future<void> setOutOfStock(Product product, bool out) => update(product.copyWith(isOutOfStock: out)); Future<void> add(Product product) async {
    try {
      await SupabaseService.insertProduct(product.toJson());
      _items.add(product);
      _lastLoad = DateTime.now();
      notifyListeners();
    } catch (e) {
      loadError = 'فشل إضافة المنتج: $e'; rethrow;
      debugPrint('Add product error: $e');
      notifyListeners();
    }
  }

  Future<void> update(Product product) async {
    final index = _items.indexWhere((p) => p.id == product.id);
    
    try {
      await SupabaseService.updateProduct(product.id, product.toJson());
      if (index == -1) { _items.add(product); } else { _items[index] = product; }
      notifyListeners();
    } catch (e) {
      loadError = 'فشل تعديل المنتج: $e'; notifyListeners(); rethrow; rethrow;
      debugPrint('Update product error: $e');
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    try {
      await SupabaseService.deleteProduct(id);
      _items.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      loadError = 'فشل حذف المنتج: $e'; notifyListeners(); rethrow;
      debugPrint('Delete product error: $e');
      notifyListeners();
    }
  }

  String nextId() => 'p${DateTime.now().millisecondsSinceEpoch}';
}
