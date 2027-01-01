import 'package:flutter/foundation.dart';
import '../models/order_model.dart';
import '../models/driver_model.dart';
import '../models/product_model.dart';
import '../services/supabase_service.dart';
import '../data/admin_defaults.dart';

class OrdersController extends ChangeNotifier {
  final List<OrderModel> _items = [];
  final Map<String, Driver> _driversMap = {};
  bool _loaded = false;
  bool _refreshing = false;
  DateTime? _driversAt;
  final Map<String, Map<String, dynamic>> _productCache = {};

  List<OrderModel> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    await _rebuild();
    _loaded = true;
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await _rebuild();
      _loaded = true;
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _rebuild() async {
    try {
      final driversMap = <String, Driver>{};
  if (_driversMap.isNotEmpty && _driversAt != null && DateTime.now().difference(_driversAt!) < const Duration(minutes: 10)) { driversMap.addAll(_driversMap); } else { final driversData = await SupabaseService.fetchDrivers().timeout(const Duration(seconds: 20)); for (final d in driversData) { final driver = Driver.fromJson(d); driversMap[driver.id] = driver; } _driversAt = DateTime.now(); }

      final ordersData = await SupabaseService.fetchOrders().timeout(
        const Duration(seconds: 20),
      );
      final itemsData = await SupabaseService.fetchOrderItems().timeout(
        const Duration(seconds: 20),
      );
      final neededIds = <String>{for (final i in itemsData) i['product_id'] as String};
  final missingIds = neededIds.where((id) => !_productCache.containsKey(id)).toList();
  if (missingIds.isNotEmpty) { final fetched = await SupabaseService.fetchProductsByIds(missingIds).timeout(const Duration(seconds: 20)); for (final p in fetched) { _productCache[p['id'] as String] = p; } }
  final productsMap = _productCache;

      final itemsByOrder = <String, List<Map<String, dynamic>>>{};
      for (final item in itemsData) {
        final orderId = item['order_id'] as String;
        itemsByOrder.putIfAbsent(orderId, () => []).add(item);
      }

      final built = <OrderModel>[];
      for (final orderRow in ordersData) {
        final orderId = orderRow['id'] as String;
        final orderItems = itemsByOrder[orderId] ?? [];

        final items = <OrderItem>[];
        for (final itemRow in orderItems) {
          final productId = itemRow['product_id'] as String;
          final productData = productsMap[productId];
          if (productData != null) {
            final product = AdminDefaults.products.firstWhere(
              (p) => p.id == productId,
              orElse: () => Product.fromJson(productData),
            );
            items.add(
              OrderItem(product: product, quantity: itemRow['quantity'] as int),
            );
          }
        }

        final driverId = orderRow['driver_id'] as String?;
        final driver = driverId != null ? driversMap[driverId] : null;

        built.add(
          OrderModel(
            id: orderId,
            items: items,
            total: (orderRow['total'] as num).toDouble(),
            createdAt: DateTime.parse(orderRow['created_at'] as String),
            customerName: orderRow['customer_name'] as String?,
            customerPhone: orderRow['customer_phone'] as String?,
            pickupLabel: orderRow['pickup_label'] as String?,
            note: orderRow['note'] as String?,
            receiptUrl: orderRow['receipt_url'] as String?,
            receiptName: orderRow['receipt_name'] as String?,
            paymentCurrency: orderRow['payment_currency'] as String?,
            paymentStatus: orderRow['payment_status'] as String?,
            driverId: driverId,
            driverName: driver?.name,
            deliveryFee: driver?.deliveryFee,
            customAddress: orderRow['custom_address'] as String?,
            latitude: (orderRow['latitude'] as num?)?.toDouble(),
            longitude: (orderRow['longitude'] as num?)?.toDouble(),
            status: OrderStatus.values.firstWhere(
              (s) => s.name == orderRow['status'],
              orElse: () => OrderStatus.received,
            ),
          ),
        );
      }

      _driversMap
        ..clear()
        ..addAll(driversMap);
      _items
        ..clear()
        ..addAll(built);
      notifyListeners();
    } catch (e) {
      debugPrint('Load orders from Supabase error: $e');
    }
  }

  Future<void> advance(OrderModel order) async {
    order.advanceStatus();
    notifyListeners();
    try {
      await SupabaseService.updateOrderStatus(order.id, order.status.name);
    } catch (e) {
      debugPrint('Update order status error: $e');
    }
  }

  Future<void> cancel(OrderModel order) async {
    if (!order.cancellable) return;
    order.status = OrderStatus.cancelled;
    notifyListeners();
    try {
      await SupabaseService.updateOrderStatus(order.id, order.status.name);
    } catch (e) {
      debugPrint('Cancel order error: $e');
    }
  }
}
