import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/branch_filter.dart';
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
  int? _pickedBranch;
  bool _branchesReady = false;

  @override
  void initState() {
    super.initState();
    AdminBridge.dockVisible.value = true;
    BranchFilter.load().then((_) {
      if (mounted) setState(() => _branchesReady = true);
    });
  }

  Future<void> _pickBranch(int id) async {
    await BranchFilter.select(id);
    if (!mounted) return;
    setState(() {
      _pickedBranch = id;
      _error = false;
      _pinController.clear();
    });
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
    if (_pickedBranch == null) return _buildBranchPicker();
    final branch = BranchFilter.selected;
    final primary = branchColor(_pickedBranch!);
    final primaryDark = branchColorDark(_pickedBranch!);
    return Scaffold(
      backgroundColor: branchBackground(_pickedBranch ?? 1),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'المحل: ${BranchFilter.nameFor(_pickedBranch!)}',
                    style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: branchColor(_pickedBranch ?? 1)),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _pickedBranch = null),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('تغيير المحل', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: SizedBox(
                  width: 420,
                  height: 300,
                  child: branch.logoUrl.isEmpty
                      ? Image.asset(
                          'assets/images/store_logo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        )
                      : Image.network(
                          branch.logoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Image.asset(
                            'assets/images/store_logo.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'إدارة ${BranchFilter.nameFor(BranchFilter.settingsId)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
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
                  borderSide: BorderSide(color: primary),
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
                  gradient: LinearGradient(colors: [primary, primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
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
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: primary)),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.delivery_dining_outlined, color: primary, size: 20),
                    SizedBox(width: 8),
                    Text('دخول المندوب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: primary)),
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

  /// أول خطوة: اختيار المحل. بعده فقط يُطلب رمز الدخول، وكل شاشة تفتح على محل واحد.
  Widget _buildBranchPicker() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(Icons.storefront_rounded, size: 46, color: AppColors.primary),
              const SizedBox(height: 14),
              const Text(
                'اختر المحل',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'كل محل له طلباته وإعداداته وعروضه، والمنتجات مشتركة بين المحلين.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, height: 1.6, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              if (!_branchesReady)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
              else
                for (final b in BranchFilter.branches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GestureDetector(
                      onTap: () => _pickBranch(b.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: AppColors.divider)),
                              clipBehavior: Clip.antiAlias,
                              child: b.logoUrl.isEmpty
                                  ? const Icon(Icons.store, color: AppColors.textSecondary)
                                  : Image.network(b.logoUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.store, color: AppColors.textSecondary)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b.name, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                  if (b.address.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(b.address, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary)),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    ),
                  ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
