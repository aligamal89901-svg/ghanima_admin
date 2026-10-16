import 'package:flutter/material.dart';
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
        title: const Text('حذف المندوب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text('هل تريد حذف «${driver.name}» نهائيًا؟', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () { Navigator.of(dialogContext).pop(); drivers.delete(driver.id); },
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
        backgroundColor: AppColors.surface, elevation: 0,
        title: const Text('المندوبين', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => DriverFormScreen(drivers: drivers, driver: null))),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListenableBuilder(
        listenable: drivers,
        builder: (context, child) {
          final items = drivers.items;
          if (items.isEmpty) {
            return const Center(child: Text('لا يوجد مندوبين، أضف أول مندوب بزر +.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final driver = items[index];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: driver.photoUrl != null
                          ? Image.network(driver.photoUrl!, width: 56, height: 56, fit: BoxFit.cover, errorBuilder: (_, _, _) => _defaultAvatar())
                          : _defaultAvatar(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(driver.name, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(
                            '${driver.vehicleType == 'car' ? '🚗 سيارة' : '🏍️ دراجة'} • رسوم: ${driver.deliveryFee} ر.ي • أدنى طلب: ${driver.minOrder} ر.ي',
                            style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.edit_outlined, size: 20), color: AppColors.primary, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => DriverFormScreen(drivers: drivers, driver: driver)))),
                    IconButton(icon: const Icon(Icons.delete_outline, size: 20), color: const Color(0xFFD32F2F), onPressed: () => _confirmDelete(context, driver)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _defaultAvatar() {
    return Container(
      width: 56, height: 56,
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
      child: const Icon(Icons.person_outline, color: AppColors.primary, size: 26),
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

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    if (d != null) {
      _nameController.text = d.name;
      _phoneController.text = d.phone;
      _feeController.text = d.deliveryFee.toString();
      _minOrderController.text = d.minOrder.toString();
      _timeController.text = d.avgTimeMinutes.toString();
      _vehicleType = d.vehicleType;
      _photoUrl = d.photoUrl;
    }
  }

  @override
  void dispose() {
    _nameController.dispose(); _phoneController.dispose();
    _feeController.dispose(); _minOrderController.dispose(); _timeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512);
    if (file == null) return;
    
    setState(() => _isUploading = true);
    try {
      final bytes = await file.readAsBytes();
      final fileName = 'drivers/${widget.driver?.id ?? widget.drivers.nextId()}_${DateTime.now().millisecondsSinceEpoch}';
      final url = await SupabaseService.uploadImage(bytes, fileName);
      setState(() { _photoUrl = url; _isUploading = false; });
    } catch (e) {
      setState(() { _errorText = 'فشل رفع الصورة: $e'; _isUploading = false; });
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final fee = double.tryParse(_feeController.text.trim());
    final minOrder = double.tryParse(_minOrderController.text.trim());
    final time = int.tryParse(_timeController.text.trim());

    if (name.isEmpty || phone.isEmpty || fee == null || minOrder == null || time == null) {
      setState(() => _errorText = 'أكمل جميع الحقول المطلوبة بشكل صحيح.');
      return;
    }

    final driver = Driver(
      id: widget.driver?.id ?? widget.drivers.nextId(),
      name: name, phone: phone, vehicleType: _vehicleType,
      deliveryFee: fee, minOrder: minOrder, avgTimeMinutes: time,
      photoUrl: _photoUrl,
    );

    if (widget.driver == null) {
      widget.drivers.add(driver);
    } else {
      widget.drivers.update(driver);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface, elevation: 0,
        title: Text(widget.driver == null ? 'إضافة مندوب' : 'تعديل مندوب', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _isUploading ? null : _pickImage,
            child: Container(
              height: 120, width: 120,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
              child: _isUploading
                  ? const Center(child: CircularProgressIndicator())
                  : _photoUrl != null
                      ? ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(_photoUrl!, fit: BoxFit.cover))
                      : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_outlined, size: 36, color: AppColors.textSecondary), SizedBox(height: 8), Text('صورة (اختياري)', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: AppColors.textSecondary))]),
            ),
          ),
          const SizedBox(height: 16),
          _field(_nameController, 'الاسم الثلاثي'),
          const SizedBox(height: 12),
          _field(_phoneController, 'رقم الجوال', keyboard: TextInputType.phone),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _vehicleType, isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'motorcycle', child: Text('🏍️ دراجة نارية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary))),
                  DropdownMenuItem(value: 'car', child: Text('🚗 سيارة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary))),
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
            Text(_errorText!, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFD32F2F))),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _save,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Text('حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String hint, {TextInputType? keyboard}) {
    return TextField(
      controller: controller, keyboardType: keyboard,
      decoration: InputDecoration(
        hintText: hint, hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
        filled: true, fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary)),
      ),
    );
  }
}