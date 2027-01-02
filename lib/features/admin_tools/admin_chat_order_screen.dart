import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/branch_filter.dart';
import '../../../../core/ledger_session.dart';
import '../../../../core/theme/app_theme.dart';
import 'admin_ui.dart';

class AdminChatOrderScreen extends StatefulWidget {
  final String orderId;
  const AdminChatOrderScreen({super.key, required this.orderId});
  @override
  State<AdminChatOrderScreen> createState() => _AdminChatOrderScreenState();
}

class _AdminChatOrderScreenState extends State<AdminChatOrderScreen> {
  final _c = Supabase.instance.client;
  Map<String, dynamic>? _order;
  List<Map<String, dynamic>> _items = [];
  final Map<String, int> _avail = {};
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final o = await _c
        .from('orders')
        .select()
        .eq('id', widget.orderId)
        .maybeSingle();
    final it = await _c
        .from('order_items')
        .select()
        .eq('order_id', widget.orderId);
    if (!mounted) return;
    setState(() {
      _order = o == null ? null : Map<String, dynamic>.from(o);
      _items = List<Map<String, dynamic>>.from(it);
      for (final x in _items) {
        _avail[x['id'].toString()] =
            ((x['available_qty'] ?? x['quantity']) as num).toInt();
      }
      _loading = false;
    });
  }

  String _label(String s) {
    switch (s) {
      case 'received':
        return 'تم الاستلام';
      case 'reviewing':
        return 'قيد المراجعة';
      case 'preparing':
        return 'جاري التجهيز';
      case 'ready':
        return 'جاهز للاستلام';
      case 'completed':
        return 'مكتمل';
      case 'cancelled':
        return 'ملغي';
      default:
        return s;
    }
  }

  String? _next(String s) {
    switch (s) {
      case 'received':
        return 'reviewing';
      case 'reviewing':
        return 'preparing';
      case 'preparing':
        return 'ready';
      case 'ready':
        return 'completed';
      default:
        return null;
    }
  }

  Future<void> _saveAvailability() async {
    for (final x in _items) {
      final q = _avail[x['id'].toString()] ?? 0;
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

  Future<void> _advance() async {
    final o = _order;
    if (o == null) return;
    final next = _next(o['status'] as String? ?? '');
    if (next == null) return;
    setState(() => _busy = true);
    if (next == 'completed') {
      double total = 0;
      final invItems = <Map<String, dynamic>>[];
      for (final x in _items) {
        final q = _avail[x['id'].toString()] ?? 0;
        final price = (x['product_price'] as num).toDouble();
        total += price * q;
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
          invItems.add({
            'name': x['product_name'],
            'qty': q,
            'line_total': price * q,
          });
      }
      final chatPay = '${o['payment_method'] ?? 'cash'}';
      if (chatPay == 'credit' && o['customer_device_id'] != null) {
        final codeOk = await LedgerSession.ensureCode(context, BranchFilter.selectedId);
        if (!codeOk) {
          if (mounted) {
            AdminUi.toast(context, 'لم يُكتمل الطلب — البيع الآجل يحتاج كود دفتر المحل');
            setState(() => _busy = false);
          }
          return;
        }
      }
      final now = DateTime.now();
      await _c
          .from('orders')
          .update({
            'status': 'completed',
            'total': total,
            'updated_at': now.toIso8601String(),
          })
          .eq('id', widget.orderId);
      await _c.from('invoices').upsert({
        'id': 'INV-${widget.orderId}',
        'order_id': widget.orderId,
        'device_id': o['customer_device_id'],
        'payment_method': o['payment_method'] ?? 'cash',
        'payload': {
          'store_name': AppConstants.storeName,
          'date':
              '${now.year}/${now.month}/${now.day} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
          'customer': o['customer_name'] ?? '',
          'items': invItems,
          'total': total,
        },
      });
      if (chatPay == 'credit' && o['customer_device_id'] != null) {
        final logged = await LedgerSession.addEntry(
          branch: BranchFilter.selectedId,
          device: o['customer_device_id'] as String,
          amount: total,
          kind: 'charge',
          note: 'فاتورة ${widget.orderId}',
          order: widget.orderId,
        );
        if (!logged && mounted) {
          AdminUi.toast(context, 'أُصدرت الفاتورة لكن حركة الآجل لم تُسجَّل — افتح دفتر الحساب وسجّلها');
        }
      }
    } else {
      await _c
          .from('orders')
          .update({
            'status': next,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', widget.orderId);
    }
    await _load();
    if (mounted) {
      setState(() => _busy = false);
      AdminUi.toast(
        context,
        next == 'completed'
            ? 'اكتمل الطلب وأُرسلت الفاتورة النهائية'
            : 'تم تحديث الحالة',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    final status = o?['status'] as String? ?? '';
    final next = _next(status);
    double liveTotal = 0;
    for (final x in _items) {
      liveTotal +=
          (x['product_price'] as num).toDouble() *
          (_avail[x['id'].toString()] ?? 0);
    }
    return AdminUi.scaffold(
      title: 'طلب ${widget.orderId}',
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : o == null
          ? AdminUi.empty(Icons.receipt_long_outlined, 'الطلب غير موجود', '')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              children: [
                AdminUi.card(
                  tint: AppColors.primary.withValues(alpha: 0.06),
                  child: Row(
                    children: [
                      AdminUi.iconTile(Icons.receipt_long_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              o['customer_name'] as String? ?? 'عميل',
                              style: AdminUi.title,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_label(status)} • ${o['pickup_label'] ?? ''}',
                              style: AdminUi.sub,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${(o['total'] as num).toStringAsFixed(0)} ر.ي',
                        style: AdminUi.price,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text('الفاتورة والأصناف', style: AdminUi.title),
                const SizedBox(height: 8),
                for (final x in _items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AdminUi.card(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  x['product_name'] as String,
                                  style: AdminUi.body,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'طلب العميل: ${x['quantity']} • السعر ${x['product_price']}',
                                  style: AdminUi.sub,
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
                              () => _avail[x['id'].toString()] =
                                  ((_avail[x['id'].toString()] ?? 0) - 1).clamp(
                                    0,
                                    999,
                                  ),
                            ),
                          ),
                          Text(
                            '${_avail[x['id'].toString()] ?? 0}',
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
                              () => _avail[x['id'].toString()] =
                                  ((_avail[x['id'].toString()] ?? 0) + 1).clamp(
                                    0,
                                    999,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                AdminUi.card(
                  child: Row(
                    children: [
                      Text('إجمالي المجهز', style: AdminUi.title),
                      const Spacer(),
                      Text(
                        '${liveTotal.toStringAsFixed(2)} ر.ي',
                        style: AdminUi.price,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AdminUi.ghostButton(
                  label: 'حفظ التحديثات للعميل',
                  onTap: _saveAvailability,
                ),
                const SizedBox(height: 12),
                if (next != null)
                  AdminUi.primaryButton(
                    label: next == 'completed'
                        ? 'اكتمل التجهيز — إصدار الفاتورة النهائية'
                        : 'التالي: ${_label(next)}',
                    icon: next == 'completed'
                        ? Icons.receipt_long_rounded
                        : Icons.arrow_forward_rounded,
                    busy: _busy,
                    onTap: _advance,
                  ),
                if (status == 'completed')
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: AdminUi.card(
                      tint: const Color(0xFF2E9E63).withValues(alpha: 0.08),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF2E9E63),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'الطلب مكتمل والفاتورة النهائية لدى العميل.',
                              style: AdminUi.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
