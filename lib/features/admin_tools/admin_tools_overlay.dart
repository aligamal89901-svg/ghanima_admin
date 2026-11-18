import 'package:flutter/material.dart';
import '../../core/services/admin_bridge.dart';
import 'admin_tools_hub_screen.dart';

class AdminToolsOverlay extends StatelessWidget {
  const AdminToolsOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      bottom: 96,
      child: FloatingActionButton(
        heroTag: 'admin_tools_fab',
        backgroundColor: Theme.of(context).primaryColor,
        tooltip: 'أدوات الإدارة الذكية',
        onPressed: () => AdminBridge.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const AdminToolsHubScreen())),
        child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white),
      ),
    );
  }
}