import 'package:flutter/material.dart';
import '../../core/branch_filter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';

class AdminSeasonalScreen extends StatefulWidget {
  const AdminSeasonalScreen({super.key});
  @override
  State<AdminSeasonalScreen> createState() => _AdminSeasonalScreenState();
}

class _AdminSeasonalScreenState extends State<AdminSeasonalScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, String>> _cats = [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await _c.from('store_settings').select('id,category_order,category_names').eq('branch_id', BranchFilter.settingsId).maybeSingle();
    final order = List<String>.from((s?['category_order'] as List?) ?? []);
    final names = Map<String, dynamic>.from((s?['category_names'] as Map?) ?? {});
    final p = await _c.from('products').select('category_id');
    final all = <String>{for (final r in (p as List)) (r as Map)['category_id'] as String};
    final ordered = <String>[
      ...order.where((x) => all.contains(x) || names.containsKey(x)),
      ...all.where((x) => !order.contains(x)),
    ];
    if (mounted) {
      setState(() {
        _cats = [for (final id in ordered) {'id': id, 'name': (names[id] as String?) ?? id}];
        _loading = false;
      });
    }
  }

  Future<void> _save({bool silent = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final row = await _c.from('store_settings').select('id').eq('branch_id', BranchFilter.settingsId).maybeSingle();
      final payload = <String, dynamic>{
        'category_order': [for (final c in _cats) c['id']],
        'category_names': {for (final c in _cats) c['id']: c['name']},
      };
      if (row == null) {
        /* First save creates the singleton row, so include every NOT NULL column without a DB default (address, shop_phone, shifts) with empty defaults; existing rows take the update branch and keep their settings. */ await _c.from('store_settings').upsert({'id': BranchFilter.settingsId == 1 ? 'store' : 'store_branch_${BranchFilter.settingsId}', 'branch_id': BranchFilter.settingsId, 'address': '', 'map_url': '', 'shop_phone': '', 'polite_note': '', 'shifts': <dynamic>[], ...payload});
      } else {
        await _c.from('store_settings').update(payload).eq('id', row['id'] as String);
      }
      if (mounted && !silent) AdminUi.toast(context, 'حُفظت الأقسام — تنعكس على العميل خلال ثوانٍ');
    } catch (e) {
      if (mounted) AdminUi.toast(context, 'فشل الحفظ: $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _add() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('قسم جديد', style: AdminUi.title),
        content: TextField(controller: ctrl, style: AdminUi.body, decoration: InputDecoration(hintText: 'مثال: مشروبات باردة', hintStyle: AdminUi.sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('إضافة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) return;
    setState(() => _cats.add({'id': 'cat_${DateTime.now().millisecondsSinceEpoch}', 'name': ctrl.text.trim()}));
    _save(silent: true);
  }

  Future<void> _rename(int i) async {
    final ctrl = TextEditingController(text: _cats[i]['name']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('تسمية القسم', style: AdminUi.title),
        content: TextField(controller: ctrl, style: AdminUi.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) return;
    setState(() => _cats[i]['name'] = ctrl.text.trim());
    _save(silent: true);
  }

  void _delete(int i) {
    setState(() => _cats.removeAt(i));
    _save(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'الأقسام والترتيب الموسمي',
      actions: [
        IconButton(icon: Icon(Icons.add_rounded, color: AppColors.primary), onPressed: _add),
        IconButton(onPressed: _saving ? null : () => _save(), icon: Icon(Icons.save_rounded, color: AppColors.primary)),
      ],
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(children: [
              Padding(padding: const EdgeInsets.all(14), child: AdminUi.card(child: Text('هذه هي الأقسام الوحيدة في التطبيق: أضف قسماً، سمّه، اسحبه لترتيبه، أو احذفه. كل تعديل يُحفظ فوراً وينعكس على أصناف العميل وعلى قائمة أقسام إضافة المنتجات.', style: AdminUi.sub))),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: _cats.length,
                  onReorderItem: (oldI, newI) {
                    setState(() {
                      final item = _cats.removeAt(oldI);
                      _cats.insert(newI, item);
                    });
                    _save(silent: true);
                  },
                  itemBuilder: (c, i) => Padding(
                    key: ValueKey(_cats[i]['id']),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AdminUi.card(child: Row(children: [
                      Icon(Icons.drag_handle_rounded, color: AppColors.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_cats[i]['name']!, style: AdminUi.body)),
                      Text('#${i + 1}', style: AdminUi.price),
                      IconButton(icon: Icon(Icons.edit_outlined, size: 18, color: AppColors.primary), onPressed: () => _rename(i)),
                      IconButton(icon: Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.textSecondary), onPressed: () => _delete(i)),
                    ])),
                  ),
                ),
              ),
            ]),
    );
  }
}
