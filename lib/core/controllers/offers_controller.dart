import 'package:flutter/foundation.dart';
import '../models/offer_model.dart';
import '../services/supabase_service.dart';

class OffersController extends ChangeNotifier {
  final List<OfferModel> _items = [];
  final List<OfferModel> _expired = [];
  bool _loaded = false;
  DateTime? _lastLoad;
  String? loadError;

  List<OfferModel> get items => List.unmodifiable(_items);
  List<OfferModel> get expired => List.unmodifiable(_expired);
  int get expiredCount => _expired.length;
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
      _expired.clear();
      final errors = <String>[];
      for (final row in rows) {
        try {
          final end = DateTime.parse(row['end_at'] as String);
          if (!end.isAfter(DateTime.now())) {
            _expired.add(OfferModel.fromJson(row));
            continue;
          }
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

  Future<String?> add(OfferModel offer) async {
    try {
      await SupabaseService.insertOffer(offer.toJson());
      _lastLoad = null;
      _loaded = false;
      await load();
      return null;
    } catch (e) {
      loadError = 'فشل إضافة العرض: $e';
      notifyListeners();
      return _friendly(e);
    }
  }

  Future<String?> update(OfferModel offer) async {
    try {
      await SupabaseService.updateOffer(offer.id, offer.toJson());
      final index = _items.indexWhere((o) => o.id == offer.id);
      if (index != -1) _items[index] = offer;
      _lastLoad = null;
      _loaded = false;
      await load();
      return null;
    } catch (e) {
      loadError = 'فشل تعديل العرض: $e';
      notifyListeners();
      return _friendly(e);
    }
  }

  String _friendly(Object e) {
    final raw = e.toString();
    if (raw.contains('null value in column "id"')) {
      return 'قاعدة البيانات لم تستلم معرّف العرض — حدّث تطبيق الإدارة لآخر نسخة ثم أعد المحاولة.';
    }
    if (raw.contains('duplicate key')) return 'هذا العرض موجود مسبقاً، حدّث الصفحة وأعد المحاولة.';
    if (raw.contains('SocketException') || raw.contains('Failed host lookup')) return 'تعذّر الاتصال بالإنترنت، تحقق من الشبكة وأعد المحاولة.';
    return 'لم يُحفظ العرض: $raw';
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