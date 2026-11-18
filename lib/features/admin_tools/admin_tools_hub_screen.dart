import 'package:flutter/material.dart';
import 'admin_voice_orders_screen.dart';
import 'admin_prep_screen.dart';
import 'admin_credit_screen.dart';
import 'admin_seasonal_screen.dart';
import 'admin_fresh_queue_screen.dart';
import 'admin_voice_settings_screen.dart';

class AdminToolsHubScreen extends StatelessWidget {
  const AdminToolsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final items = <(String, String, String, Widget)>[
      ('🎙️', 'الطلبات الصوتية', 'استمع وجهز نيابة عن العميل', const AdminVoiceOrdersScreen()),
      ('📦', 'تجهيز وفواتير', 'حدد المتوفر وأصدر الفاتورة', const AdminPrepScreen()),
      ('📒', 'دفتر الحساب', 'فعّل الآجل وحدد الحدود', const AdminCreditScreen()),
      ('🗂️', 'الترتيب الموسمي', 'ارفع الأقسام حسب الجو والوقت', const AdminSeasonalScreen()),
      ('🍅', 'صور الطازج', 'صوّر الصنف وأرسله للعميل', const AdminFreshQueueScreen()),
      ('🔊', 'توجيه الصوتيات', 'من يستقبل الطلبات الصوتية', const AdminVoiceSettingsScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('🛠️ أدوات الإدارة الذكية')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: 0.95),
        itemCount: items.length,
        itemBuilder: (c, i) {
          final (emoji, title, sub, screen) = items[i];
          return Material(
            elevation: 3,
            borderRadius: BorderRadius.circular(20),
            color: t.cardColor,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => screen)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: t.primaryColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)), child: Text(emoji, style: const TextStyle(fontSize: 24))),
                  const Spacer(),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(sub, style: TextStyle(fontSize: 11, color: t.hintColor, height: 1.4)),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}