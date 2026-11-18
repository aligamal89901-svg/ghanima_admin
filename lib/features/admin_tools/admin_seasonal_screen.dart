import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    await _c.from('store_settings').update({'category_order': _cats});
    if (mounted) {
      messenger.showSnackBar(const SnackBar(content: Text('✅ حُفظ الترتيب — يصل لكل المستخدمين خلال ثوانٍ')));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('🗂️ الترتيب الموسمي'), actions: [IconButton(onPressed: _saving ? null : _save, icon: const Icon(Icons.save_rounded))]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(padding: const EdgeInsets.all(14), child: Text('اسحب الأقسام لترتيبها كما تظهر في رئيسية العميل — ارفع "المشروبات الباردة" ظهراً و"أغراض المدارس" بداية العام.', style: TextStyle(fontSize: 12, color: t.hintColor, height: 1.6))),
              Expanded(child: ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: _cats.length,
                onReorderItem: (oldI, newI) => setState(() {
                  final item = _cats.removeAt(oldI);
                  _cats.insert(newI, item);
                }),
                itemBuilder: (c, i) => Card(key: ValueKey(_cats[i]), margin: const EdgeInsets.only(bottom: 8), child: ListTile(leading: const Icon(Icons.drag_handle_rounded), title: Text(_cats[i]), trailing: Text('#${i + 1}', style: TextStyle(color: t.primaryColor, fontWeight: FontWeight.w800)))),
              )),
            ]),
    );
  }
}