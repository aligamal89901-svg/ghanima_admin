import 'package:flutter/material.dart';
import 'core/app_constants.dart';
import 'core/controllers/offers_controller.dart';
import 'core/controllers/orders_controller.dart';
import 'core/controllers/products_controller.dart';
import 'core/controllers/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/admin_login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Future.wait([
      widget.products.load(),
      widget.orders.load(),
      widget.settings.load(),
      widget.offers.load(),
    ]);
    if (mounted) {
      setState(() => _ready = true);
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
          : const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
    );
  }
}