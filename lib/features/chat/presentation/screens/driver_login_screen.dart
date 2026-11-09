import 'package:flutter/material.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/models/driver_model.dart';
import '../../../../core/services/driver_session.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import 'driver_home_screen.dart';

class DriverLoginScreen extends StatefulWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const DriverLoginScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
  });

  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final TextEditingController _phone = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 9 || digits.length > 15) {
      setState(() => _error = 'أدخل رقم جوال صحيح.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final row = await SupabaseService.fetchDriverByPhone(digits);
      if (row == null) {
        setState(() {
          _loading = false;
          _error = 'لا يوجد مندوب نشط مسجل بهذا الرقم.';
        });
        return;
      }
      final driver = Driver.fromJson(row);
      DriverSession.login(driver);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => DriverHomeScreen(
            driver: driver,
            products: widget.products,
            orders: widget.orders,
            settings: widget.settings,
            offers: widget.offers,
            drivers: widget.drivers,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'تعذر التحقق، حاول مجددًا.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('دخول المندوب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
            ),
            child: const Row(
              children: [
                Icon(Icons.delivery_dining, color: AppColors.primary, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'ادخل برقم جوالك المسجل لدى الإدارة لعرض طلباتك ومحادثاتك.',
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: 'رقم الجوال',
              hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.surface,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _error != null ? const Color(0xFFD32F2F) : AppColors.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFD32F2F))),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _loading ? null : _submit,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: _loading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('دخول', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}