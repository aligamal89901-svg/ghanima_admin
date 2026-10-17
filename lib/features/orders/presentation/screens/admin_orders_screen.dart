import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../drivers/presentation/screens/admin_drivers_screen.dart';
import '../../../offers/presentation/screens/admin_offers_screen.dart';
import '../../../products/presentation/screens/admin_products_screen.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';

class AdminOrdersScreen extends StatelessWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const AdminOrdersScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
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

  void _openDetails(BuildContext context, OrderModel order) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'تفاصيل الطلب ${order.id}',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (order.customerName != null ||
                order.customerPhone != null ||
                order.pickupLabel != null ||
                order.isDelivery) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  children: [
                    if (order.customerName != null)
                      _infoRow('العميل', order.customerName!),
                    if (order.customerName != null && order.customerPhone != null)
                      const Divider(height: 16),
                    if (order.customerPhone != null)
                      _infoRow('الجوال', order.customerPhone!, ltr: true),
                    if (order.customerPhone != null && order.pickupLabel != null)
                      const Divider(height: 16),
                    if (order.pickupLabel != null)
                      _infoRow('فترة الاستلام', order.pickupLabel!),
                    if (order.isDelivery) ...[
                      const Divider(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E9E63).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF2E9E63).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.delivery_dining,
                                  size: 18,
                                  color: Color(0xFF2E9E63),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'طلب توصيل',
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2E9E63),
                                  ),
                                ),
                                const Spacer(),
                                if (order.deliveryFee != null)
                                  Text(
                                    '+${order.deliveryFee!.toStringAsFixed(0)} ر.ي',
                                    style: const TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2E9E63),
                                    ),
                                  ),
                              ],
                            ),
                            if (order.driverName != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'المندوب: ${order.driverName}',
                                style: const TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                            if (order.customAddress != null &&
                                order.customAddress!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'العنوان: ${order.customAddress}',
                                style: const TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            if (order.latitude != null && order.longitude != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'الموقع: ${order.latitude!.toStringAsFixed(5)}, ${order.longitude!.toStringAsFixed(5)}',
                                style: const TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (order.note != null && order.note!.isNotEmpty) ...[
                      const Divider(height: 16),
                      _infoRow('ملاحظة', order.note!),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.product.name} × ${item.quantity}',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${(item.product.price * item.quantity).toStringAsFixed(2)} ${AppConstants.currency}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'الإجمالي',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${order.total.toStringAsFixed(2)} ${AppConstants.currency}',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool ltr = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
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
            icon: const Icon(Icons.refresh_outlined, color: AppColors.primary),
            tooltip: 'تحديث',
            onPressed: () => orders.refresh(),
          ),
          IconButton(
            icon: const Icon(Icons.delivery_dining_outlined, color: AppColors.primary),
            tooltip: 'المندوبين',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AdminDriversScreen(drivers: drivers),
              ),
            ),
          ),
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
      onTap: () => _openDetails(context, order),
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
                if (order.isDelivery) ...[
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E9E63).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delivery_dining,
                      size: 16,
                      color: Color(0xFF2E9E63),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
            if (order.isDelivery && order.driverName != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'المندوب: ${order.driverName}',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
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