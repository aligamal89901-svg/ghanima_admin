import 'package:flutter/material.dart';
import 'delivery_method.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import '../../../core/branch_filter.dart';

class AdminVoiceOrdersScreen extends StatefulWidget {
  const AdminVoiceOrdersScreen({super.key});
  @override
  State<AdminVoiceOrdersScreen> createState() => _AdminVoiceOrdersScreenState();
}

class _AdminVoiceOrdersScreenState extends State<AdminVoiceOrdersScreen> {
  final _c = Supabase.instance.client;
  List<Map<String, dynamic>> _rows = [];
  List<Map<String, dynamic>> _drivers = [];
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;
  String? _driverId;
  final _player = AudioPlayer();
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _driverId = prefs.getString('driver_id');
    var q = _c.from('voice_orders').select().inFilter('status', ['pending', 'accepted']).or(BranchFilter.branchOrNull);
    if (_driverId != null) q = q.eq('driver_id', _driverId!);
    final r = await q.order('created_at', ascending: false);
    final d = await _c.from('drivers').select('id,name');
    final p = await _c.from('products').select('id,name,price,unit');
    if (mounted) setState(() { _rows = List<Map<String, dynamic>>.from(r); _drivers = List<Map<String, dynamic>>.from(d); _products = List<Map<String, dynamic>>.from(p); _loading = false; });
  }

  Future<void> _play(Map<String, dynamic> v) async {
    final id = v['id'] as String;
    if (_playingId == id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }
    try {
      await _player.setUrl((v['audio_url'] as String).split('#').first);
      await _player.play();
      setState(() => _playingId = id);
    } catch (e) {
      if (mounted) AdminUi.toast(context, 'تعذر التشغيل: $e');
    }
  }

  Future<void> _assign(String voiceId, String? driverId) async {
    await _c.from('voice_orders').update({'driver_id': driverId}).eq('id', voiceId);
    _load();
  }

  Future<void> _reject(String id) async {
    await _c.from('voice_orders').update({'status': 'rejected'}).eq('id', id);
    _load();
  }

  Future<void> _convert(Map<String, dynamic> v) async {
    final picked = <String, int>{};
    final search = TextEditingController();
    List<Map<String, dynamic>> results = _products.take(15).toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setS) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('جهز الطلب نيابة عن العميل', style: AdminUi.title),
        content: SizedBox(width: double.maxFinite, height: 420, child: Column(children: [
          TextField(controller: search, style: AdminUi.body, decoration: InputDecoration(hintText: 'ابحث عن منتج...', hintStyle: AdminUi.sub, prefixIcon: Icon(Icons.search, color: AppColors.textSecondary)), onChanged: (v) => setS(() => results = _products.where((p) => (p['name'] as String).contains(v)).take(15).toList())),
          const SizedBox(height: 8),
          Expanded(child: ListView(children: [
            for (final p in results)
              ListTile(dense: true, title: Text(p['name'] as String, style: AdminUi.body), subtitle: Text('${p['price']} ر.ي', style: AdminUi.sub), trailing: IconButton(icon: Icon(picked.containsKey(p['id']) ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: AppColors.primary), onPressed: () => setS(() => picked[p['id'] as String] = (picked[p['id'] as String] ?? 0) + 1))),
          ])),
          if (picked.isNotEmpty) Text('المحدد: ${picked.length} صنف', style: AdminUi.title),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('إنشاء الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary))),
        ],
      )),
    );
    if (ok != true || picked.isEmpty) return;
    final orderId = 'G-${DateTime.now().millisecondsSinceEpoch % 100000}';
    double total = 0;
    final items = <Map<String, dynamic>>[];
    for (final e in picked.entries) {
      final p = _products.firstWhere((x) => x['id'] == e.key);
      final line = ((p['price'] as num).toDouble()) * e.value;
      total += line;
      items.add({'order_id': orderId, 'product_id': p['id'], 'product_name': p['name'], 'product_price': p['price'], 'quantity': e.value});
    }
    await _c.from('orders').insert({
      'id': orderId,
      'customer_name': 'طلب صوتي',
      'customer_phone': '',
      'pickup_label': 'استلام من المتجر',
      'note': 'طلب صوتي هجين — جهزناه نيابة عن العميل',
      'total': total,
      'status': 'received',
      'customer_device_id': v['device_id'],
      'voice_order_id': v['id'],
    });
    await _c.from('order_items').insert(items);
    await _c.from('voice_orders').update({'status': 'converted'}).eq('id', v['id'] as String);
    if (mounted) {
      AdminUi.toast(context, 'أُنشئ الطلب $orderId وظهر في جوال العميل');
      _load();
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'الطلبات الصوتية',
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _rows.isEmpty
              ? AdminUi.empty(Icons.mic_none, 'لا طلبات صوتية حالياً', 'ستظهر صوتيات العملاء هنا مع إشعار وشارة صفراء')
              : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), itemCount: _rows.length, itemBuilder: (c, i) {
                  final v = _rows[i];
                  final id = v['id'] as String;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AdminUi.card(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          GestureDetector(
                            onTap: () => _play(v),
                            child: Container(
                              width: 46, height: 46,
                              decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), shape: BoxShape.circle),
                              child: Icon(_playingId == id ? Icons.stop_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('طلب صوتي • ${v['duration_sec'] ?? 0} ث • ${DeliveryMethodInfo.label(v)}', style: AdminUi.title),
                            const SizedBox(height: 2),
                            Text(v['status'] as String, style: AdminUi.sub),
                          ])),
                        ]),
                        const SizedBox(height: 10),
                        if (_driverId == null)
                          DropdownButtonFormField<String>(
                            initialValue: v['driver_id'] as String?,
                            decoration: const InputDecoration(labelText: 'وجّه لمندوب (اختياري)', isDense: true),
                            items: [const DropdownMenuItem(value: null, child: Text('المتجر يجهزه')), for (final d in _drivers) DropdownMenuItem(value: d['id'] as String, child: Text(d['name'] as String))],
                            onChanged: (val) => _assign(id, val),
                          ),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: AdminUi.primaryButton(label: 'تحويل لطلب', icon: Icons.shopping_bag_rounded, onTap: () => _convert(v))),
                          const SizedBox(width: 8),
                          Expanded(child: AdminUi.ghostButton(label: 'رفض', onTap: () => _reject(id))),
                        ]),
                      ]),
                    ),
                  );
                }),
    );
  }
}
