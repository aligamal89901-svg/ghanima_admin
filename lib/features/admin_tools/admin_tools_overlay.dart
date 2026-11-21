import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/admin_bridge.dart';
import '../../core/theme/app_theme.dart';
import 'admin_tools_hub_screen.dart';
import 'admin_voice_orders_screen.dart';
import 'admin_fresh_queue_screen.dart';
import 'admin_ui.dart';

class AdminToolsOverlay extends StatefulWidget {
  const AdminToolsOverlay({super.key});
  @override
  State<AdminToolsOverlay> createState() => _AdminToolsOverlayState();
}

class _AdminToolsOverlayState extends State<AdminToolsOverlay> {
  int _voice = 0;
  int _fresh = 0;
  String? _driverId;
  StreamSubscription? _vSub;
  StreamSubscription? _fSub;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _driverId = prefs.getString('driver_id');
    if (!mounted) return;
    final c = Supabase.instance.client;
    var vq = c.from('voice_orders').stream(primaryKey: ['id']).eq('status', 'pending');
    var fq = c.from('fresh_requests').stream(primaryKey: ['id']).eq('status', 'pending');
    if (_driverId != null) {
      vq = vq.eq('driver_id', _driverId!);
      fq = fq.eq('driver_id', _driverId!);
    } else {
      vq = vq.isFilter('driver_id', null);
      fq = fq.isFilter('driver_id', null);
    }
    _vSub = vq.listen((rows) { if (mounted) setState(() => _voice = rows.length); });
    _fSub = fq.listen((rows) { if (mounted) setState(() => _fresh = rows.length); });
  }

  @override
  void dispose() {
    _vSub?.cancel();
    _fSub?.cancel();
    super.dispose();
  }

  Widget _dockButton({required IconData icon, required VoidCallback onTap, required int badgeCount, required String tooltip}) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            elevation: 8,
            shape: const CircleBorder(),
            color: AppColors.surface,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.divider)),
                child: Icon(icon, size: 22, color: AppColors.primary),
              ),
            ),
          ),
          if (badgeCount > 0) Positioned(top: -4, right: -4, child: AdminUi.badge(badgeCount)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _dockButton(icon: Icons.mic_none, badgeCount: _voice, tooltip: 'الطلبات الصوتية', onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminVoiceOrdersScreen()))),
          const SizedBox(width: 18),
          _dockButton(icon: Icons.photo_camera_outlined, badgeCount: _fresh, tooltip: 'صور الطازج', onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminFreshQueueScreen()))),
          const SizedBox(width: 18),
          _dockButton(icon: Icons.dashboard_customize_outlined, badgeCount: 0, tooltip: 'مركز العمليات', onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminToolsHubScreen(voiceCount: 0, freshCount: 0)))),
        ],
      ),
    );
  }
}