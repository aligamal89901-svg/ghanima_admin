import 'package:flutter/foundation.dart';
import '../models/order_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class OrdersController extends ChangeNotifier {
  final List<OrderModel> _items = [];
  bool _loaded = false;

  List<OrderModel> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    try {
      final orderRows = await SupabaseService.fetchOrders();
      if (orderRows.isEmpty) {
        final local = await StorageService.loadOrders();
        if (local.isNotEmpty) {
          for (final o in local) {
            await SupabaseService.insertOrder(o.toRow(), o.itemsToRows());
          }
          _items.addAll(local);
        }
      } else {
        final itemRows = await SupabaseService.fetchOrderItems();
        final byOrder = <String, List<Map<String, dynamic>>>{};
        for (final r in itemRows) {
          final key = r['order_id'] as String;
          byOrder.putIfAbsent(key, () => []).add(r);
        }
        _items.clear();
        for (final row in orderRows) {
          _items.add(OrderModel.fromRow(row, byOrder[row['id']] ?? const []));
        }
      }
    } catch (e) {
      debugPrint('Orders load error: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> advance(OrderModel order) async {
    order.advanceStatus();
    notifyListeners();
    try {
      await SupabaseService.updateOrderStatus(order.id, order.status.name);
    } catch (e) {
      debugPrint('Order advance error: $e');
    }
  }

  Future<void> cancel(OrderModel order) async {
    if (!order.cancellable) return;
    order.status = OrderStatus.cancelled;
    notifyListeners();
    try {
      await SupabaseService.updateOrderStatus(order.id, order.status.name);
    } catch (e) {
      debugPrint('Order cancel error: $e');
    }
  }
}
