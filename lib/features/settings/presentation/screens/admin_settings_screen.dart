import 'package:flutter/material.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/models/store_settings_model.dart';
import '../../../../core/theme/app_theme.dart';

class AdminSettingsScreen extends StatefulWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;

  const AdminSettingsScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
  });

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _mapController = TextEditingController();
  final TextEditingController _shopPhoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  late List<StoreShift> _shifts;

  @override
  void initState() {
    super.initState();
    final settings = widget.settings.settings!;
    _addressController.text = settings.address;
    _mapController.text = settings.mapUrl;
    _shopPhoneController.text = settings.shopPhone;
    _noteController.text = settings.politeNote;
    _shifts = List.of(settings.shifts);
  }

  @override
  void dispose() {
    _addressController.dispose();
    _mapController.dispose();
    _shopPhoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.settings.save(
      StoreSettings(
        address: _addressController.text.trim(),
        mapUrl: _mapController.text.trim(),
        shopPhone: _shopPhoneController.text.trim(),
        politeNote: _noteController.text.trim(),
        shifts: _shifts,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          margin: EdgeInsets.fromLTRB(20, 0, 20, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          content: Text(
            'تم حفظ الإعدادات',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      );
    }
  }

  void _editShift(StoreShift? shift) {
    final labelController = TextEditingController(text: shift?.label ?? '');
    final openController = TextEditingController(text: shift?.openTime ?? '');
    final closeController = TextEditingController(text: shift?.closeTime ?? '');
    final phoneController = TextEditingController(text: shift?.phone ?? '');
    final whatsappController = TextEditingController(text: shift?.whatsapp ?? '');

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                shift == null ? 'إضافة فترة/رقم' : 'تعديل الفترة',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: labelController,
                decoration: const InputDecoration(hintText: 'اسم الفترة'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: openController,
                decoration: const InputDecoration(hintText: 'وقت البداية'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: closeController,
                decoration: const InputDecoration(hintText: 'وقت النهاية'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'رقم الاتصال'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: whatsappController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'رقم الواتساب'),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  final newShift = StoreShift(
                    id: shift?.id ??
                        's${DateTime.now().millisecondsSinceEpoch}',
                    label: labelController.text.trim(),
                    openTime: openController.text.trim(),
                    closeTime: closeController.text.trim(),
                    phone: phoneController.text.trim(),
                    whatsapp: whatsappController.text.trim().isEmpty
                        ? null
                        : whatsappController.text.trim(),
                  );
                  setState(() {
                    if (shift == null) {
                      _shifts.add(newShift);
                    } else {
                      final index = _shifts.indexWhere((s) => s.id == shift.id);
                      if (index != -1) _shifts[index] = newShift;
                    }
                  });
                  Navigator.of(sheetContext).pop();
                },
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'حفظ الفترة',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'إعدادات المتجر',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined, color: AppColors.primary),
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(_addressController, 'العنوان'),
          const SizedBox(height: 12),
          _field(_mapController, 'رابط الخريطة'),
          const SizedBox(height: 12),
          _field(_shopPhoneController, 'رقم المحل',
              keyboard: TextInputType.phone),
          const SizedBox(height: 12),
          _field(_noteController, 'ملاحظة الأوقات'),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'الفترات والأرقام',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _editShift(null),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'إضافة',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final shift in _shifts)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shift.label,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${shift.openTime} — ${shift.closeTime} • ${shift.phone.substring(3)}',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: AppColors.primary,
                    onPressed: () => _editShift(shift),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: const Color(0xFFD32F2F),
                    onPressed: () =>
                        setState(() => _shifts.removeWhere((s) => s.id == shift.id)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    TextInputType? keyboard,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          color: AppColors.textSecondary,
        ),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}