import 'package:flutter/material.dart';
import '../../../../core/branch_filter.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/controllers/drivers_controller.dart';
import '../../../../core/models/driver_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';

class AdminDriversScreen extends StatelessWidget {
  final DriversController drivers;
  const AdminDriversScreen({super.key, required this.drivers});

  void _confirmDelete(BuildContext context, Driver driver) {
    
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'حذف المندوب',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        content: Text(
          'هل تريد حذف «${driver.name}» نهائيًا؟',
          style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              drivers.delete(driver.id);
            },
            child: const Text('حذف', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
          ),
        ],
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
          'المندوبين',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => DriverFormScreen(drivers: drivers, driver: null)),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListenableBuilder(
        listenable: drivers,
        builder: (context, child) {
          final items = drivers.items;
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'لا يوجد مندوبين، أضف أول مندوب بزر +.',
                style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final driver = items[index];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
 StatefulBuilder(builder: (ctx, setLocal) => BranchChoiceField(value: BranchFilter.formBranchId, onChanged: (v) { BranchFilter.formBranchId = v; BranchFilter.formTouched = true; setLocal(() {}); })),
 BranchFilterBar(onChanged: () { drivers.load(); }),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.background,
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: driver.photoUrl != null && driver.photoUrl!.isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                driver.photoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(Icons.person_outline, color: AppColors.primary, size: 26),
                              ),
                            )
                          : const Icon(Icons.person_outline, color: AppColors.primary, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            driver.name,
                            style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              _infoBadge(
                                icon: driver.vehicleType == 'car' ? Icons.directions_car : Icons.two_wheeler,
                                label: driver.vehicleType == 'car' ? 'سيارة' : 'دراجة',
                              ),
                              const SizedBox(width: 6),
                              _infoBadge(icon: Icons.payments_outlined, label: '${driver.deliveryFee.toStringAsFixed(0)} ر.ي'),
                              const SizedBox(width: 6),
                              _infoBadge(icon: Icons.shopping_bag_outlined, label: 'أدنى ${driver.minOrder.toStringAsFixed(0)}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: AppColors.primary,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => DriverFormScreen(drivers: drivers, driver: driver)),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: const Color(0xFFD32F2F),
                      onPressed: () => _confirmDelete(context, driver),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _infoBadge({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class DriverFormScreen extends StatefulWidget {
  final DriversController drivers;
  final Driver? driver;
  const DriverFormScreen({super.key, required this.drivers, this.driver});

  @override
  State<DriverFormScreen> createState() => _DriverFormScreenState();
}

class _DriverFormScreenState extends State<DriverFormScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _feeController = TextEditingController();
  final TextEditingController _minOrderController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();

  String _vehicleType = 'motorcycle';
  String? _photoUrl;
  String? _errorText;
  bool _isUploading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    if (d != null) {
      _nameController.text = d.name;
      _phoneController.text = d.phone;
      _feeController.text = d.deliveryFee.toStringAsFixed(0);
      _minOrderController.text = d.minOrder.toStringAsFixed(0);
      _timeController.text = d.avgTimeMinutes.toString();
      _vehicleType = d.vehicleType;
      _photoUrl = d.photoUrl;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _feeController.dispose();
    _minOrderController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512);
    if (file == null) return;

    setState(() => _isUploading = true);
    try {
      final bytes = await file.readAsBytes();
      final fileName = 'drivers/driver_${DateTime.now().millisecondsSinceEpoch}';
      final url = await SupabaseService.uploadImage(bytes, fileName);
      setState(() {
        _photoUrl = url;
        _isUploading = false;
      });
    } catch (e) {
      setState(() {
        _errorText = 'فشل رفع الصورة: $e';
        _isUploading = false;
      });
    }
  }

  void _removeImage() {
    setState(() {
      _photoUrl = null;
      _errorText = null;
    });
  }

  void _save() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final fee = double.tryParse(_feeController.text.trim());
    final minOrder = double.tryParse(_minOrderController.text.trim());
    final time = int.tryParse(_timeController.text.trim());

    if (name.isEmpty) {
      setState(() => _errorText = 'أدخل الاسم الثلاثي للمندوب.');
      return;
    }
    if (phone.length < 9 || phone.length > 15) {
      setState(() => _errorText = 'أدخل رقم جوال صحيح (9–15 رقمًا).');
      return;
    }
    if (fee == null || fee < 0) {
      setState(() => _errorText = 'أدخل رسوم التوصيل بشكل صحيح.');
      return;
    }
    if (minOrder == null || minOrder < 0) {
      setState(() => _errorText = 'أدخل الحد الأدنى للطلب بشكل صحيح.');
      return;
    }
    if (time == null || time <= 0) {
      setState(() => _errorText = 'أدخل متوسط وقت التوصيل بالدقائق.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    final driver = Driver(
      id: widget.driver?.id ?? widget.drivers.nextId(),
      name: name,
      phone: phone,
      vehicleType: _vehicleType,
      deliveryFee: fee,
      minOrder: minOrder,
      avgTimeMinutes: time,
      photoUrl: _photoUrl,
    );

    if (widget.driver == null) {
      widget.drivers.add(driver);
    } else {
      widget.drivers.update(driver);
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF2E9E63),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(milliseconds: 1500),
          content: Text(
            widget.driver == null ? 'تم إضافة المندوب بنجاح' : 'تم حفظ تعديلات المندوب',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          widget.driver == null ? 'إضافة مندوب' : 'تعديل مندوب',
          style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: _isUploading ? null : _pickImage,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.divider, width: 2),
                    ),
                    child: _isUploading
                        ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                        : _photoUrl != null && _photoUrl!.isNotEmpty
                            ? ClipOval(
                                child: Image.network(
                                  _photoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(Icons.add_photo_alternate_outlined, size: 32, color: AppColors.textSecondary),
                                ),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_outlined, size: 30, color: AppColors.textSecondary),
                                  SizedBox(height: 4),
                                  Text(
                                    'صورة اختيارية',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ),
                if (_photoUrl != null && _photoUrl!.isNotEmpty)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: GestureDetector(
                      onTap: _removeImage,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Color(0xFFD32F2F),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          StatefulBuilder(builder: (ctx, setLocal) => BranchChoiceField(value: BranchFilter.formBranchId, onChanged: (v) { BranchFilter.formBranchId = v; BranchFilter.formTouched = true; setLocal(() {}); })), _field(_nameController, 'الاسم الثلاثي'),
          const SizedBox(height: 12),
          _field(_phoneController, 'رقم الجوال', keyboard: TextInputType.phone),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _vehicleType,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: 'motorcycle',
                    child: Row(
                      children: [
                        Icon(Icons.two_wheeler, size: 18, color: AppColors.textPrimary),
                        SizedBox(width: 8),
                        Text('دراجة نارية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'car',
                    child: Row(
                      children: [
                        Icon(Icons.directions_car, size: 18, color: AppColors.textPrimary),
                        SizedBox(width: 8),
                        Text('سيارة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _vehicleType = value!),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _field(_feeController, 'رسوم التوصيل (ر.ي)', keyboard: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: _field(_minOrderController, 'أدنى طلب (ر.ي)', keyboard: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 12),
          _field(_timeController, 'متوسط وقت التوصيل (دقيقة)', keyboard: TextInputType.number),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFD32F2F).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD32F2F).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 16, color: Color(0xFFD32F2F)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFD32F2F),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _isSaving ? null : _save,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      'حفظ',
                      style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String hint, {TextInputType? keyboard}) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary)),
      ),
    );
  }
}