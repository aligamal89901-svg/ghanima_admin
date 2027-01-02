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

  // ===== الترقيم: نقرأ صفحة بصفحة بدل تحميل ٤٠٠٠ منتج دفعة واحدة =====
  static const int pageSize = 60;
  bool _paged = false; bool _more = true; String _pagedQuery = ''; bool? _pagedWithImage;
  bool get paged => _paged;
  bool get hasMore => _more;
  int visibleCount = 0; int hiddenCount = 0;

  Future<void> startPaged({String search = '', bool? withImage}) async {
    _paged = true; _pagedQuery = search; _pagedWithImage = withImage; _more = true;
    _loaded = false; loadError = null;
    notifyListeners();
    try {
      final rows = await SupabaseService.fetchProductsPage(search: search, offset: 0, limit: pageSize, withImage: withImage);
      _items..clear()..addAll(rows.map(Product.fromJson));
      _more = rows.length >= pageSize;
      _loaded = true; _lastLoad = DateTime.now();
      final counts = await SupabaseService.countProductsByImage(search: search);
      visibleCount = counts[0]; hiddenCount = counts[1];
    } catch (e) {
      loadError = 'فشل جلب المنتجات: $e';
      debugPrint('Start paged products error: $e');
    }
    notifyListeners();
  }

  Future<void> nextPage() async {
    if (!_paged || !_more || _refreshing) return;
    _refreshing = true;
    try {
      final rows = await SupabaseService.fetchProductsPage(search: _pagedQuery, offset: _items.length, limit: pageSize, withImage: _pagedWithImage);
      final known = _items.map((p) => p.id).toSet();
      _items.addAll(rows.map(Product.fromJson).where((p) => !known.contains(p.id)));
      _more = rows.length >= pageSize;
    } catch (e) {
      debugPrint('Next products page error: $e');
    }
    _refreshing = false;
    notifyListeners();
  }

  Future<void> refreshPaged() => startPaged(search: _pagedQuery, withImage: _pagedWithImage);

  Future<void> load({bool force = false}) async {
    final now = DateTime.now();
    if (!force && _loaded && _items.isNotEmpty && _lastLoad != null && now.difference(_lastLoad!) < const Duration(minutes: 30)) { return; }
    _lastLoad = now;
    _paged = false;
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

  Future<void> searchProducts(String query) async { try { final rows = await SupabaseService.fetchProductsPage(search: query, offset: 0, limit: 200); _items..clear()..addAll(rows.map(Product.fromJson)); _loaded = true; _lastLoad = DateTime.now(); notifyListeners(); } catch (e) { debugPrint('Search products error: $e'); } }
  Future<void> loadMoreProducts() async { try { final rows = await SupabaseService.fetchProductsPage(offset: _items.length, limit: 200); final known = _items.map((p) => p.id).toSet(); _items.addAll(rows.map(Product.fromJson).where((p) => !known.contains(p.id))); notifyListeners(); } catch (e) { debugPrint('Load more products error: $e'); } }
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
