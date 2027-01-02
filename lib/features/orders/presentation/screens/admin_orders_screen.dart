import 'package:flutter/material.dart';
import '../../../../core/branch_filter.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../admin_tools/admin_credit_screen.dart';
import '../../../admin_tools/admin_seasonal_screen.dart';
import '../../../auth/presentation/screens/admin_login_screen.dart';
import '../../../drivers/presentation/screens/admin_drivers_screen.dart';
import '../../../offers/presentation/screens/admin_offers_screen.dart';
import '../../../products/presentation/screens/admin_products_screen.dart';
import '../../../payments/presentation/screens/admin_payment_methods_screen.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';
import '../../../supports/presentation/screens/admin_support_screen.dart';
import '../../../admin_tools/admin_bulk_add_screen.dart';
import '../../../admin_tools/admin_bulk_images_screen.dart';

class AdminOrdersScreen extends StatelessWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;
  final DriversController drivers;

  const AdminOrdersScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
    required this.drivers,
  });

  Future<void> _openPickupCodeDialog(BuildContext context) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const _PickupCodeDialog(),
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم حفظ رمز استلام المتجر.')));
    }
  }

  void _logout(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => AdminLoginScreen(
          products: products,
          orders: orders,
          settings: settings,
          offers: offers,
          drivers: drivers,
        ),
      ),
    );
  }

  void _reloadAll() {
    products.load();
    offers.load();
    drivers.load();
    orders.load();
    settings.load();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text('لوحة الإدارة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [
          IconButton(icon: Icon(Icons.arrow_back, color: AppColors.textSecondary), tooltip: 'رجوع لاختيار المحل', onPressed: () => _logout(context)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(AppConstants.storeName, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 6),
                Text('إدارة المتجر فقط — الطلبات تُدار من دخول المندوب أو طلبات المتجر.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: Colors.white.withValues(alpha: 0.85), height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _MenuTile(
            icon: Icons.inventory_2_outlined,
            label: 'المنتجات والأصناف',
            note: 'إضافة وتعديل وحذف',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminProductsScreen(products: products, orders: orders, settings: settings))),
          ),
          _MenuTile(
            icon: Icons.photo_library_rounded,
            label: 'صور لعدة منتجات',
            note: 'حدد عدة صور واربطها بمنتجاتها',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminBulkImagesScreen(products: products))),
          ),
          _MenuTile(
            icon: Icons.playlist_add_rounded,
            label: 'إضافة عدة منتجات',
            note: 'الصق قائمة أو اكتبها سطراً سطراً',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminBulkAddScreen(products: products))),
          ),
          _MenuTile(
            icon: Icons.view_carousel_outlined,
            label: 'الأقسام والترتيب الموسمي',
            note: 'المصدر الوحيد لأقسام التطبيق',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AdminSeasonalScreen())),
          ),
          _MenuTile(
            icon: Icons.local_offer_outlined,
            label: 'العروض',
            note: 'إضافة وتعديل وحذف',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminOffersScreen(products: products, orders: orders, settings: settings, offers: offers))),
          ),
          _MenuTile(
            icon: Icons.delivery_dining_outlined,
            label: 'المندوبين',
            note: 'إضافة وتعديل وحذف المندوبين',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminDriversScreen(drivers: drivers))),
          ),
          _MenuTile(
            icon: Icons.payments_outlined,
            label: 'طرق الدفع',
            note: 'حسابات سعودية ويمنية وسعر الصرف',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AdminPaymentMethodsScreen())),
          ),
          _MenuTile(
            icon: Icons.account_balance_wallet_outlined,
            label: 'دفتر الحسابات',
            note: 'الآجل الموثق — للمدير فقط',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AdminCreditScreen())),
          ),
          _MenuTile(
            icon: Icons.support_agent,
            label: 'الدعم والشكاوى',
            note: 'استقبال رسائل العملاء والرد عليها',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminSupportScreen())),
          ),
          _MenuTile(
            icon: Icons.settings_outlined,
            label: 'إعدادات المتجر',
            note: 'الاسم والشعار والمعلومات',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminSettingsScreen(products: products, orders: orders, settings: settings))),
          ),
          _MenuTile(
            icon: Icons.lock_outline,
            label: 'رمز استلام المتجر',
            note: 'يُستخدم لدخول صفحة طلبات المتجر',
            onTap: () => _openPickupCodeDialog(context),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? note;
  final VoidCallback? onTap;

  const _MenuTile({required this.icon, required this.label, this.note, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  if (note != null) ...[
                    const SizedBox(height: 2),
                    Text(note!, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_left, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _PickupCodeDialog extends StatefulWidget {
  const _PickupCodeDialog();

  @override
  State<_PickupCodeDialog> createState() => _PickupCodeDialogState();
}

class _PickupCodeDialogState extends State<_PickupCodeDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _current = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final code = await SupabaseService.fetchStorePickupCode();
      if (!mounted) return;
      setState(() {
        _current = code ?? '';
        _controller.text = code ?? '';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر جلب الرمز الحالي.';
      });
    }
  }

  Future<void> _save() async {
    final code = _controller.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'الرمز 4 أحرف على الأقل.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await SupabaseService.saveStorePickupCode(code);
      if (!mounted) return;
      Navigator.of(context).pop(code);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'فشل الحفظ، حاول مجددًا.';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('رمز استلام المتجر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      content: _loading
          ? const SizedBox(height: 60, child: Center(child: CircularProgressIndicator()))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('هذا الرمز يُطلب عند فتح "طلبات المتجر" من شاشة الدخول. احفظه لدى موظفي الاستلام فقط.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary, height: 1.6)),
                const SizedBox(height: 14),
                if (_current.isNotEmpty) ...[
                  Text('الرمز الحالي (اضغط مطولاً للنسخ):', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.divider)),
                    child: SelectableText(
                      _current,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 2),
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  Text('لم يُحدَّد رمز لهذا المحل بعد. اكتب رمزاً واحفظه، وسيُطلب من موظفي الاستلام عند فتح طلبات المتجر.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.secondary)),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _controller,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    hintText: 'الرمز الجديد',
                    hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.background,
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _error != null ? const Color(0xFFD32F2F) : AppColors.divider)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.primary)),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFD32F2F))),
                ],
              ],
            ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('إلغاء', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
        TextButton(
          onPressed: _saving || _loading ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text('حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
      ],
    );
  }
}