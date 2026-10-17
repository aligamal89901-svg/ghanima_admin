import 'package:flutter/foundation.dart';
import '../models/driver_model.dart';
import '../services/supabase_service.dart';

class DriversController extends ChangeNotifier {
  final List<Driver> _items = [];
  bool _loaded = false;

  List<Driver> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    await refresh();
  }

  Future<void> refresh() async {
    try {
      final rows = await SupabaseService.fetchDrivers();
      _items.clear();
      _items.addAll(rows.map((r) => Driver.fromJson(r)));
      _loaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Load drivers error: $e');
    }
  }

  Future<void> add(Driver driver) async {
    try {
      await SupabaseService.insertDriver(driver.toJson());
      await refresh();
    } catch (e) {
      debugPrint('Add driver error: $e');
    }
  }

  Future<void> update(Driver driver) async {
    try {
      await SupabaseService.updateDriver(driver.id, driver.toJson());
      await refresh();
    } catch (e) {
      debugPrint('Update driver error: $e');
    }
  }

  Future<void> delete(String id) async {
    try {
      await SupabaseService.deleteDriver(id);
      await refresh();
    } catch (e) {
      debugPrint('Delete driver error: $e');
    }
  }

  String nextId() => 'd${DateTime.now().millisecondsSinceEpoch}';
}