import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'branch_filter.dart';
import 'theme/app_theme.dart';

/// كود دفتر المحل داخل الجلسة.
/// يُطلب مرة واحدة، ويُتحقق منه على السيرفر، ويبقى في الذاكرة حتى يُغلق التطبيق،
/// حتى تسجّل شاشات الطلبات الآجل عبر ledger_add_entry بدل الكتابة المباشرة في الجدول.
class LedgerSession {
  static final Map<int, String> _codes = <int, String>{};

  static bool has(int branch) => _codes[branch] != null;

  static String? codeFor(int branch) => _codes[branch];

  static void remember(int branch, String code) => _codes[branch] = code;

  static void forget([int? branch]) {
    if (branch == null) {
      _codes.clear();
    } else {
      _codes.remove(branch);
    }
  }

  /// يتحقق من الكود عبر ledger_open. يرجع الكود عند النجاح ويحفظه.
  static Future<String?> verify(int branch, String code) async {
    try {
      final res = await Supabase.instance.client.rpc(
        'ledger_open',
        params: {'p_branch': branch, 'p_code': code},
      );
      final m = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      if ('${m['status']}' == 'ok') {
        _codes[branch] = code;
        return code;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// يتأكد من وجود كود صالح للمحل، ويطلبه من المستخدم إن لم يكن محفوظاً.
  static Future<bool> ensureCode(BuildContext context, int branch) async {
    if (has(branch)) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => _LedgerCodeDialog(branch: branch),
    );
    return ok == true && has(branch);
  }

  /// يسجّل حركة على حساب عميل. يرجع false إن لم يكن هناك كود صالح أو رفض السيرفر.
  static Future<bool> addEntry({
    required int branch,
    required String device,
    required double amount,
    String kind = 'charge',
    String? note,
    String? order,
  }) async {
    final code = _codes[branch];
    if (code == null) return false;
    try {
      final res = await Supabase.instance.client.rpc('ledger_add_entry', params: {
        'p_branch': branch,
        'p_code': code,
        'p_device': device,
        'p_amount': amount,
        'p_kind': kind,
        'p_order': order,
        'p_note': note,
      });
      final m = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      final st = '${m['status']}';
      if (st == 'wrong_code' || st == 'too_many_attempts') forget(branch);
      return st == 'ok';
    } catch (_) {
      return false;
    }
  }
}

class _LedgerCodeDialog extends StatefulWidget {
  final int branch;
  const _LedgerCodeDialog({required this.branch});
  @override
  State<_LedgerCodeDialog> createState() => _LedgerCodeDialogState();
}

class _LedgerCodeDialogState extends State<_LedgerCodeDialog> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _ctrl.text.trim();
    if (code.length < 4) {
      setState(() => _err = 'الكود ٤ أرقام على الأقل.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final ok = await LedgerSession.verify(widget.branch, code);
    if (!mounted) return;
    if (ok != null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _err = 'الكود غير صحيح، أو المحاولات كثيرة. جرّب بعد قليل.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'كود دفتر ${BranchFilter.nameFor(widget.branch)}',
        style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary),
      ),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
          'البيع الآجل يحتاج كود الدفتر ليُسجَّل على حساب العميل.',
          style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(hintText: 'كود الدفتر', isDense: true),
        ),
        if (_err != null) ...[
          const SizedBox(height: 8),
          Text(_err!,
              style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFD32F2F))),
        ],
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text('إلغاء',
                style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    color: AppColors.textSecondary))),
        TextButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? '...' : 'تأكيد',
                style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary))),
      ],
    );
  }
}
