import 'package:flutter/material.dart';
import '../../core/services/admin_bridge.dart';
import '../../core/theme/app_theme.dart';
import 'admin_tools_hub_screen.dart';

class AdminToolsOverlay extends StatefulWidget {
  const AdminToolsOverlay({super.key});
  @override
  State<AdminToolsOverlay> createState() => _AdminToolsOverlayState();
}

class _AdminToolsOverlayState extends State<AdminToolsOverlay> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    AdminBridge.dockVisible.addListener(_sync);
    AdminBridge.routeTick.addListener(_sync);
    _sync();
  }

  void _sync() {
    final canPop = AdminBridge.navKey.currentState?.canPop() ?? true;
    final v = AdminBridge.dockVisible.value && !canPop;
    if (v != _visible && mounted) setState(() => _visible = v);
  }

  @override
  void dispose() {
    AdminBridge.dockVisible.removeListener(_sync);
    AdminBridge.routeTick.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Positioned(
      left: 0,
      right: 0,
      bottom: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tooltip(
            message: 'مركز العمليات',
            child: Material(
              elevation: 8,
              shape: const CircleBorder(),
              color: AppColors.surface,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminToolsHubScreen(voiceCount: 0, freshCount: 0))),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.divider)),
                  child: Icon(Icons.dashboard_customize_outlined, size: 22, color: AppColors.primary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}