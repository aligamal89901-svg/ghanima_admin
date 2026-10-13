import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../offers/presentation/screens/admin_offers_screen.dart';
import 'admin_order_details_screen.dart';
import '../../../products/presentation/screens/admin_products_screen.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';

class AdminOrdersScreen extends StatelessWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;

  const AdminOrdersScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
  });

  String _dateLabel(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} · $hour:$minute';
  }

  String _nextLabel(OrderModel order) {
    switch (order.status) {
      case OrderStatus.received:
        return orderStatusLabel(OrderStatus.reviewing);
      case OrderStatus.reviewing:
        return orderStatusLabel(OrderStatus.preparing);
      case OrderStatus.preparing:
        return orderStatusLabel(OrderStatus.ready);
      case OrderStatus.ready:
        return orderStatusLabel(OrderStatus.completed);
      case OrderStatus.completed:
      case OrderStatus.cancelled:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'الطلبات الواردة',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.local_offer_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AdminOffersScreen(
                  products: products,
                  orders: orders,
                  settings: settings,
                  offers: offers,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AdminProductsScreen(
                  products: products,
                  orders: orders,
                  settings: settings,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AdminSettingsScreen(
                  products: products,
                  orders: orders,
                  settings: settings,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: orders,
        builder: (context, child) {
          final items = orders.items;
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد طلبات واردة بعد.',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _buildCard(context, items[index]),
          );
        },
      ),
    );
  }

  Widget _buildCard(BuildContext context, OrderModel order) {
    final statusColor = orderStatusColor(order.status);
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              AdminOrderDetailsScreen(order: order, orders: orders),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.customerName ?? order.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    orderStatusLabel(order.status),
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  _dateLabel(order.createdAt),
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '• ${order.itemCount} صنف',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${order.total.toStringAsFixed(2)} ${AppConstants.currency}',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            if (order.advanceable || order.cancellable) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (order.advanceable)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => orders.advance(order),
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'التالي: ${_nextLabel(order)}',
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (order.advanceable && order.cancellable)
                    const SizedBox(width: 8),
                  if (order.cancellable)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => orders.cancel(order),
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFD32F2F)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'إلغاء',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD32F2F),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}