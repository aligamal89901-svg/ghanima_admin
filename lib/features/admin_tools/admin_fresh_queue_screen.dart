import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminFreshQueueScreen extends StatefulWidget {
  const AdminFreshQueueScreen({super.key});
  @override
  State<AdminFreshQueueScreen> createState() => _AdminFreshQueueScreenState();
}

class _AdminFreshQueueScreenState extends State<AdminFreshQueueScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final r = await _c.from('fresh_requests').select().eq('status', 'pending').order('created_at', ascending: false);
    if (mounted) setState(() { _rows = List<Map<String, dynamic>>.from(r); _loading = false; });
  }

  Future<void> _shoot(Map<String, dynamic> req) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 75);
    if (picked == null) return;
    setState(() => _busy = true);
    final bytes = await picked.readAsBytes();
    final path = 'fresh/${req['id']}.jpg';
    await _c.storage.from('store-images').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
    final url = _c.storage.from('store-images').getPublicUrl(path);
    await _c.from('fresh_requests').update({'status': 'done', 'image_url': url}).eq('id', req['id'] as String);
    if (mounted) {
      messenger.showSnackBar(const SnackBar(content: Text('✅ أُرسلت الصورة للعميل')));
      setState(() => _busy = false);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🍅 صور الطازج')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const Center(child: Text('لا طلبات صور معلقة'))
              : ListView.builder(padding: const EdgeInsets.all(14), itemCount: _rows.length, itemBuilder: (c, i) {
                  final r = _rows[i];
                  return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), child: ListTile(
                    leading: const Icon(Icons.photo_camera_rounded, size: 30),
                    title: Text(r['product_name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('العميل ينتظر صورة الجودة اليوم'),
                    trailing: FilledButton.tonal(onPressed: _busy ? null : () => _shoot(r), child: const Text('صوّر الآن')),
                  ));
                }),
    );
  }
}