import 'dart:async';
import 'package:flutter/material.dart';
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
  StreamSubscription? _vSub;
  StreamSubscription? _fSub;

  @override
  void initState() {
    super.initState();
    final c = Supabase.instance.client;
    _vSub = c.from('voice_orders').stream(primaryKey: ['id']).eq('status', 'pending').listen((rows) {
      if (mounted) setState(() => _voice = rows.length);
    });
    _fSub = c.from('fresh_requests').stream(primaryKey: ['id']).eq('status', 'pending').listen((rows) {
      if (mounted) setState(() => _fresh = rows.length);
    });
  }

  @override
  void dispose() {
    _vSub?.cancel();
    _fSub?.cancel();
    super.dispose();
  }

  Widget _dockButton({required IconData icon, required VoidCallback onTap, required int badgeCount, String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            elevation: 6,
            shape: const CircleBorder(),
            color: AppColors.surface,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.divider)),
                child: Icon(icon, size: 21, color: AppColors.primary),
              ),
            ),
          ),
          if (badgeCount > 0) Positioned(top: -3, right: -3, child: AdminUi.badge(badgeCount)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 14,
      bottom: 110,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dockButton(icon: Icons.mic_none, badgeCount: _voice, tooltip: 'الطلبات الصوتية', onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminVoiceOrdersScreen()))),
          const SizedBox(height: 12),
          _dockButton(icon: Icons.photo_camera_outlined, badgeCount: _fresh, tooltip: 'صور الطازج', onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminFreshQueueScreen()))),
          const SizedBox(height: 12),
          _dockButton(icon: Icons.dashboard_customize_outlined, badgeCount: 0, tooltip: 'مركز العمليات', onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminToolsHubScreen(voiceCount: 0, freshCount: 0)))),
        ],
      ),
    );
  }
}