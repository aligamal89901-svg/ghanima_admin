import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/branch_filter.dart';
import '../../../../core/ledger_session.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../admin_tools/admin_ui.dart';
import '../../../../core/widgets/receipt_tile.dart';

class StoreOrdersScreen extends StatefulWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const StoreOrdersScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
  });

  @override
  State<StoreOrdersScreen> createState() => _StoreOrdersScreenState();
}

class _StoreOrdersScreenState extends State<StoreOrdersScreen> {
  Timer? _poll;
  final _c = Supabase.instance.client;
  final Map<String, List<Map<String, dynamic>>> _rawItems = {};
  final Map<String, Map<String, int>> _avail = {};
  final Map<String, String> _pay = {};
  final Set<String> _prepOpen = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.orders.refresh();
    _poll = Timer.periodic(const Duration(seconds: 20),
      (_) => widget.orders.refresh(),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _ensureRaw(OrderModel order) async {
    if (_rawItems.containsKey(order.id)) return;
    try {
      final r = await _c.from('order_items').select().eq('order_id', order.id);
      final rows = List<Map<String, dynamic>>.from(r);
      setState(() {
        _rawItems[order.id] = rows;
        _avail[order.id] = {
          for (final x in rows)
            x['id'].toString(): ((x['available_qty'] ?? x['quantity']) as num)
                .toInt(),
        };
        _pay[order.id] = 'cash';
      });
    } catch (_) {}
  }

  Future<void> _saveAvailability(OrderModel order) async {
    final rows = _rawItems[order.id] ?? [];
    final avail = _avail[order.id] ?? {};
    for (final x in rows) {
      final q = avail[x['id'].toString()] ?? 0;
      final orig = (x['quantity'] as num).toInt();
      await _c
          .from('order_items')
          .update({
            'available_qty': q,
            'item_status': q == 0
                ? 'missing'
                : (q < orig ? 'partial' : 'available'),
          })
          .eq('id', x['id'].toString());
    }
    if (mounted) AdminUi.toast(context, 'حُدّثت الكميات — وصلت للعميل لحظياً');
  }

  Future<void> _complete(OrderModel order) async {
    setState(() => _busy = true);
    final rows = _rawItems[order.id] ?? [];
    final avail = _avail[order.id] ?? {};
    double total = 0;
    final invItems = <Map<String, dynamic>>[];
    for (final x in rows) {
      final q = avail[x['id'].toString()] ?? 0;
      final price = (x['product_price'] as num).toDouble();
      final line = price * q;
      total += line;
      final orig = (x['quantity'] as num).toInt();
      await _c
          .from('order_items')
          .update({
            'available_qty': q,
            'item_status': q == 0
                ? 'missing'
                : (q < orig ? 'partial' : 'available'),
          })
          .eq('id', x['id'].toString());
      if (q > 0)
        invItems.add({'name': x['product_name'], 'qty': q, 'line_total': line});
    }
    final pay = _pay[order.id] ?? 'cash';
    final now = DateTime.now();
    final cust = await _c
        .from('orders')
        .select('customer_device_id')
        .eq('id', order.id)
        .maybeSingle();
    if (pay == 'credit' && cust?['customer_device_id'] != null) {
      final codeOk = await LedgerSession.ensureCode(context, BranchFilter.selectedId);
      if (!codeOk) {
        if (mounted) {
          AdminUi.toast(context, 'لم يُكتمل الطلب — البيع الآجل يحتاج كود دفتر المحل');
          setState(() => _busy = false);
        }
        return;
      }
    }
    await _c
        .from('orders')
        .update({
          'status': 'completed',
          'total': total,
          'payment_method': pay,
          'updated_at': now.toIso8601String(),
        })
        .eq('id', order.id);
    await _c.from('invoices').upsert({
      'id': 'INV-${order.id}',
      'order_id': order.id,
      'device_id': cust?['customer_device_id'],
      'payment_method': pay,
      'payload': {
        'store_name': AppConstants.storeName,
        'date':
            '${now.year}/${now.month}/${now.day} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
        'customer': order.customerName ?? '',
        'items': invItems,
        'total': total,
      },
    });
    if (pay == 'credit' && cust?['customer_device_id'] != null) {
      final logged = await LedgerSession.addEntry(
        branch: BranchFilter.selectedId,
        device: cust!['customer_device_id'] as String,
        amount: total,
        kind: 'charge',
        note: 'فاتورة ${order.id}',
        order: order.id,
      );
      if (!logged && mounted) {
        AdminUi.toast(context, 'أُصدرت الفاتورة لكن حركة الآجل لم تُسجَّل — افتح دفتر الحساب وسجّلها');
      }
    }
    widget.orders.refresh();
    if (mounted) {
      AdminUi.toast(context, 'اكتمل التجهيز وأُرسلت الفاتورة النهائية للعميل');
      setState(() {
        _busy = false;
        _prepOpen.remove(order.id);
      });
    }
  }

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
        title: Text(
          'طلبات الاستلام من المتجر',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_outlined, color: AppColors.primary),
            onPressed: () => widget.orders.refresh(),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.orders,
        builder: (context, child) {
          final pickupOrders = widget.orders.items
              .where((o) => !o.isDelivery)
              .toList();
          if (pickupOrders.isEmpty) {
            return AdminUi.empty(
              Icons.inbox_outlined,
              'لا طلبات استلام واردة',
              'ستظهر الطلبات هنا لحظة وصولها',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: pickupOrders.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _buildCard(context, pickupOrders[index]),
          );
        },
      ),
    );
  }

  Widget _buildCard(BuildContext context, OrderModel order) {
    final statusColor = orderStatusColor(order.status);
    final prepOpen = _prepOpen.contains(order.id);
    final rows = _rawItems[order.id] ?? [];
    final avail = _avail[order.id] ?? {};
    final canPrep =
        order.status != OrderStatus.completed &&
        order.status != OrderStatus.cancelled;
    return Container(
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
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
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
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '• ${order.itemCount} صنف',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${order.total.toStringAsFixed(2)} ${AppConstants.currency}',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (order.receiptUrl != null && order.receiptUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            ReceiptTile(url: order.receiptUrl!, name: order.receiptName, currency: order.paymentCurrency),
          ],
          if (canPrep) ...[
            const SizedBox(height: 10),
            AdminUi.ghostButton(
              label: prepOpen ? 'إغلاق لوحة التجهيز' : 'لوحة التجهيز والفاتورة',
              onTap: () async {
                await _ensureRaw(order);
                setState(
                  () => prepOpen
                      ? _prepOpen.remove(order.id)
                      : _prepOpen.add(order.id),
                );
              },
            ),
          ],
          if (prepOpen && rows.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final x in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AdminUi.card(
                  tint: AppColors.background,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              x['product_name'] as String,
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'طلب العميل: ${x['quantity']}',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 22,
                        ),
                        color: AppColors.textSecondary,
                        onPressed: () => setState(
                          () => avail[x['id'].toString()] =
                              ((avail[x['id'].toString()] ?? 0) - 1).clamp(
                                0,
                                999,
                              ),
                        ),
                      ),
                      Text(
                        '${avail[x['id'].toString()] ?? 0}',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 22,
                        ),
                        color: AppColors.primary,
                        onPressed: () => setState(
                          () => avail[x['id'].toString()] =
                              ((avail[x['id'].toString()] ?? 0) + 1).clamp(
                                0,
                                999,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: AdminUi.ghostButton(
                    label: 'حفظ التحديثات للعميل',
                    onTap: () => _saveAvailability(order),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _pay[order.id] ?? 'cash',
              decoration: const InputDecoration(
                labelText: 'طريقة الدفع',
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'cash',
                  child: Text('نقداً عند الاستلام'),
                ),
                DropdownMenuItem(value: 'deposit', child: Text('إيداع بنكي')),
                DropdownMenuItem(
                  value: 'credit',
                  child: Text('على الحساب (آجل موثق)'),
                ),
              ],
              onChanged: (v) => setState(() => _pay[order.id] = v ?? 'cash'),
            ),
            const SizedBox(height: 10),
            AdminUi.primaryButton(
              label: 'اكتمل التجهيز — إصدار الفاتورة النهائية',
              icon: Icons.receipt_long_rounded,
              busy: _busy,
              onTap: () => _complete(order),
            ),
          ],
          if (order.advanceable || order.cancellable) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (order.advanceable)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => widget.orders.advance(order),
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
                      onTap: () => widget.orders.cancel(order),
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
    );
  }
}
