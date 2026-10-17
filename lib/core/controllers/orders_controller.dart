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

  List<OrderModel> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) return;
    
    try {
      // جلب بيانات المندوبين أولاً
      final driversData = await SupabaseService.fetchDrivers();
      _driversMap.clear();
      for (final d in driversData) {
        final driver = Driver.fromJson(d);
        _driversMap[driver.id] = driver;
      }

      // جلب الطلبات من Supabase
      final ordersData = await SupabaseService.fetchOrders();
      final itemsData = await SupabaseService.fetchOrderItems();

      // تجميع العناصر حسب الطلب
      final itemsByOrder = <String, List<Map<String, dynamic>>>{};
      for (final item in itemsData) {
        final orderId = item['order_id'] as String;
        itemsByOrder.putIfAbsent(orderId, () => []).add(item);
      }

      // بناء قائمة الطلبات
      _items.clear();
      for (final orderRow in ordersData) {
        final orderId = orderRow['id'] as String;
        final orderItems = itemsByOrder[orderId] ?? [];

        // جلب تفاصيل المنتجات من قائمة المنتجات الموجودة
        final products = await SupabaseService.fetchProducts();
        final productsMap = {for (final p in products) p['id'] as String: p};

        final items = <OrderItem>[];
        for (final itemRow in orderItems) {
          final productId = itemRow['product_id'] as String;
          final productData = productsMap[productId];
          if (productData != null) {
            final product = AdminDefaults.products.firstWhere(
              (p) => p.id == productId,
              orElse: () => Product.fromJson(productData),
            );
            items.add(OrderItem(
              product: product,
              quantity: itemRow['quantity'] as int,
            ));
          }
        }

        final driverId = orderRow['driver_id'] as String?;
        final driver = driverId != null ? _driversMap[driverId] : null;

        _items.add(OrderModel(
          id: orderId,
          items: items,
          total: (orderRow['total'] as num).toDouble(),
          createdAt: DateTime.parse(orderRow['created_at'] as String),
          customerName: orderRow['customer_name'] as String?,
          customerPhone: orderRow['customer_phone'] as String?,
          pickupLabel: orderRow['pickup_label'] as String?,
          note: orderRow['note'] as String?,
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
        ));
      }

      _loaded = true;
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

  Future<void> refresh() async {
    _loaded = false;
    _items.clear();
    await load();
  }
}