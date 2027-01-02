import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_constants.dart';
import '../../core/branch_filter.dart';
import '../../core/ledger_session.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import '../../core/widgets/receipt_tile.dart';

class AdminPrepScreen extends StatefulWidget {
  const AdminPrepScreen({super.key});
  @override
  State<AdminPrepScreen> createState() => _AdminPrepScreenState();
}

class _AdminPrepScreenState extends State<AdminPrepScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, dynamic>> _orders = [];
  final Map<String, List<Map<String, dynamic>>> _items = {};
  final Map<String, Map<String, int>> _avail = {};
  final Map<String, String> _pay = {};
  bool _loading = true;
  String? _error;
  String? _expanded;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      final r = await _c
          .from('orders')
          .select()
          .inFilter('status', ['received', 'reviewing', 'preparing', 'ready'])
          .order('created_at', ascending: false);
      final orders = List<Map<String, dynamic>>.from(r);
      for (final o in orders) {
        final it = await _c
            .from('order_items')
            .select()
            .eq('order_id', o['id'].toString());
        final rows = List<Map<String, dynamic>>.from(it);
        _items[o['id'].toString()] = rows;
        _avail[o['id'].toString()] = {
          for (final x in rows)
            x['id'].toString(): ((x['available_qty'] ?? x['quantity']) as num)
                .toInt(),
        };
        _pay[o['id'].toString()] = (o['payment_method'] as String?) ?? 'cash';
      }
      if (mounted)
        setState(() {
          _orders = orders;
          _loading = false;
        });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _complete(Map<String, dynamic> o) async {
    setState(() => _busy = true);
    final oid = o['id'].toString();
    final rows = _items[oid] ?? [];
    final avail = _avail[oid] ?? {};
    double total = 0;
    final invItems = <Map<String, dynamic>>[];
    for (final x in rows) {
      final id = x['id'].toString();
      final q = avail[id] ?? 0;
      final price = (x['product_price'] as num).toDouble();
      final line = price * q;
      total += line;
      await _c
          .from('order_items')
          .update({
            'available_qty': q,
            'item_status': q == 0
                ? 'missing'
                : (q < ((x['quantity'] as num).toInt())
                      ? 'partial'
                      : 'available'),
          })
          .eq('id', id);
      if (q > 0)
        invItems.add({'name': x['product_name'], 'qty': q, 'line_total': line});
    }
    final pay = _pay[oid] ?? 'cash';
    if (pay == 'credit' && o['customer_device_id'] != null) {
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
          'payment_method': pay,
          'updated_at': now.toIso8601String(),
        })
        .eq('id', oid);
    await _c.from('invoices').upsert({
      'id': 'INV-$oid',
      'order_id': oid,
      'device_id': o['customer_device_id'],
      'payment_method': pay,
      'payload': {
        'store_name': AppConstants.storeName,
        'date':
            '${now.year}/${now.month}/${now.day} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
        'customer': o['customer_name'],
        'items': invItems,
        'total': total,
      },
    });
    if (pay == 'credit' && o['customer_device_id'] != null) {
      final logged = await LedgerSession.addEntry(
        branch: BranchFilter.selectedId,
        device: o['customer_device_id'] as String,
        amount: total,
        kind: 'charge',
        note: 'فاتورة $oid',
        order: oid,
      );
      if (!logged && mounted) {
        AdminUi.toast(context, 'أُصدرت الفاتورة لكن حركة الآجل لم تُسجَّل — افتح دفتر الحساب وسجّلها');
      }
    }
    if (mounted) {
      AdminUi.toast(context, 'اكتمل الطلب وأُرسلت الفاتورة النهائية للعميل');
      setState(() {
        _busy = false;
        _expanded = null;
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'تجهيز وفواتير',
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 44),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text('retry')),
                  ],
                ),
              ),
            )
          : _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _orders.isEmpty
          ? AdminUi.empty(
              Icons.inventory_2_outlined,
              'لا طلبات نشطة للتجهيز',
              'ستظهر الطلبات هنا لحظة وصولها',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: _orders.length,
              itemBuilder: (c, i) {
                final o = _orders[i];
                final oid = o['id'].toString();
                final open = _expanded == oid;
                final rows = _items[oid] ?? [];
                final avail = _avail[oid] ?? {};
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AdminUi.card(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              setState(() => _expanded = open ? null : oid),
                          child: Row(
                            children: [
                              AdminUi.iconTile(Icons.receipt_long_outlined),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('طلب $oid', style: AdminUi.title),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${o['customer_name']} • ${orderStatusLabelFromRaw(o['status'] as String? ?? '')} • ${o['total']} ر.ي',
                                      style: AdminUi.sub,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                open
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                        if ((o['receipt_url']?.toString().trim().isNotEmpty ?? false)) ...[
                          const SizedBox(height: 10),
                          ReceiptTile(
                            url: o['receipt_url'].toString(),
                            name: o['receipt_name']?.toString(),
                            currency: o['payment_currency']?.toString(),
                          ),
                        ],
                        if (open) ...[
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            x['product_name'] as String,
                                            style: TextStyle(
                                              fontFamily:
                                                  AppTextStyles.fontFamily,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'طلب العميل: ${x['quantity']}',
                                            style: TextStyle(
                                              fontFamily:
                                                  AppTextStyles.fontFamily,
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
                                            ((avail[x['id'].toString()] ?? 0) -
                                                    1)
                                                .clamp(0, 999),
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
                                            ((avail[x['id'].toString()] ?? 0) +
                                                    1)
                                                .clamp(0, 999),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _pay[oid],
                            decoration: const InputDecoration(
                              labelText: 'طريقة الدفع',
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'cash',
                                child: Text('نقداً عند الاستلام'),
                              ),
                              DropdownMenuItem(
                                value: 'deposit',
                                child: Text('إيداع بنكي'),
                              ),
                              DropdownMenuItem(
                                value: 'credit',
                                child: Text('على الحساب (آجل موثق)'),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _pay[oid] = v ?? 'cash'),
                          ),
                          const SizedBox(height: 10),
                          AdminUi.primaryButton(
                            label: 'اكتمل التجهيز — إصدار الفاتورة النهائية',
                            icon: Icons.receipt_long_rounded,
                            busy: _busy,
                            onTap: () => _complete(o),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

String orderStatusLabelFromRaw(String s) {
  switch (s) {
    case 'received':
      return 'تم الاستلام';
    case 'reviewing':
      return 'قيد المراجعة';
    case 'preparing':
      return 'قيد التجهيز';
    case 'ready':
      return 'جاهز';
    case 'completed':
      return 'مكتمل';
    case 'cancelled':
      return 'ملغي';
    default:
      return s;
  }
}
