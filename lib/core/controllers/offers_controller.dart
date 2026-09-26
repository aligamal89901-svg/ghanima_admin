import 'package:flutter/foundation.dart';
import '../models/offer_model.dart';
import '../services/storage_service.dart';

class OffersController extends ChangeNotifier {
  final List<OfferModel> _items = [];
  bool _loaded = false;

  List<OfferModel> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    _items.addAll(await StorageService.loadOffers());
    _loaded = true;
    notifyListeners();
  }

  Future<void> add(OfferModel offer) async {
    _items.add(offer);
    notifyListeners();
    await StorageService.saveOffers(_items);
  }

  Future<void> update(OfferModel offer) async {
    final index = _items.indexWhere((o) => o.id == offer.id);
    if (index == -1) return;
    _items[index] = offer;
    notifyListeners();
    await StorageService.saveOffers(_items);
  }

  Future<void> delete(String id) async {
    _items.removeWhere((o) => o.id == id);
    notifyListeners();
    await StorageService.saveOffers(_items);
  }

  String nextId() => 'o${DateTime.now().millisecondsSinceEpoch}';
}