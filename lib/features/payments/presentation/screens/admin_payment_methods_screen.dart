import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminPaymentMethodsScreen extends StatefulWidget {
  const AdminPaymentMethodsScreen({super.key});
  @override
  State<AdminPaymentMethodsScreen> createState() => _State();
}

class _State extends State<AdminPaymentMethodsScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, dynamic>> _items = [];
  final _rate = TextEditingController();
  Future<void> _load() async {
    final rows = await _c.from('payment_methods').select().order('created_at');
    final s = await _c.from('app_settings').select().eq('id', 1).maybeSingle();
    if (mounted) {
      setState(() {
        _items = List<Map<String, dynamic>>.from(rows as List);
        _rate.text = '${s?['sar_rate'] ?? 415}';
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _add() async {
    String currency = 'SAR';
    final name = TextEditingController();
    final num = TextEditingController();
    final bank = TextEditingController();
    final ins = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('طريقة دفع'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Wrap(spacing: 8, children: [
                ChoiceChip(label: const Text('سعودي'), selected: currency == 'SAR', onSelected: (_) => setS(() => currency = 'SAR')),
                ChoiceChip(label: const Text('يمني'), selected: currency == 'YER', onSelected: (_) => setS(() => currency = 'YER')),
              ]),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الحساب')),
              TextField(controller: num, decoration: const InputDecoration(labelText: 'رقم الحساب/الآيبان')),
              TextField(controller: bank, decoration: const InputDecoration(labelText: 'البنك')),
              TextField(controller: ins, decoration: const InputDecoration(labelText: 'تعليمات')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _c.from('payment_methods').insert({
        'currency': currency,
        'account_name': name.text,
        'account_number': num.text,
        'bank_name': bank.text,
        'instructions': ins.text,
        'is_active': true,
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('طرق الدفع')),
        floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('سعر صرف الريال السعودي مقابل اليمني', style: TextStyle(fontWeight: FontWeight.w900)),
          Row(children: [
            Expanded(child: TextField(controller: _rate, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: '415'))),
            FilledButton(
              onPressed: () async {
                await _c.from('app_settings').upsert({'id': 1, 'sar_rate': double.tryParse(_rate.text) ?? 415});
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ الصرف')));
              },
              child: const Text('حفظ الصرف'),
            ),
          ]),
          const SizedBox(height: 16),
          ..._items.map((m) => Card(
                child: ListTile(
                  title: Text('${m['currency'] == 'SAR' ? 'سعودي' : 'يمني'} - ${m['bank_name'] ?? ''}'),
                  subtitle: Text('${m['account_name'] ?? ''} ${m['account_number'] ?? ''} ${m['instructions'] ?? ''}'),
                  trailing: Switch(
                    value: m['is_active'] == true,
                    onChanged: (v) async {
                      await _c.from('payment_methods').update({'is_active': v}).eq('id', m['id']);
                      _load();
                    },
                  ),
                ),
              )),
        ]),
      );
}
