import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
class BranchInfo {
  final int id;
  final String name;
  final String logoUrl;
  final String address;
  final String phone;
  const BranchInfo(this.id, this.name, {this.logoUrl = '', this.address = '', this.phone = ''});
  factory BranchInfo.fromMap(Map<String, dynamic> m) => BranchInfo(
    (m['id'] as num?)?.toInt() ?? 1,
    (m['name'] ?? '').toString(),
    logoUrl: (m['logo_url'] ?? '').toString(),
    address: (m['address'] ?? '').toString(),
    phone: (m['phone'] ?? '').toString(),
  );
}
class BranchFilter {
  static int? filterId;
  static int formBranchId = 1;
  static bool formTouched = false;
  static int settingsId = 1;
  static int get selectedId => settingsId;
  static List<BranchInfo> branches = const [
    BranchInfo(1, 'غنيمة'),
    BranchInfo(2, 'الفرع الثاني (اسم مؤقت)'),
  ];
  static BranchInfo get selected => branches.firstWhere((b) => b.id == selectedId, orElse: () => branches.first);
  static String nameFor(int id) {
    if (id == 0) return 'الفرعان معاً';
    return branches.firstWhere((b) => b.id == id, orElse: () => BranchInfo(id, 'فرع $id')).name;
  }
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      settingsId = prefs.getInt('admin_branch_id') ?? 1;
    } catch (_) {}
    try {
      final rows = await Supabase.instance.client.from('branches').select().eq('is_active', true).order('id');
      final list = (rows as List).map((e) => BranchInfo.fromMap(Map<String, dynamic>.from(e as Map))).where((b) => b.name.isNotEmpty).toList();
      if (list.isNotEmpty) branches = list;
      if (!branches.any((b) => b.id == settingsId)) settingsId = branches.first.id;
    } catch (_) {}
  }
  static Future<void> select(int id) async {
    settingsId = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('admin_branch_id', id);
    } catch (_) {}
  }
  static void resetForm() { formBranchId = filterId ?? settingsId; formTouched = false; }
  static bool matches(dynamic branchId) => filterId == null || branchId == filterId || branchId == 0;
}
class BranchFilterBar extends StatefulWidget {
  final VoidCallback onChanged;
  const BranchFilterBar({super.key, required this.onChanged});
  @override
  State<BranchFilterBar> createState() => _BranchFilterBarState();
}
class _BranchFilterBarState extends State<BranchFilterBar> {
  @override
  void initState() { super.initState(); BranchFilter.load().then((_) { if (mounted) setState(() {}); }); }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.rtl, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(children: [
      const Icon(Icons.storefront), const SizedBox(width: 8), const Text('الفرع: '),
      DropdownButton<int?>(value: BranchFilter.filterId, items: [
        const DropdownMenuItem<int?>(value: null, child: Text('الكل (مجمعة)')),
        ...BranchFilter.branches.map((b) => DropdownMenuItem<int?>(value: b.id, child: Text(b.name))),
      ], onChanged: (v) { setState(() => BranchFilter.filterId = v); if (v != null) BranchFilter.select(v); widget.onChanged(); }),
    ])));
  }
}
class BranchChoiceField extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const BranchChoiceField({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.rtl, child: DropdownButtonFormField<int>(value: value, decoration: const InputDecoration(labelText: 'الفرع'), items: [
      ...BranchFilter.branches.map((b) => DropdownMenuItem<int>(value: b.id, child: Text(b.name))),
      const DropdownMenuItem<int>(value: 0, child: Text('الفرعان معاً')),
    ], onChanged: (v) { if (v != null) onChanged(v); }));
  }
}
