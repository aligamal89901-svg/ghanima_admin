import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import '../../../core/branch_filter.dart';
import '../../../core/ledger_session.dart';

/// دفتر الحساب — كل قراءة وكتابة تمر بدوال ledger_* بعد كود المحل.
/// لا يُقرأ الجدول مباشرة من التطبيق: الكود يُتحقق منه على السيرفر،
/// والمحاولات تُسجَّل هناك، والبيانات محصورة بفرع المحل المفتوح.
class AdminCreditScreen extends StatefulWidget {
  const AdminCreditScreen({super.key});
  @override
  State<AdminCreditScreen> createState() => _AdminCreditScreenState();
}

class _AdminCreditScreenState extends State<AdminCreditScreen> {
  final _c = Supabase.instance.client;
  final _codeCtrl = TextEditingController();

  String? _code;              // الكود الذي فُتح به الدفتر لهذه الجلسة
  int _openedBranch = 0;
  List<Map<String, dynamic>> _accounts = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _customers = const <Map<String, dynamic>>[];
  bool _busy = false;
  String? _error;

  int get _branch => BranchFilter.selectedId;
  bool get _unlocked => _code != null && _openedBranch == _branch;

  @override
  void initState() {
    super.initState();
    BranchFilter.notifier.addListener(_onBranchChanged);
  }

  void _onBranchChanged() {
    if (!mounted) return;
    setState(() {
      _code = null;
      _openedBranch = 0;
      _accounts = const <Map<String, dynamic>>[];
      _error = null;
    });
    // كود المحل محفوظ في الجلسة، فالعودة إلى محل مفتوح لا تحتاج كتابة الكود ثانياً.
    final cached = LedgerSession.codeFor(_branch);
    if (cached != null) _openWith(cached);
  }

  @override
  void dispose() {
    BranchFilter.notifier.removeListener(_onBranchChanged);
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _rpc(String fn, Map<String, dynamic> args) async {
    final res = await _c.rpc(fn, params: args);
    if (res is Map) return Map<String, dynamic>.from(res);
    return <String, dynamic>{'status': 'error'};
  }

  String _statusText(String? s) {
    switch (s) {
      case 'ok':
        return '';
      case 'wrong_code':
        return 'الكود غير صحيح.';
      case 'too_many_attempts':
        return 'محاولات كثيرة. انتظر قليلاً ثم أعد المحاولة.';
      case 'bad_input':
        return 'أدخل كوداً من ٤ أرقام على الأقل.';
      case 'short_code':
        return 'الكود الجديد قصير، ٤ أرقام على الأقل.';
      case 'no_setup':
        return 'لا يوجد رمز تهيئة لهذا المحل.';
      case 'wrong_token':
        return 'رمز التهيئة غير صحيح.';
      case 'wrong_branch':
        return 'هذا الحساب مسجّل في محل آخر.';
      case 'not_in_branch':
        return 'الحساب ليس ضمن هذا المحل.';
      default:
        return 'تعذّر التنفيذ، حاول مجدداً.';
    }
  }

  Future<void> _loadCustomers() async {
    try {
      final o = await _c
          .from('orders')
          .select('customer_device_id,customer_name')
          .not('customer_device_id', 'is', null);
      final seen = <String, Map<String, dynamic>>{};
      for (final r in (o as List)) {
        final m = Map<String, dynamic>.from(r as Map);
        seen['${m['customer_device_id']}'] = m;
      }
      if (mounted) setState(() => _customers = seen.values.toList());
    } catch (_) {}
  }

  Future<void> _openLedger() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'أدخل كود الدفتر.');
      return;
    }
    await _openWith(code);
  }

  Future<void> _openWith(String code) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await _rpc('ledger_open', {'p_branch': _branch, 'p_code': code});
      final st = '${r['status']}';
      if (st == 'ok') {
        final rows = (r['rows'] as List?) ?? const [];
        setState(() {
          _code = code;
          _openedBranch = _branch;
          _accounts = rows.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _codeCtrl.clear();
        });
        // يشارك الكود مع شاشات الطلبات حتى تسجّل الآجل عبر الدوال.
        LedgerSession.remember(_branch, code);
        await _loadCustomers();
      } else {
        setState(() => _error = _statusText(st));
      }
    } catch (_) {
      setState(() => _error = 'تعذّر الاتصال، حاول مجدداً.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _refresh() async {
    final code = _code;
    if (code == null) return;
    try {
      final r = await _rpc('ledger_open', {'p_branch': _branch, 'p_code': code});
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      final rows = (r['rows'] as List?) ?? const [];
      if (mounted) {
        setState(() => _accounts =
            rows.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      }
    } catch (_) {}
  }

  Future<void> _upsert(String deviceId, String name, bool enabled, double limit) async {
    final code = _code;
    if (code == null) return;
    try {
      final r = await _rpc('ledger_upsert_account', {
        'p_branch': _branch,
        'p_code': code,
        'p_device': deviceId,
        'p_name': name,
        'p_enabled': enabled,
        'p_limit': limit,
      });
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      await _refresh();
    } catch (_) {
      if (mounted) AdminUi.toast(context, 'تعذّر الحفظ، حاول مجدداً.');
    }
  }

  Future<void> _settle(Map<String, dynamic> acc) async {
    final code = _code;
    if (code == null) return;
    final bal = (acc['balance'] as num?)?.toDouble() ?? 0;
    if (bal <= 0) {
      AdminUi.toast(context, 'الرصيد صفر بالفعل');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('تصفية ${acc['customer_name']}', style: AdminUi.title),
        content: Text(
          'سيُسجَّل تسديد كامل الرصيد ${bal.toStringAsFixed(0)} ر.ي على حساب ${acc['customer_name']}.',
          style: AdminUi.body,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text('إلغاء',
                  style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      color: AppColors.textSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('تصفية',
                  style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final r = await _rpc('ledger_settle', {
        'p_branch': _branch,
        'p_code': code,
        'p_device': acc['device_id'],
      });
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      final settled = (r['settled'] as num?)?.toDouble() ?? 0;
      if (mounted) {
        AdminUi.toast(
            context,
            settled <= 0
                ? 'الرصيد صفر بالفعل'
                : 'صُفّي حساب ${acc['customer_name']} بمبلغ ${settled.toStringAsFixed(0)} ر.ي');
      }
      await _refresh();
    } catch (_) {
      if (mounted) AdminUi.toast(context, 'تعذّرت التصفية، حاول مجدداً.');
    }
  }

  Future<void> _showEntries(Map<String, dynamic> acc) async {
    final code = _code;
    if (code == null) return;
    var rows = const <Map<String, dynamic>>[];
    try {
      final r = await _rpc('ledger_entries', {
        'p_branch': _branch,
        'p_code': code,
        'p_device': acc['device_id'],
      });
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      rows = ((r['rows'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      if (mounted) AdminUi.toast(context, 'تعذّر جلب الحركات.');
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('حركات ${acc['customer_name']}', style: AdminUi.title),
          const SizedBox(height: 4),
          Text(
              'الرصيد ${((acc['balance'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} ر.ي',
              style: AdminUi.sub),
          const SizedBox(height: 12),
          Flexible(
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('لا حركات بعد', style: AdminUi.sub),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFFEFE6EA)),
                    itemBuilder: (c, i) {
                      final e = rows[i];
                      final amount = (e['amount'] as num?)?.toDouble() ?? 0;
                      final settle = '${e['kind']}' == 'settlement';
                      final signed = settle ? -amount : amount;
                      final at = '${e['created_at'] ?? ''}'.replaceFirst('T', ' ');
                      return ListTile(
                        dense: true,
                        title: Text(
                          '${signed >= 0 ? '+' : ''}${signed.toStringAsFixed(0)} ر.ي',
                          style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontWeight: FontWeight.w800,
                              color: signed < 0
                                  ? const Color(0xFF2E7D32)
                                  : AppColors.primary),
                        ),
                        subtitle: Text(
                          [settle ? 'تصفية' : '${e['kind'] ?? 'قيد'}',
                              if ((e['note'] ?? '') != '') '${e['note']}']
                              .join(' • '),
                          style: AdminUi.sub,
                        ),
                        trailing: Text(at.length > 16 ? at.substring(0, 16) : at,
                            style: AdminUi.sub),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }

  Future<void> _addEntry(Map<String, dynamic> acc) async {
    final code = _code;
    if (code == null) return;
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var pay = false; // false = دين يُضاف، true = دفعة تُنقص
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
          builder: (c, setS) => AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                title: Text('حركة على ${acc['customer_name']}',
                    style: AdminUi.title),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    style: AdminUi.body,
                    decoration: const InputDecoration(
                        labelText: 'المبلغ (ر.ي)', isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    style: AdminUi.body,
                    decoration: const InputDecoration(
                        labelText: 'ملاحظة (اختياري)', isDense: true),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    value: pay,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => setS(() => pay = v),
                    title: Text(pay ? 'دفعة تُنقص الرصيد' : 'دين يُضاف للرصيد',
                        style: AdminUi.body),
                  ),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text('إلغاء',
                          style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              color: AppColors.textSecondary))),
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text('حفظ',
                          style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary))),
                ],
              )),
    );
    if (ok != true) return;
    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      if (mounted) AdminUi.toast(context, 'أدخل مبلغاً صحيحاً');
      return;
    }
    try {
      final r = await _rpc('ledger_add_entry', {
        'p_branch': _branch,
        'p_code': code,
        'p_device': acc['device_id'],
        'p_amount': pay ? -amount : amount,
        'p_kind': pay ? 'payment' : 'charge',
        'p_order': null,
        'p_note': noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      });
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      await _refresh();
    } catch (_) {
      if (mounted) AdminUi.toast(context, 'تعذّر تسجيل الحركة.');
    }
  }

  Future<String?> _askCode({required String title, required String label}) async {
    final ctrl = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: AdminUi.title),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: AdminUi.body,
          decoration: InputDecoration(labelText: label, isDense: true),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, null),
              child: Text('إلغاء',
                  style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      color: AppColors.textSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: Text('متابعة',
                  style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary))),
        ],
      ),
    );
    return (v == null || v.isEmpty) ? null : v;
  }

  Future<void> _changeCode() async {
    final code = _code;
    if (code == null) return;
    final next = await _askCode(title: 'كود جديد لدفتر ${BranchFilter.nameFor(_branch)}', label: 'الكود الجديد');
    if (next == null) return;
    try {
      final r = await _rpc('ledger_set_code', {
        'p_branch': _branch,
        'p_old_code': code,
        'p_new_code': next,
      });
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      if (mounted) {
        setState(() => _code = next);
        LedgerSession.remember(_branch, next);
        AdminUi.toast(context, 'تم تغيير الكود');
      }
    } catch (_) {
      if (mounted) AdminUi.toast(context, 'تعذّر تغيير الكود.');
    }
  }

  /// تعيين أول كود للمحل — يحتاج رمز التهيئة الذي يسلّمه مالك المشروع مرة واحدة.
  Future<void> _bootstrap() async {
    final tokenCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('تهيئة دفتر ${BranchFilter.nameFor(_branch)}', style: AdminUi.title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: tokenCtrl,
            style: AdminUi.body,
            decoration: const InputDecoration(labelText: 'رمز التهيئة', isDense: true),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: codeCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            textAlign: TextAlign.center,
            style: AdminUi.body,
            decoration: const InputDecoration(labelText: 'الكود الجديد (٤ أرقام أو أكثر)', isDense: true),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text('إلغاء',
                  style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      color: AppColors.textSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('تعيين',
                  style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary))),
        ],
      ),
    );
    if (ok != true) return;
    final token = tokenCtrl.text.trim();
    final newCode = codeCtrl.text.trim();
    if (token.isEmpty || newCode.isEmpty) {
      if (mounted) AdminUi.toast(context, 'أكمل الحقلين');
      return;
    }
    try {
      final r = await _rpc('ledger_bootstrap', {
        'p_branch': _branch,
        'p_token': token,
        'p_new_code': newCode,
      });
      final st = '${r['status']}';
      if (st != 'ok') {
        if (mounted) AdminUi.toast(context, _statusText(st));
        return;
      }
      if (mounted) {
        _codeCtrl.text = newCode;
        LedgerSession.remember(_branch, newCode);
        AdminUi.toast(context, 'تم تعيين الكود، افتح الدفتر به');
      }
    } catch (_) {
      if (mounted) AdminUi.toast(context, 'تعذّرت التهيئة.');
    }
  }

  Future<void> _edit(Map<String, dynamic>? acc) async {
    String? device = acc?['device_id'] as String?;
    final limitCtrl =
        TextEditingController(text: '${acc?['monthly_limit'] ?? 50000}');
    bool enabled = acc?['enabled'] as bool? ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
          builder: (c, setS) => AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                title: Text(acc == null ? 'تفعيل عميل جديد' : 'تعديل ${acc['customer_name']}',
                    style: AdminUi.title),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (acc == null)
                    DropdownButtonFormField<String>(
                      initialValue: device,
                      decoration: const InputDecoration(
                          labelText: 'العميل (من طلباته)', isDense: true),
                      items: [
                        for (final cu in _customers)
                          DropdownMenuItem(
                              value: cu['customer_device_id'] as String,
                              child: Text('${cu['customer_name']}'))
                      ],
                      onChanged: (v) => setS(() => device = v),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                      controller: limitCtrl,
                      keyboardType: TextInputType.number,
                      style: AdminUi.body,
                      decoration: const InputDecoration(
                          labelText: 'الحد الشهري (ر.ي)', isDense: true)),
                  SwitchListTile(
                      value: enabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setS(() => enabled = v),
                      title: Text('مفعّل', style: AdminUi.body)),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text('إلغاء',
                          style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              color: AppColors.textSecondary))),
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text('حفظ',
                          style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary))),
                ],
              )),
    );
    if (ok != true || device == null) return;
    final name = (acc?['customer_name'] as String?) ??
        (_customers.firstWhere(
                (x) => x['customer_device_id'] == device,
                orElse: () => {'customer_name': 'عميل'})['customer_name']
            .toString());
    await _upsert(
        device!, name, enabled, double.tryParse(limitCtrl.text) ?? 0);
  }

  Widget _lockBody() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
          ),
          child: Row(children: [
            Icon(Icons.lock_outline_rounded, color: AppColors.primary, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'دفتر ${BranchFilter.nameFor(_branch)} محمي بكود المحل. أدخل الكود لعرض الأرصدة وتسجيل الحركات.',
                style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.6),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _codeCtrl,
          obscureText: true,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _openLedger(),
          style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 18,
              letterSpacing: 8,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'كود الدفتر',
            hintStyle: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                letterSpacing: 0,
                fontSize: 13,
                color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.surface,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                  color: _error != null
                      ? const Color(0xFFD32F2F)
                      : AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.primary),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFD32F2F))),
        ],
        const SizedBox(height: 18),
        AdminUi.primaryButton(
            label: 'فتح الدفتر', onTap: _openLedger, busy: _busy, icon: Icons.lock_open_rounded),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: _busy ? null : _bootstrap,
            child: Text('تهيئة الدفتر لأول مرة (رمز التهيئة)',
                style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
          ),
        ),
      ],
    );
  }

  Widget _ledgerBody() {
    final total = _accounts.fold<double>(
        0, (s, a) => s + ((a['balance'] as num?)?.toDouble() ?? 0));
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          AdminUi.card(
            child: Row(children: [
              AdminUi.iconTile(Icons.menu_book_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('إجمالي الآجل', style: AdminUi.sub),
                  const SizedBox(height: 2),
                  Text('${total.toStringAsFixed(0)} ر.ي', style: AdminUi.price),
                ]),
              ),
              Text('${_accounts.length} حساب', style: AdminUi.sub),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: AdminUi.ghostButton(
                    label: 'تغيير الكود', onTap: _changeCode)),
            const SizedBox(width: 10),
            Expanded(
                child: AdminUi.ghostButton(
                    label: 'تحديث', onTap: _refresh)),
          ]),
          const SizedBox(height: 14),
          if (_accounts.isEmpty)
            AdminUi.empty(Icons.account_balance_wallet_outlined, 'لا حسابات آجلة',
                'فعّل عملاءك المميزين من زر الإضافة بالأعلى')
          else
            for (final a in _accounts)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AdminUi.card(
                  child: InkWell(
                    onTap: () => _showEntries(a),
                    child: Row(children: [
                      AdminUi.iconTile(Icons.account_balance_wallet_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${a['customer_name'] ?? 'عميل'}', style: AdminUi.title),
                          const SizedBox(height: 2),
                          Text(
                              'الرصيد ${((a['balance'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} ر.ي • حد شهري ${((a['monthly_limit'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}',
                              style: AdminUi.sub),
                          Text(a['enabled'] == true ? 'مفعّل' : 'موقوف', style: AdminUi.sub),
                        ]),
                      ),
                      IconButton(
                          tooltip: 'حركة',
                          icon: Icon(Icons.add_circle_outline_rounded,
                              color: AppColors.primary),
                          onPressed: () => _addEntry(a)),
                      IconButton(
                          tooltip: 'تصفية',
                          icon: Icon(Icons.handshake_rounded,
                              color: AppColors.primary),
                          onPressed: () => _settle(a)),
                      IconButton(
                          icon: Icon(Icons.edit_rounded,
                              color: AppColors.textSecondary),
                          onPressed: () => _edit(a)),
                    ]),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'دفتر الحساب',
      actions: [
        if (_unlocked)
          IconButton(
              tooltip: 'قفل',
              icon: Icon(Icons.lock_outline_rounded,
                  color: AppColors.textSecondary),
              onPressed: () => setState(() {
                    LedgerSession.forget(_branch);
                    _code = null;
                    _accounts = const <Map<String, dynamic>>[];
                  })),
        if (_unlocked)
          IconButton(
              tooltip: 'تفعيل عميل',
              icon: Icon(Icons.person_add_alt_rounded, color: AppColors.primary),
              onPressed: () => _edit(null)),
      ],
      body: _unlocked ? _ledgerBody() : _lockBody(),
    );
  }
}
