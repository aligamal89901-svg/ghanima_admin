import 'package:flutter/foundation.dart';
import '../models/offer_model.dart';
import '../services/supabase_service.dart';

class OffersController extends ChangeNotifier {
  final List<OfferModel> _items = [];
  bool _loaded = false;
  DateTime? _lastLoad;
  String? loadError;

  List<OfferModel> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    final now = DateTime.now();
    if (_loaded && _lastLoad != null && now.difference(_lastLoad!) < const Duration(seconds: 5)) return;
    _lastLoad = now;
    loadError = null;
    try {
      final rows = await SupabaseService.fetchOffers();
      _items.clear();
      final errors = <String>[];
      for (final row in rows) {
        try {
          final end = DateTime.parse(row['end_at'] as String);
          if (!end.isAfter(DateTime.now())) continue;
          _items.add(OfferModel.fromJson(row));
        } catch (e) {
          errors.add('${row['id']}: $e');
        }
      }
      loadError = errors.isEmpty ? null : 'تعذر قراءة ${errors.length} عرض — الأول: ${errors.first}';
      _loaded = true;
      notifyListeners();
    } catch (e) {
      loadError = 'فشل جلب العروض: $e';
      _loaded = false;
      _lastLoad = null;
      debugPrint('Offers load error: $e');
      notifyListeners();
    }
  }

  Future<void> add(OfferModel offer) async {
    try {
      await SupabaseService.insertOffer(offer.toJson());
      _items.insert(0, offer);
      _lastLoad = DateTime.now();
      notifyListeners();
    } catch (e) {
      loadError = 'فشل إضافة العرض: $e';
      notifyListeners();
    }
  }

  Future<void> update(OfferModel offer) async {
    try {
      await SupabaseService.updateOffer(offer.id, offer.toJson());
      final index = _items.indexWhere((o) => o.id == offer.id);
      if (index != -1) {
        _items[index] = offer;
        notifyListeners();
      }
    } catch (e) {
      loadError = 'فشل تعديل العرض: $e';
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    try {
      await SupabaseService.deleteOffer(id);
      _items.removeWhere((o) => o.id == id);
      notifyListeners();
    } catch (e) {
      loadError = 'فشل حذف العرض: $e';
      notifyListeners();
    }
  }

  String nextId() {
    return 'offer_${DateTime.now().millisecondsSinceEpoch}';
  }
}