import 'package:flutter/foundation.dart';
import '../models/order_model.dart';
import '../services/storage_service.dart';

class OrdersController extends ChangeNotifier {
  final List<OrderModel> _items = [];
  bool _loaded = false;

  List<OrderModel> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    _items.addAll(await StorageService.loadOrders());
    _loaded = true;
    notifyListeners();
  }

  Future<void> advance(OrderModel order) async {
    order.advanceStatus();
    notifyListeners();
    await StorageService.saveOrders(_items);
  }

  Future<void> cancel(OrderModel order) async {
    if (!order.cancellable) return;
    order.status = OrderStatus.cancelled;
    notifyListeners();
    await StorageService.saveOrders(_items);
  }
}