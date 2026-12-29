import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/services/admin_bridge.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../chat/presentation/screens/driver_login_screen.dart';
import '../../../orders/presentation/screens/admin_orders_screen.dart';
import '../../../orders/presentation/screens/store_orders_gate_screen.dart';

class AdminLoginScreen extends StatefulWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const AdminLoginScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
  });

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final TextEditingController _pinController = TextEditingController();
  bool _error = false;

  @override
  void initState() {
    super.initState();
    AdminBridge.dockVisible.value = true;
  }

  @override
  void dispose() {
    AdminBridge.dockVisible.value = false;
    _pinController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_pinController.text.trim() == AppConstants.adminPin) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => AdminOrdersScreen(
            products: widget.products,
            orders: widget.orders,
            settings: widget.settings,
            offers: widget.offers,
            drivers: widget.drivers,
          ),
        ),
      );
    } else {
      setState(() => _error = true);
    }
  }

  void _onDriverPressed() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DriverLoginScreen(
          products: widget.products,
          orders: widget.orders,
          settings: widget.settings,
          offers: widget.offers,
          drivers: widget.drivers,
        ),
      ),
    );
  }

  void _onStoreOrdersPressed() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StoreOrdersGateScreen(
          products: widget.products,
          orders: widget.orders,
          settings: widget.settings,
          offers: widget.offers,
          drivers: widget.drivers,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            Center(child: Center(child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.asset(
                'assets/images/store_logo.png',
                width: 420, height: 300,
                fit: BoxFit.contain,
              )),),
            ),),
            const SizedBox(height: 24),
            const Text(
              AppConstants.appName,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            const Text(
              'لوحة تحكم المدير',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: 'رمز الدخول',
                hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _error ? const Color(0xFFD32F2F) : AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
            if (_error) ...[
              const SizedBox(height: 8),
              const Text('الرمز غير صحيح، حاول مجددًا.', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFD32F2F))),
            ],
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _submit,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Text('دخول المدير', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _onDriverPressed,
              child: Container(
                height: 52,
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.primary)),
                alignment: Alignment.center,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.delivery_dining_outlined, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text('دخول المندوب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _onStoreOrdersPressed,
              child: Container(
                height: 52,
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
                alignment: Alignment.center,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.storefront_outlined, color: AppColors.textSecondary, size: 20),
                    SizedBox(width: 8),
                    Text('طلبات المتجر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}