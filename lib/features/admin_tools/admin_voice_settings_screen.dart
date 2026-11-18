import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    final s = await _c.from('store_settings').select('voice_enabled').maybeSingle();
    final d = await _c.from('drivers').select('id,name,voice_enabled').order('created_at');
    if (mounted) setState(() { _global = (s?['voice_enabled'] as bool?) ?? true; _drivers = List<Map<String, dynamic>>.from(d); _loading = false; });
  }

  Future<void> _setGlobal(bool v) async {
    setState(() => _global = v);
    await _c.from('store_settings').update({'voice_enabled': v});
  }

  Future<void> _setDriver(String id, bool v) async {
    setState(() { for (final d in _drivers) { if (d['id'] == id) d['voice_enabled'] = v; } });
    await _c.from('drivers').update({'voice_enabled': v}).eq('id', id);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('🔊 توجيه الصوتيات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(14), children: [
              Card(child: SwitchListTile(value: _global, onChanged: _setGlobal, title: const Text('استقبال الطلبات الصوتية الهجينة', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const Text('عند الإيقاف يتوقف زر التسجيل عند العملاء'))),
              const SizedBox(height: 10),
              Text('المندوبون المستقبلون', style: TextStyle(fontWeight: FontWeight.w800, color: t.primaryColor)),
              const SizedBox(height: 6),
              for (final d in _drivers)
                Card(child: SwitchListTile(value: (d['voice_enabled'] as bool?) ?? true, onChanged: (v) => _setDriver(d['id'] as String, v), title: Text(d['name'] as String), subtitle: const Text('يستقبل الطلبات الصوتية الموجهة إليه'))),
            ]),
    );
  }
}