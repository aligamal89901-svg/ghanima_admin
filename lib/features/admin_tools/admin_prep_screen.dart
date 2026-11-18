import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  String? _expanded;
  bool _busy = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final r = await _c.from('orders').select().inFilter('status', ['received', 'reviewing', 'preparing', 'ready']).order('created_at', ascending: false);
    final orders = List<Map<String, dynamic>>.from(r);
    for (final o in orders) {
      final it = await _c.from('order_items').select().eq('order_id', o['id'] as String);
      final rows = List<Map<String, dynamic>>.from(it);
      _items[o['id'] as String] = rows;
      _avail[o['id'] as String] = {for (final x in rows) x['id'] as String: ((x['available_qty'] ?? x['quantity']) as num).toInt()};
      _pay[o['id'] as String] = (o['payment_method'] as String?) ?? 'cash';
    }
    if (mounted) setState(() { _orders = orders; _loading = false; });
  }

  Future<void> _complete(Map<String, dynamic> o) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final oid = o['id'] as String;
    final rows = _items[oid] ?? [];
    final avail = _avail[oid] ?? {};
    double total = 0;
    final invItems = <Map<String, dynamic>>[];
    for (final x in rows) {
      final id = x['id'] as String;
      final q = avail[id] ?? 0;
      final price = (x['product_price'] as num).toDouble();
      final line = price * q;
      total += line;
      await _c.from('order_items').update({'available_qty': q, 'item_status': q == 0 ? 'missing' : (q < ((x['quantity'] as num).toInt()) ? 'partial' : 'available')}).eq('id', id);
      if (q > 0) invItems.add({'name': x['product_name'], 'qty': q, 'line_total': line});
    }
    final pay = _pay[oid] ?? 'cash';
    final now = DateTime.now();
    await _c.from('orders').update({'status': 'completed', 'total': total, 'payment_method': pay, 'updated_at': now.toIso8601String()}).eq('id', oid);
    await _c.from('invoices').insert({
      'id': 'INV-$oid',
      'order_id': oid,
      'device_id': o['customer_device_id'],
      'payment_method': pay,
      'payload': {
        'store_name': 'غنيمة للتموينات',
        'date': '${now.year}/${now.month}/${now.day} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
        'customer': o['customer_name'],
        'items': invItems,
        'total': total,
      },
    });
    if (pay == 'credit' && o['customer_device_id'] != null) {
      await _c.from('credit_entries').insert({'device_id': o['customer_device_id'], 'order_id': oid, 'amount': total, 'kind': 'charge', 'note': 'فاتورة $oid'});
    }
    if (mounted) {
      messenger.showSnackBar(SnackBar(content: Text('✅ اكتمل الطلب وأُرسلت الفاتورة للعميل (${total.toStringAsFixed(0)} ر.ي)')));
      setState(() { _busy = false; _expanded = null; });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('📦 تجهيز وفواتير')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? const Center(child: Text('لا طلبات نشطة للتجهيز'))
              : ListView.builder(padding: const EdgeInsets.all(14), itemCount: _orders.length, itemBuilder: (c, i) {
                  final o = _orders[i];
                  final oid = o['id'] as String;
                  final open = _expanded == oid;
                  final rows = _items[oid] ?? [];
                  final avail = _avail[oid] ?? {};
                  return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), child: Column(children: [
                    ListTile(
                      title: Text('طلب $oid', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${o['customer_name']} • ${o['status']} • ${o['total']} ر.ي'),
                      trailing: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                      onTap: () => setState(() => _expanded = open ? null : oid),
                    ),
                    if (open) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: Column(children: [
                      for (final x in rows)
                        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
                          Expanded(child: Text('${x['product_name']} (طلب ${x['quantity']})', style: const TextStyle(fontSize: 13))),
                          IconButton(icon: const Icon(Icons.remove_circle_outline_rounded, size: 20), onPressed: () => setState(() => avail[x['id'] as String] = ((avail[x['id'] as String] ?? 0) - 1).clamp(0, 999))),
                          Text('${avail[x['id'] as String] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          IconButton(icon: const Icon(Icons.add_circle_outline_rounded, size: 20), onPressed: () => setState(() => avail[x['id'] as String] = ((avail[x['id'] as String] ?? 0) + 1).clamp(0, 999))),
                        ])),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _pay[oid],
                        decoration: const InputDecoration(labelText: 'طريقة الدفع', isDense: true),
                        items: const [
                          DropdownMenuItem(value: 'cash', child: Text('💵 نقداً')),
                          DropdownMenuItem(value: 'deposit', child: Text('🏦 إيداع')),
                          DropdownMenuItem(value: 'credit', child: Text('💳 على الحساب (آجل)')),
                        ],
                        onChanged: (v) => setState(() => _pay[oid] = v ?? 'cash'),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _busy ? null : () => _complete(o), icon: const Icon(Icons.receipt_long_rounded), label: const Text('إكمال وإصدار الفاتورة'))),
                    ])),
                  ]));
                }),
    );
  }
}