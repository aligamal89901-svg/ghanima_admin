import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import '../../../core/branch_filter.dart';

class AdminCreditScreen extends StatefulWidget {
  const AdminCreditScreen({super.key});
  @override
  State<AdminCreditScreen> createState() => _AdminCreditScreenState();
}

class _AdminCreditScreenState extends State<AdminCreditScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, dynamic>> _accounts = [];
  List<Map<String, dynamic>> _customers = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final a = await _c.from('credit_accounts').select().or(BranchFilter.branchOrNull).order('created_at', ascending: false);
    final o = await _c.from('orders').select('customer_device_id,customer_name').not('customer_device_id', 'is', null);
    final seen = <String, Map<String, dynamic>>{};
    for (final r in (o as List)) {
      final m = Map<String, dynamic>.from(r as Map);
      seen[m['customer_device_id'] as String] = m;
    }
    if (mounted) setState(() { _accounts = List<Map<String, dynamic>>.from(a); _customers = seen.values.toList(); _loading = false; });
  }

  Future<void> _upsert(String deviceId, String name, bool enabled, double limit) async {
    await _c.from('credit_accounts').upsert({'device_id': deviceId, 'customer_name': name, 'enabled': enabled, 'monthly_limit': limit, 'branch_id': BranchFilter.selectedId});
    _load();
  }

  Future<void> _settle(Map<String, dynamic> acc) async {
    final entries = await _c.from('credit_entries').select('amount,kind').eq('device_id', acc['device_id'] as String);
    double bal = 0;
    for (final e in (entries as List)) {
      final m = Map<String, dynamic>.from(e as Map);
      bal += (m['amount'] as num).toDouble() * (m['kind'] == 'settlement' ? -1 : 1);
    }
    if (bal <= 0) {
      if (mounted) AdminUi.toast(context, 'الرصيد صفر بالفعل');
      return;
    }
    await _c.from('credit_entries').insert({'device_id': acc['device_id'], 'amount': bal, 'kind': 'settlement', 'note': 'تصفية نهاية الشهر', 'branch_id': BranchFilter.selectedId});
    if (mounted) {
      AdminUi.toast(context, 'صُفّي حساب ${acc['customer_name']} بمبلغ ${bal.toStringAsFixed(0)} ر.ي');
      _load();
    }
  }

  Future<void> _edit(Map<String, dynamic>? acc) async {
    String? device = acc?['device_id'] as String?;
    final limitCtrl = TextEditingController(text: '${acc?['monthly_limit'] ?? 50000}');
    bool enabled = acc?['enabled'] as bool? ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setS) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(acc == null ? 'تفعيل عميل جديد' : 'تعديل ${acc['customer_name']}', style: AdminUi.title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (acc == null)
            DropdownButtonFormField<String>(
              initialValue: device,
              decoration: const InputDecoration(labelText: 'العميل (من طلباته)', isDense: true),
              items: [for (final cu in _customers) DropdownMenuItem(value: cu['customer_device_id'] as String, child: Text(cu['customer_name'] as String))],
              onChanged: (v) => setS(() => device = v),
            ),
          const SizedBox(height: 10),
          TextField(controller: limitCtrl, keyboardType: TextInputType.number, style: AdminUi.body, decoration: InputDecoration(labelText: 'الحد الشهري (ر.ي)', labelStyle: AdminUi.sub)),
          SwitchListTile(value: enabled, activeThumbColor: AppColors.primary, onChanged: (v) => setS(() => enabled = v), title: Text('مفعّل', style: AdminUi.body)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
        ],
      )),
    );
    if (ok != true || device == null) return;
    final name = acc?['customer_name'] as String? ?? (_customers.firstWhere((x) => x['customer_device_id'] == device, orElse: () => {'customer_name': 'عميل'})['customer_name'] as String);
    await _upsert(device!, name, enabled, double.tryParse(limitCtrl.text) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'دفتر الحساب',
      actions: [IconButton(icon: Icon(Icons.person_add_alt_rounded, color: AppColors.primary), onPressed: () => _edit(null))],
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _accounts.isEmpty
              ? AdminUi.empty(Icons.account_balance_wallet_outlined, 'لا حسابات آجلة', 'فعّل عملاءك المميزين من زر الإضافة بالأعلى')
              : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), itemCount: _accounts.length, itemBuilder: (c, i) {
                  final a = _accounts[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AdminUi.card(
                      child: Row(children: [
                        AdminUi.iconTile(Icons.account_balance_wallet_rounded),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a['customer_name'] as String? ?? 'عميل', style: AdminUi.title),
                          const SizedBox(height: 2),
                          Text('حد شهري: ${a['monthly_limit']} ر.ي • ${a['enabled'] == true ? 'مفعّل' : 'موقوف'}', style: AdminUi.sub),
                        ])),
                        IconButton(tooltip: 'تصفية', icon: Icon(Icons.handshake_rounded, color: AppColors.primary), onPressed: () => _settle(a)),
                        IconButton(icon: Icon(Icons.edit_rounded, color: AppColors.textSecondary), onPressed: () => _edit(a)),
                      ]),
                    ),
                  );
                }),
    );
  }
}