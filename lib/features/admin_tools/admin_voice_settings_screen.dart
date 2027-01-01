import 'package:flutter/material.dart';
import '../../core/branch_filter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';

class AdminVoiceSettingsScreen extends StatefulWidget {
  const AdminVoiceSettingsScreen({super.key});
  @override
  State<AdminVoiceSettingsScreen> createState() => _AdminVoiceSettingsScreenState();
}

class _AdminVoiceSettingsScreenState extends State<AdminVoiceSettingsScreen> {
  final _c = Supabase.instance.client;
  bool _global = true;
  List<Map<String, dynamic>> _drivers = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final s = await _c.from('store_settings').select('voice_enabled').eq('branch_id', BranchFilter.settingsId).maybeSingle();
    final d = await _c.from('drivers').select('id,name,voice_enabled').order('created_at');
    if (mounted) setState(() { _global = (s?['voice_enabled'] as bool?) ?? true; _drivers = List<Map<String, dynamic>>.from(d); _loading = false; });
  }

  Future<void> _setGlobal(bool v) async {
    // الفرع المحدد فقط — بدون فلتر كان التحديث يمس كل صفوف الفروع.
    final branchId = BranchFilter.settingsId;
    setState(() => _global = v);
    try {
      await _c.from('store_settings').update({'voice_enabled': v}).eq('branch_id', branchId);
    } catch (e) {
      if (mounted) setState(() => _global = !v);
    }
  }

  Future<void> _setDriver(String id, bool v) async {
    setState(() { for (final d in _drivers) { if (d['id'] == id) d['voice_enabled'] = v; } });
    await _c.from('drivers').update({'voice_enabled': v}).eq('id', id);
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'توجيه الصوتيات',
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
              Text('الفرع: ${BranchFilter.selected.name}', style: AdminUi.sub),
              const SizedBox(height: 8),
              AdminUi.card(child: SwitchListTile(
                value: _global,
                activeThumbColor: AppColors.primary,
                onChanged: _setGlobal,
                title: Text('استقبال الطلبات الصوتية الهجينة', style: AdminUi.title),
                subtitle: Text('عند الإيقاف يتوقف زر التسجيل عند العملاء', style: AdminUi.sub),
              )),
              const SizedBox(height: 12),
              Text('المندوبون المستقبلون', style: AdminUi.title),
              const SizedBox(height: 8),
              for (final d in _drivers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AdminUi.card(child: SwitchListTile(
                    value: (d['voice_enabled'] as bool?) ?? true,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => _setDriver(d['id'] as String, v),
                    title: Text(d['name'] as String, style: AdminUi.body),
                    subtitle: Text('يستقبل الطلبات الصوتية الموجهة إليه', style: AdminUi.sub),
                  )),
                ),
            ]),
    );
  }
}