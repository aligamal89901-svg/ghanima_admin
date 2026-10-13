import 'package:flutter/foundation.dart';
import '../models/offer_model.dart';
import '../services/supabase_service.dart';

class OffersController extends ChangeNotifier {
  final List<OfferModel> _items = [];

  List<OfferModel> get items => List.unmodifiable(_items);

  int get count => _items.length;

  Future<void> load() async {
    try {
      final rows = await SupabaseService.fetchOffers();
      _items.clear();
      for (final row in rows) {
        _items.add(OfferModel.fromJson(row));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Offers load error: $e');
    }
  }

  Future<void> add(OfferModel offer) async {
    await SupabaseService.insertOffer(offer.toJson());
    _items.insert(0, offer);
    notifyListeners();
  }

  Future<void> update(OfferModel offer) async {
    await SupabaseService.updateOffer(offer.id, offer.toJson());
    final index = _items.indexWhere((o) => o.id == offer.id);
    if (index != -1) {
      _items[index] = offer;
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    await SupabaseService.deleteOffer(id);
    _items.removeWhere((o) => o.id == id);
    notifyListeners();
  }

  String nextId() {
    return 'offer_${DateTime.now().millisecondsSinceEpoch}';
  }
}