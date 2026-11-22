import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import 'admin_voice_orders_screen.dart';
import 'admin_prep_screen.dart';
import 'admin_fresh_queue_screen.dart';

class AdminToolsHubScreen extends StatefulWidget {
  final int voiceCount;
  final int freshCount;
  const AdminToolsHubScreen({super.key, required this.voiceCount, required this.freshCount});
  @override
  State<AdminToolsHubScreen> createState() => _AdminToolsHubScreenState();
}

class _AdminToolsHubScreenState extends State<AdminToolsHubScreen> {
  final _c = Supabase.instance.client;
  int _voice = 0;
  int _fresh = 0;
  int _active = 0;
  String? _driverId;
  StreamSubscription? _vSub;
  StreamSubscription? _fSub;
  StreamSubscription? _oSub;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _driverId = prefs.getString('driver_id');
    if (!mounted) return;
    var vq = _c.from('voice_orders').stream(primaryKey: ['id']).eq('status', 'pending');
    var fq = _c.from('fresh_requests').stream(primaryKey: ['id']).eq('status', 'pending');
    if (_driverId != null) {
      vq = vq.eq('driver_id', _driverId!);
      fq = fq.eq('driver_id', _driverId!);
    } else {
      vq = vq.isFilter('driver_id', null);
      fq = fq.isFilter('driver_id', null);
    }
    _vSub = vq.listen((r) { if (mounted) setState(() => _voice = r.length); });
    _fSub = fq.listen((r) { if (mounted) setState(() => _fresh = r.length); });
    _oSub = _c.from('orders').stream(primaryKey: ['id']).inFilter('status', ['received', 'reviewing', 'preparing', 'ready']).listen((r) { if (mounted) setState(() => _active = r.length); });
  }

  @override
  void dispose() {
    _vSub?.cancel();
    _fSub?.cancel();
    _oSub?.cancel();
    super.dispose();
  }

  Widget _tile({required IconData icon, required String title, required String sub, required Widget screen, int badge = 0}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AdminUi.card(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
        child: Row(children: [
          AdminUi.iconTile(icon),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: AdminUi.title),
            const SizedBox(height: 2),
            Text(sub, style: AdminUi.sub),
          ])),
          if (badge > 0) AdminUi.badge(badge),
          if (badge == 0) Icon(Icons.chevron_left, size: 18, color: AppColors.textSecondary),
        ]),
      ),
    );
  }

  Widget _section(String t) => Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 8), child: Text(t, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary)));

  @override
  Widget build(BuildContext context) {
    return AdminUi.scaffold(
      title: 'مركز العمليات',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          _section('الوارد الموجه إليك'),
          _tile(icon: Icons.mic_none, title: 'الطلبات الصوتية', sub: 'استمع وجهز نيابة عن العميل', screen: const AdminVoiceOrdersScreen(), badge: _voice),
          _tile(icon: Icons.photo_camera_outlined, title: 'صور الطازج', sub: 'صوّر الصنف وأرسله للعميل', screen: const AdminFreshQueueScreen(), badge: _fresh),
          _section('التجهيز والفواتير'),
          _tile(icon: Icons.inventory_2_outlined, title: 'تجهيز الطلبات', sub: 'حدد المتوفر وأصدر الفاتورة النهائية', screen: const AdminPrepScreen(), badge: _active),
        ],
      ),
    );
  }
}