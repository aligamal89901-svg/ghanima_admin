import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/models/delivery_model.dart';
import '../../../../core/models/driver_model.dart';
import '../../../../core/services/driver_session.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/screens/admin_login_screen.dart';
import 'chat_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  final Driver driver;
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const DriverHomeScreen({
    super.key,
    required this.driver,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
  });

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  List<Delivery> _deliveries = [];
  final Map<String, Map<String, dynamic>> _orders = {};
  bool _loading = true;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await SupabaseService.fetchDeliveriesForDriver(widget.driver.id);
      final list = rows.map(Delivery.fromRow).toList();
      for (final d in list) {
        if (!_orders.containsKey(d.orderId)) {
          final orderRow = await SupabaseService.fetchOrderById(d.orderId);
          if (orderRow != null) _orders[d.orderId] = orderRow;
        }
      }
      if (!mounted) return;
      setState(() {
        _deliveries = list;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _logout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('خروج المندوب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: const Text('ستعود إلى شاشة دخول الإدارة.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              DriverSession.logout();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => AdminLoginScreen(
                    products: widget.products,
                    orders: widget.orders,
                    settings: widget.settings,
                    offers: widget.offers,
                    drivers: widget.drivers,
                  ),
                ),
              );
            },
            child: const Text('خروج', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('طلباتي كمندوب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            Text(widget.driver.name, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: AppColors.primary), onPressed: _load),
          IconButton(icon: const Icon(Icons.logout, color: AppColors.textSecondary), onPressed: _logout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _deliveries.isEmpty
              ? const Center(child: Text('لا توجد طلبات مكلفة لك حاليًا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _deliveries.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _card(_deliveries[index]),
                ),
    );
  }

  Widget _card(Delivery d) {
    final order = _orders[d.orderId];
    final customerName = (order?['customer_name'] as String?) ?? 'عميل';
    final total = double.tryParse((order?['total'] ?? 0).toString()) ?? 0;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ChatScreen(deliveryId: d.id, meType: 'driver', meName: widget.driver.name),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(customerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text(d.statusLabel, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.chat_bubble_outline, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  d.ended ? 'جلسة منتهية' : (d.chatEnabled ? 'محادثة مفتوحة' : 'المحادثة تفتح عند الجهوزية'),
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: d.ended ? const Color(0xFFD32F2F) : (d.chatEnabled ? const Color(0xFF2E9E63) : AppColors.textSecondary)),
                ),
                const Spacer(),
                Text('${total.toStringAsFixed(2)} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}