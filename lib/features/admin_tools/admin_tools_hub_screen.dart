import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import 'admin_ui.dart';
import 'admin_voice_orders_screen.dart';
import 'admin_prep_screen.dart';
import 'admin_credit_screen.dart';
import 'admin_seasonal_screen.dart';
import 'admin_fresh_queue_screen.dart';
import 'admin_voice_settings_screen.dart';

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
  StreamSubscription? _vSub;
  StreamSubscription? _fSub;
  StreamSubscription? _oSub;

  @override
  void initState() {
    super.initState();
    _vSub = _c.from('voice_orders').stream(primaryKey: ['id']).eq('status', 'pending').listen((r) => setState(() => _voice = r.length));
    _fSub = _c.from('fresh_requests').stream(primaryKey: ['id']).eq('status', 'pending').listen((r) => setState(() => _fresh = r.length));
    _oSub = _c.from('orders').stream(primaryKey: ['id']).inFilter('status', ['received', 'reviewing', 'preparing', 'ready']).listen((r) => setState(() => _active = r.length));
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
      actions: [
        Stack(clipBehavior: Clip.none, children: [
          IconButton(icon: Icon(Icons.mic_none, color: AppColors.primary), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminVoiceOrdersScreen()))),
          if (_voice > 0) Positioned(top: 4, right: 4, child: AdminUi.badge(_voice)),
        ]),
        Stack(clipBehavior: Clip.none, children: [
          IconButton(icon: Icon(Icons.photo_camera_outlined, color: AppColors.primary), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminFreshQueueScreen()))),
          if (_fresh > 0) Positioned(top: 4, right: 4, child: AdminUi.badge(_fresh)),
        ]),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          _section('الوارد'),
          _tile(icon: Icons.mic_none, title: 'الطلبات الصوتية', sub: 'استمع وجهز نيابة عن العميل', screen: const AdminVoiceOrdersScreen(), badge: _voice),
          _tile(icon: Icons.photo_camera_outlined, title: 'صور الطازج', sub: 'صوّر الصنف وأرسله للعميل', screen: const AdminFreshQueueScreen(), badge: _fresh),
          _section('التجهيز والفواتير'),
          _tile(icon: Icons.inventory_2_outlined, title: 'تجهيز الطلبات', sub: 'حدد المتوفر وأصدر الفاتورة النهائية', screen: const AdminPrepScreen(), badge: _active),
          _section('المالية'),
          _tile(icon: Icons.account_balance_wallet_outlined, title: 'دفتر الحساب', sub: 'فعّل الآجل وحدد الحدود وصفِّ', screen: const AdminCreditScreen()),
          _section('المتجر'),
          _tile(icon: Icons.view_carousel_outlined, title: 'الترتيب الموسمي', sub: 'ارفع الأقسام حسب الجو والوقت', screen: const AdminSeasonalScreen()),
          _tile(icon: Icons.route_outlined, title: 'توجيه الصوتيات', sub: 'من يستقبل الطلبات الصوتية', screen: const AdminVoiceSettingsScreen()),
        ],
      ),
    );
  }
}