import 'package:flutter/material.dart';
import 'core/app_constants.dart';
import 'core/controllers/offers_controller.dart';
import 'core/controllers/orders_controller.dart';
import 'core/controllers/products_controller.dart';
import 'core/controllers/settings_controller.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/admin_login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(AdminApp());
}

class AdminApp extends StatefulWidget {
  AdminApp({super.key});

  final ProductsController products = ProductsController();
  final OrdersController orders = OrdersController();
  final SettingsController settings = SettingsController();
  final OffersController offers = OffersController();

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await Future.wait([
        widget.products.load(),
        widget.orders.load(),
        widget.settings.load(),
        widget.offers.load(),
      ]);
      if (mounted) {
        setState(() => _ready = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: _ready
          ? AdminLoginScreen(
              products: widget.products,
              orders: widget.orders,
              settings: widget.settings,
              offers: widget.offers,
            )
          : _error != null
              ? Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 48, color: Color(0xFFD32F2F)),
                          const SizedBox(height: 16),
                          const Text(
                            'خطأ في الاتصال',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _load,
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
    );
  }
}