import 'package:flutter/material.dart';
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
  List<String> _cats = [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await _c.from('products').select('category_id');
    final all = <String>{for (final r in (p as List)) (r as Map)['category_id'] as String};
    final s = await _c.from('store_settings').select('category_order').maybeSingle();
    final saved = List<String>.from((s?['category_order'] as List?) ?? []);
    final ordered = <String>[...saved.where((x) => all.contains(x)), ...all.where((x) => !saved.contains(x))];
    if (mounted) setState(() { _cats = ordered; _loading = false; });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await _c.from('store_settings').update({'category_order': _cats});
    if (mounted) {
      AdminUi.toast(context, 'حُفظ الترتيب — يصل لكل المستخدمين خلال ثوانٍ');
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'الترتيب الموسمي',
      actions: [IconButton(onPressed: _saving ? null : _save, icon: Icon(Icons.save_rounded, color: AppColors.primary))],
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(children: [
              Padding(padding: const EdgeInsets.all(14), child: AdminUi.card(child: Text('اسحب الأقسام لترتيبها كما تظهر في رئيسية العميل — ارفع "المشروبات الباردة" ظهراً و"أغراض المدارس" بداية العام.', style: AdminUi.sub))),
              Expanded(child: ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: _cats.length,
                onReorderItem: (oldI, newI) => setState(() {
                  final item = _cats.removeAt(oldI);
                  _cats.insert(newI, item);
                }),
                itemBuilder: (c, i) => Padding(
                  key: ValueKey(_cats[i]),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AdminUi.card(child: Row(children: [
                    Icon(Icons.drag_handle_rounded, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_cats[i], style: AdminUi.body)),
                    Text('#${i + 1}', style: AdminUi.price),
                  ])),
                ),
              )),
            ]),
    );
  }
}