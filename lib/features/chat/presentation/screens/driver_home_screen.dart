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
import 'driver_archive_screen.dart';
import 'driver_login_screen.dart';
import '../../../../core/utils/format.dart';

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
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _load());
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
        final orderRow = await SupabaseService.fetchOrderById(d.orderId);
        if (orderRow != null) _orders[d.orderId] = orderRow;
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

  List<Delivery> get _pending {
    return _deliveries.where((d) {
      final s = _orders[d.orderId]?['status'] as String?;
      return s != 'completed' && s != 'cancelled';
    }).toList();
  }

  Future<void> _advanceDelivery(Delivery delivery) async {
    final freshOrder = await SupabaseService.fetchOrderById(delivery.orderId);
    if (!mounted) return;
    if (freshOrder == null) return;
    _orders[delivery.orderId] = freshOrder;

    final currentStatus = freshOrder['status'] as String? ?? 'received';
    String nextStatus = '';
    String nextLabel = '';

    switch (currentStatus) {
      case 'received':
        nextStatus = 'reviewing';
        nextLabel = 'قيد المراجعة';
        break;
      case 'reviewing':
        nextStatus = 'preparing';
        nextLabel = 'جاري التجهيز';
        break;
      case 'preparing':
        nextStatus = 'ready';
        nextLabel = 'جاهز للتسليم';
        break;
      case 'ready':
        nextStatus = 'completed';
        nextLabel = 'مكتمل';
        break;
      default:
        return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تأكيد تغيير الحالة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text('تغيير حالة الطلب إلى "$nextLabel"؟', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (confirm != true) return;

    try {
      await SupabaseService.updateOrderStatus(delivery.orderId, nextStatus);
      await _load();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF2E9E63),
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(milliseconds: 1500),
            content: Text(
              'تم تغيير الحالة إلى "$nextLabel"',
              style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل تغيير الحالة: $e')),
      );
    }
  }

  Future<void> _switchNumber() async {
    await DriverSession.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => DriverLoginScreen(
          products: widget.products,
          orders: widget.orders,
          settings: widget.settings,
          offers: widget.offers,
          drivers: widget.drivers,
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await DriverSession.logout();
    if (!mounted) return;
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
  }

  void _confirmLeave(VoidCallback action, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text(message, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              action();
            },
            child: const Text('تأكيد', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
          ),
        ],
      ),
    );
  }

  String _nextStatusLabel(String currentStatus) {
    switch (currentStatus) {
      case 'received': return 'قيد المراجعة';
      case 'reviewing': return 'جاري التجهيز';
      case 'preparing': return 'جاهز للتسليم';
      case 'ready': return 'مكتمل';
      default: return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pending;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('طلباتي المعلقة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            Text(widget.driver.name, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.archive_outlined, color: AppColors.primary),
            tooltip: 'الأرشيف — الطلبات المكتملة',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => DriverArchiveScreen(
                  driver: widget.driver,
                  products: widget.products,
                  orders: widget.orders,
                  settings: widget.settings,
                  offers: widget.offers,
                  drivers: widget.drivers,
                ),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.refresh, color: AppColors.primary), onPressed: _load),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            onSelected: (value) {
              if (value == 'switch') {
                _confirmLeave(_switchNumber, 'تغيير الرقم', 'ستخرج من جلست الحالية وتدخل برقم آخر.');
              } else if (value == 'logout') {
                _confirmLeave(_logout, 'خروج المندوب', 'ستعود إلى شاشة الدخول الرئيسية.');
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'switch', child: Text('تغيير الرقم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13))),
              PopupMenuItem(value: 'logout', child: Text('خروج', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13))),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : pending.isEmpty
              ? const Center(child: Text('لا توجد طلبات معلقة حاليًا.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: pending.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _card(pending[index]),
                ),
    );
  }

  Widget _card(Delivery d) {
    final order = _orders[d.orderId];
    final customerName = (order?['customer_name'] as String?) ?? 'عميل';
    final customerPhone = (order?['customer_phone'] as String?) ?? '';
    final total = double.tryParse(order?['total']?.toString() ?? '0') ?? 0.0;
    final orderStatus = (order?['status'] as String?) ?? 'received';
    final canAdvance = orderStatus == 'received' || orderStatus == 'reviewing' || orderStatus == 'preparing' || orderStatus == 'ready';
    final nextLabel = _nextStatusLabel(orderStatus);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    if (customerPhone.isNotEmpty)
                      Text(customerPhone, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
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
              Text('${total.toMoney()} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (canAdvance)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _advanceDelivery(d),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'التالي: $nextLabel',
                        style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              if (canAdvance && d.chatEnabled) const SizedBox(width: 8),
              if (d.chatEnabled && !d.ended)
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(deliveryId: d.id, meType: 'driver', meName: widget.driver.name),
                      ),
                    ),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFF2E9E63)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline, size: 16, color: Color(0xFF2E9E63)),
                          SizedBox(width: 6),
                          Text('محادثة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2E9E63))),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}