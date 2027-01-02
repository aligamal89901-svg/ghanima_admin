import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/branch_filter.dart';
import '../../../../core/ledger_session.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../admin_tools/admin_ui.dart';

class AdminOrderDetailsScreen extends StatefulWidget {
  final OrderModel order;
  final OrdersController orders;

  const AdminOrderDetailsScreen({
    super.key,
    required this.order,
    required this.orders,
  });

  @override
  State<AdminOrderDetailsScreen> createState() => _AdminOrderDetailsScreenState();
}

class _AdminOrderDetailsScreenState extends State<AdminOrderDetailsScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, dynamic>> _rows = [];
  final Map<String, int> _avail = {};
  String _pay = 'cash';
  bool _loaded = false;
  bool _prepOpen = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _c.from('order_items').select().eq('order_id', widget.order.id);
      final rows = List<Map<String, dynamic>>.from(r);
      if (mounted) {
        setState(() {
          _rows = rows;
          for (final x in rows) {
            _avail[x['id'] as String] = ((x['available_qty'] ?? x['quantity']) as num).toInt();
          }
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _saveAvailability() async {
    for (final x in _rows) {
      final q = _avail[x['id'] as String] ?? 0;
      final orig = (x['quantity'] as num).toInt();
      await _c.from('order_items').update({'available_qty': q, 'item_status': q == 0 ? 'missing' : (q < orig ? 'partial' : 'available')}).eq('id', x['id'] as String);
    }
    if (mounted) AdminUi.toast(context, 'حُدّثت الكميات — وصلت للعميل لحظياً');
  }

  Future<void> _complete(OrderModel current) async {
    setState(() => _busy = true);
    double total = 0;
    final invItems = <Map<String, dynamic>>[];
    for (final x in _rows) {
      final q = _avail[x['id'] as String] ?? 0;
      final price = (x['product_price'] as num).toDouble();
      final line = price * q;
      total += line;
      final orig = (x['quantity'] as num).toInt();
      await _c.from('order_items').update({'available_qty': q, 'item_status': q == 0 ? 'missing' : (q < orig ? 'partial' : 'available')}).eq('id', x['id'] as String);
      if (q > 0) invItems.add({'name': x['product_name'], 'qty': q, 'line_total': line});
    }
    final now = DateTime.now();
    final cust = await _c.from('orders').select('customer_device_id').eq('id', current.id).maybeSingle();
    if (_pay == 'credit' && cust?['customer_device_id'] != null) {
      final codeOk = await LedgerSession.ensureCode(context, BranchFilter.selectedId);
      if (!codeOk) {
        if (mounted) {
          AdminUi.toast(context, 'لم يُكتمل الطلب — البيع الآجل يحتاج كود دفتر المحل');
          setState(() => _busy = false);
        }
        return;
      }
    }
    await _c.from('orders').update({'status': 'completed', 'total': total, 'payment_method': _pay, 'updated_at': now.toIso8601String()}).eq('id', current.id);
    await _c.from('invoices').upsert({
      'id': 'INV-${current.id}',
      'order_id': current.id,
      'device_id': cust?['customer_device_id'],
      'payment_method': _pay,
      'payload': {
        'store_name': AppConstants.storeName,
        'date': '${now.year}/${now.month}/${now.day} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
        'customer': current.customerName ?? '',
        'items': invItems,
        'total': total,
      },
    });
    if (_pay == 'credit' && cust?['customer_device_id'] != null) {
      final logged = await LedgerSession.addEntry(
        branch: BranchFilter.selectedId,
        device: cust!['customer_device_id'] as String,
        amount: total,
        kind: 'charge',
        note: 'فاتورة ${current.id}',
        order: current.id,
      );
      if (!logged && mounted) {
        AdminUi.toast(context, 'أُصدرت الفاتورة لكن حركة الآجل لم تُسجَّل — افتح دفتر الحساب وسجّلها');
      }
    }
    widget.orders.refresh();
    if (mounted) {
      AdminUi.toast(context, 'اكتمل التجهيز وأُرسلت الفاتورة النهائية للعميل');
      setState(() { _busy = false; _prepOpen = false; });
    }
  }

  String _dateLabel(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} · $hour:$minute';
  }

  String _nextLabel(OrderModel o) {
    switch (o.status) {
      case OrderStatus.received: return orderStatusLabel(OrderStatus.reviewing);
      case OrderStatus.reviewing: return orderStatusLabel(OrderStatus.preparing);
      case OrderStatus.preparing: return orderStatusLabel(OrderStatus.ready);
      case OrderStatus.ready: return orderStatusLabel(OrderStatus.completed);
      case OrderStatus.completed:
      case OrderStatus.cancelled: return '';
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
          'تفاصيل الطلب ${widget.order.id}',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.orders,
        builder: (context, child) {
          final current = widget.orders.items.where((o) => o.id == widget.order.id).firstOrNull ?? widget.order;
          final statusColor = orderStatusColor(current.status);
          final canPrep = current.status != OrderStatus.completed && current.status != OrderStatus.cancelled;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [ if (current.receiptUrl != null && current.receiptUrl!.isNotEmpty) Card(child: ListTile(leading: const Icon(Icons.receipt_long_outlined), title: const Text('سند التحويل - بانتظار مراجعة المسؤول'), subtitle: Text('${current.paymentCurrency ?? ''} ${current.receiptName ?? ''}'), trailing: const Icon(Icons.open_in_new), onTap: () { final u = current.receiptUrl!; final isImg = u.toLowerCase().contains('.png') || u.toLowerCase().contains('.jpg') || u.toLowerCase().contains('.jpeg') || u.toLowerCase().contains('.webp'); if (isImg) { showDialog(context: context, builder: (_) => Dialog(child: Column(mainAxisSize: MainAxisSize.min, children: [Image.network(u), TextButton(onPressed: () => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication), child: const Text('فتح بشكل كامل'))]))); } else { launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication); } })),
            Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                      child: Text(orderStatusLabel(current.status), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: statusColor)),
                    ),
                    const Spacer(),
                    Text(_dateLabel(current.createdAt), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (current.customerName != null || current.customerPhone != null || current.pickupLabel != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    children: [
                      if (current.customerName != null) _infoRow('العميل', current.customerName!),
                      if (current.customerName != null && current.customerPhone != null) const Divider(height: 16),
                      if (current.customerPhone != null) _infoRow('الجوال', current.customerPhone!, ltr: true),
                      if (current.customerPhone != null && current.pickupLabel != null) const Divider(height: 16),
                      if (current.pickupLabel != null) _infoRow('فترة الاستلام', current.pickupLabel!),
                      if (current.note != null && current.note!.isNotEmpty) ...[
                        const Divider(height: 16),
                        _infoRow('ملاحظة', current.note!),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
                child: Column(
                  children: [
                    for (final item in current.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(child: Text(item.product.name, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                            Text('${item.quantity} × ${item.product.price.toStringAsFixed(2)}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(width: 10),
                            Text('${(item.product.price * item.quantity).toStringAsFixed(2)} ${AppConstants.currency}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('الإجمالي', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        Text('${current.total.toStringAsFixed(2)} ${AppConstants.currency}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
              if (canPrep) ...[
                const SizedBox(height: 14),
                AdminUi.ghostButton(label: _prepOpen ? 'إغلاق لوحة التجهيز' : 'لوحة التجهيز والفاتورة', onTap: () => setState(() => _prepOpen = !_prepOpen)),
              ],
              if (_prepOpen && _loaded) ...[
                const SizedBox(height: 12),
                for (final x in _rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AdminUi.card(
                      tint: AppColors.background,
                      child: Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(x['product_name'] as String, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          const SizedBox(height: 3),
                          Text('طلب العميل: ${x['quantity']}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                        ])),
                        IconButton(icon: const Icon(Icons.remove_circle_outline_rounded, size: 22), color: AppColors.textSecondary, onPressed: () => setState(() => _avail[x['id'] as String] = ((_avail[x['id'] as String] ?? 0) - 1).clamp(0, 999))),
                        Text('${_avail[x['id'] as String] ?? 0}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.primary)),
                        IconButton(icon: const Icon(Icons.add_circle_outline_rounded, size: 22), color: AppColors.primary, onPressed: () => setState(() => _avail[x['id'] as String] = ((_avail[x['id'] as String] ?? 0) + 1).clamp(0, 999))),
                      ]),
                    ),
                  ),
                AdminUi.ghostButton(label: 'حفظ التحديثات للعميل', onTap: _saveAvailability),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _pay,
                  decoration: const InputDecoration(labelText: 'طريقة الدفع', isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('نقداً عند الاستلام')),
                    DropdownMenuItem(value: 'deposit', child: Text('إيداع بنكي')),
                    DropdownMenuItem(value: 'credit', child: Text('على الحساب (آجل موثق)')),
                  ],
                  onChanged: (v) => setState(() => _pay = v ?? 'cash'),
                ),
                const SizedBox(height: 10),
                AdminUi.primaryButton(label: 'اكتمل التجهيز — إصدار الفاتورة النهائية', icon: Icons.receipt_long_rounded, busy: _busy, onTap: () => _complete(current)),
              ],
              const SizedBox(height: 16),
              if (current.advanceable)
                GestureDetector(
                  onTap: () => widget.orders.advance(current),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: Text('التالي: ${_nextLabel(current)}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              if (current.advanceable && current.cancellable) const SizedBox(height: 10),
              if (current.cancellable)
                GestureDetector(
                  onTap: () => widget.orders.cancel(current),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(border: Border.all(color: const Color(0xFFD32F2F)), borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: const Text('إلغاء الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool ltr = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary)),
        Flexible(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
              textAlign: TextAlign.end,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}
