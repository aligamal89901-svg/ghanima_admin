import 'package:flutter/material.dart';
import 'delivery_method.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import '../../../core/branch_filter.dart';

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
  String? _driverId;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _driverId = prefs.getString('driver_id');
    var q = _c.from('fresh_requests').select().eq('status', 'pending').or(BranchFilter.branchOrNull);
    if (_driverId != null) {
      q = q.eq('driver_id', _driverId!);
    } else {
      q = q.isFilter('driver_id', null);
    }
    final r = await q.order('created_at', ascending: false);
    if (mounted) setState(() { _rows = List<Map<String, dynamic>>.from(r); _loading = false; });
  }

  Future<void> _shoot(Map<String, dynamic> req) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 75, maxWidth: 1600);
    if (picked == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.length < 1024) throw StateError('image is empty');
      final isPng = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50;
      final ext = isPng ? 'png' : 'jpg';
      final path = 'fresh/${req['id']}.$ext';
      final client = Supabase.instance.client;
      await client.storage.from('store-images').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: isPng ? 'image/png' : 'image/jpeg', upsert: true));
      final url = client.storage.from('store-images').getPublicUrl(path);
      final updated = await client.from('fresh_requests').update({'status': 'done', 'image_url': url}).eq('id', req['id'] as String).select('id');
      if ((updated as List).isEmpty) throw StateError('fresh request was not updated');
      if (mounted) AdminUi.toast(context, '\u062a\u0645 \u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u0635\u0648\u0631\u0629');
      await _load();
    } catch (e) {
      if (mounted) AdminUi.toast(context, '\u062a\u0639\u0630\u0631 \u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u0635\u0648\u0631\u0629: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'صور الطازج',
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _rows.isEmpty
              ? AdminUi.empty(Icons.photo_camera_outlined, 'لا طلبات صور معلقة لك', 'طلبات العملاء الموجهة لك ستظهر هنا مع شارة صفراء')
              : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), itemCount: _rows.length, itemBuilder: (c, i) {
                  final r = _rows[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AdminUi.card(
                      child: Row(children: [
                        AdminUi.iconTile(Icons.photo_camera_rounded),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${DeliveryMethodInfo.cleanName(r)} • ${DeliveryMethodInfo.label(r)}'),
                          const SizedBox(height: 2),
                          Text('العميل ينتظر صورة الجودة اليوم', style: AdminUi.sub),
                        ])),
                        GestureDetector(
                          onTap: _busy ? null : () => _shoot(r),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(10)),
                            child: Text('صوّر الآن', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                          ),
                        ),
                      ]),
                    ),
                  );
                }),
    );
  }
}