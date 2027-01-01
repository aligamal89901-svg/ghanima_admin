import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/services/admin_bridge.dart';
import 'core/services/notification_service.dart';
import 'core/services/push_service.dart';
import 'core/app_constants.dart';
import 'core/branch_filter.dart';
import 'core/controllers/offers_controller.dart';
import 'core/controllers/orders_controller.dart';
import 'core/controllers/products_controller.dart';
import 'core/controllers/settings_controller.dart';
import 'core/controllers/drivers_controller.dart';
import 'core/models/driver_model.dart';
import 'core/services/driver_session.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/admin_tools/admin_tools_overlay.dart';
import 'features/auth/presentation/screens/admin_login_screen.dart';
import 'features/chat/presentation/screens/driver_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Firebase.initializeApp(); await NotificationService.instance.init(); await NotificationService.instance.requestPermission(); } catch (_) {}
  final pushPrefs = await SharedPreferences.getInstance();
  final driverId = pushPrefs.getString('driver_id');
  try { await PushService.register(app: 'admin', role: driverId != null ? 'driver' : 'store', driverId: driverId); FirebaseMessaging.onMessage.listen((m) { final n = m.notification; if (n != null) NotificationService.instance.show(n.title ?? '', n.body ?? ''); }); } catch (_) {}
  try { await SupabaseService.initialize(); SupabaseService.client
      .channel('admin_orders_realtime')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'orders',
        callback: (payload) {
          final record = payload.newRecord;
          final assignedDriver = record['driver_id'] as String?;
          final id = record['id'] ?? '';
          final total = record['total'] ?? 0;
          if (driverId != null && assignedDriver == driverId) {
            NotificationService.instance.show('طلب توصيل جديد', 'طلب $id بمبلغ $total ر.ي — مخصص لك');
          } else if (driverId == null && assignedDriver == null) {
            NotificationService.instance.show('طلب استلام جديد', 'طلب $id بمبلغ $total ر.ي');
          }
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'orders',
        callback: (payload) {
          final record = payload.newRecord;
          final assignedDriver = record['driver_id'] as String?;
          final status = record['status'] ?? '';
          final id = record['id'] ?? '';
          if (driverId != null && assignedDriver == driverId) {
            NotificationService.instance.show('تحديث طلبك $id', 'الحالة: $status');
          } else if (driverId == null) {
            NotificationService.instance.show('تحديث طلب $id', 'الحالة: $status');
          }
        },
      )
      .subscribe(); } catch (_) {}

  runApp(
    Directionality(
      textDirection: TextDirection.rtl,
      child: Overlay(
        initialEntries: [
          OverlayEntry(builder: (_) => AdminApp()),
          OverlayEntry(builder: (_) => const AdminToolsOverlay()),
        ],
      ),
    ),
  );
}

class AdminApp extends StatefulWidget {
  AdminApp({super.key});

  final ProductsController products = ProductsController();
  final OrdersController orders = OrdersController();
  final SettingsController settings = SettingsController();
  final OffersController offers = OffersController();
  final DriversController drivers = DriversController();

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  bool _ready = false;
  String? _error;
  Driver? _savedDriver;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (mounted) setState(() => _ready = true); await Future.wait([
        widget.products.load(),
        widget.orders.load(),
        widget.settings.load(),
        widget.offers.load(),
        widget.drivers.load(),
      ]);
      _savedDriver = await DriverSession.restore();
      if (mounted) setState(() => _ready = true);
      _startRetry();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
      _startRetry();
    }
  }

  void _startRetry() {
    _retry?.cancel();
    _retry = Timer.periodic(const Duration(seconds: 8), (_) async {
      final allDone = widget.products.isLoaded && widget.offers.isLoaded && widget.settings.isLoaded;
      if (allDone) {
        _retry?.cancel();
        return;
      }
      if (!widget.products.isLoaded) await widget.products.load();
      if (!widget.offers.isLoaded) await widget.offers.load();
      if (!widget.settings.isLoaded) await widget.settings.load();
    });
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: BranchFilter.notifier,
      builder: (context, branchId, _) => MaterialApp(
      navigatorKey: AdminBridge.navKey,
      navigatorObservers: [AdminBridge.observer],
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightThemeFor(branchId),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _ready
          ? (_savedDriver != null
              ? DriverHomeScreen(
                  driver: _savedDriver!,
                  products: widget.products,
                  orders: widget.orders,
                  settings: widget.settings,
                  offers: widget.offers,
                  drivers: widget.drivers,
                )
              : AdminLoginScreen(
                  products: widget.products,
                  orders: widget.orders,
                  settings: widget.settings,
                  offers: widget.offers,
                  drivers: widget.drivers,
                ))
          : _error != null
              ? Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Color(0xFFD32F2F)),
                          const SizedBox(height: 16),
                          const Text('خطأ في الاتصال', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: _load, child: const Text('إعادة المحاولة')),
                        ],
                      ),
                    ),
                  ),
                )
              : const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    );
  }
}
