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
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import 'chat_screen.dart';
import '../../../../core/utils/format.dart';

class DriverArchiveScreen extends StatefulWidget {
  final Driver driver;
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const DriverArchiveScreen({
    super.key,
    required this.driver,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
  });

  @override
  State<DriverArchiveScreen> createState() => _DriverArchiveScreenState();
}

class _DriverArchiveScreenState extends State<DriverArchiveScreen> {
  List<Delivery> _deliveries = [];
  final Map<String, Map<String, dynamic>> _orders = {};
  bool _loading = true;
  bool _selecting = false;
  final Set<String> _selected = {};
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _load());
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
        _selected.removeWhere((id) => !_archived.any((d) => d.orderId == id));
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Delivery> get _archived {
    return _deliveries.where((d) {
      final s = _orders[d.orderId]?['status'] as String?;
      return s == 'completed' || s == 'cancelled';
    }).toList();
  }

  Future<bool> _confirm(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text(message, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حذف نهائي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _deleteOrders(List<String> orderIds) async {
    if (orderIds.isEmpty) return;
    final ok = await _confirm(
      'حذف الطلبات',
      'سيتم حذف ${orderIds.length} طلب نهائيًا من قاعدة البيانات مع رسائله ومحادثاته. لا يمكن التراجع.',
    );
    if (!ok) return;
    try {
      for (final id in orderIds) {
        await SupabaseService.deleteOrderPermanent(id);
      }
      _selected.clear();
      _selecting = false;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم الحذف النهائي.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل الحذف: $e')),
      );
    }
  }

  Future<void> _openDetails(Delivery d) async {
    final order = _orders[d.orderId];
    if (order == null) return;
    final allItems = await SupabaseService.fetchOrderItems();
    final items = allItems.where((r) => r['order_id'] == d.orderId).toList();
    if (!mounted) return;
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
                decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('تفاصيل الطلب ${d.orderId}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            _infoRow('العميل', (order['customer_name'] as String?) ?? 'عميل'),
            const Divider(height: 16),
            _infoRow('الجوال', (order['customer_phone'] as String?) ?? '', ltr: true),
            const Divider(height: 16),
            _infoRow('الحالة', (order['status'] as String?) ?? ''),
            if ((order['note'] as String?)?.isNotEmpty == true) ...[
              const Divider(height: 16),
              _infoRow('ملاحظة', order['note'] as String),
            ],
            const SizedBox(height: 12),
            for (final r in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text('${r['product_name']} × ${r['quantity']}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textPrimary))),
                    Text('${(double.tryParse(r['product_price'].toString()) ?? 0) * ((r['quantity'] as num).toInt())} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('الإجمالي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                Text('${(double.tryParse(order['total'].toString()) ?? 0).toMoney()} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(deliveryId: d.id, meType: 'driver', meName: widget.driver.name),
                  ),
                );
              },
              child: Container(
                height: 46,
                decoration: BoxDecoration(border: Border.all(color: AppColors.primary), borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: const Text('عرض المحادثة (للقراءة فقط)', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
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
        Text(label, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary)),
        Flexible(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
              textAlign: TextAlign.end,
              style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final archived = _archived;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          _selecting ? 'محدد: ${_selected.length}' : 'الأرشيف — المكتملة',
          style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        actions: [
          if (_selecting) ...[
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFD32F2F)),
              tooltip: 'حذف المحدد',
              onPressed: _selected.isEmpty ? null : () => _deleteOrders(_selected.toList()),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              tooltip: 'إلغاء التحديد',
              onPressed: () => setState(() {
                _selecting = false;
                _selected.clear();
              }),
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.checklist_outlined, color: AppColors.primary),
              tooltip: 'تحديد متعدد',
              onPressed: archived.isEmpty ? null : () => setState(() => _selecting = true),
            ),
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: Color(0xFFD32F2F)),
              tooltip: 'حذف الكل',
              onPressed: archived.isEmpty ? null : () => _deleteOrders(archived.map((d) => d.orderId).toList()),
            ),
            IconButton(icon: const Icon(Icons.refresh, color: AppColors.primary), onPressed: _load),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : archived.isEmpty
              ? const Center(child: Text('لا توجد طلبات مكتملة في الأرشيف.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: archived.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _card(archived[index]),
                ),
    );
  }

  Widget _card(Delivery d) {
    final order = _orders[d.orderId];
    final customerName = (order?['customer_name'] as String?) ?? 'عميل';
    final total = double.tryParse(order?['total']?.toString() ?? '0') ?? 0.0;
    final status = (order?['status'] as String?) ?? 'completed';
    final isSelected = _selected.contains(d.orderId);

    return GestureDetector(
      onTap: () {
        if (_selecting) {
          setState(() {
            if (isSelected) {
              _selected.remove(d.orderId);
            } else {
              _selected.add(d.orderId);
            }
          });
        } else {
          _openDetails(d);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.06) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.divider),
        ),
        child: Row(
          children: [
            if (_selecting)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Icon(
                  isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.primary : AppColors.divider,
                  size: 22,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(customerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    status == 'cancelled' ? 'ملغي' : 'تم التسليم',
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: status == 'cancelled' ? const Color(0xFFD32F2F) : const Color(0xFF2E9E63)),
                  ),
                ],
              ),
            ),
            Text('${total.toMoney()} ${AppConstants.currency}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
            if (!_selecting) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _deleteOrders([d.orderId]),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: const Color(0xFFD32F2F).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFD32F2F)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}