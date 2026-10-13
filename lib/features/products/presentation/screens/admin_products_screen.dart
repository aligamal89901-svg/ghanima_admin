import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/data/admin_defaults.dart';
import '../../../../core/models/category_model.dart';
import '../../../../core/models/product_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';

class AdminProductsScreen extends StatelessWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;

  const AdminProductsScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
  });

  void _confirmDelete(BuildContext context, Product product) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'حذف المنتج',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'هل تريد حذف «${product.name}» نهائيًا؟',
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'تراجع',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              products.delete(product.id);
            },
            child: const Text(
              'حذف',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD32F2F),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryById = {
      for (final category in AdminDefaults.categories) category.id: category,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'المنتجات',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AdminSettingsScreen(
                  products: products,
                  orders: orders,
                  settings: settings,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                ProductFormScreen(products: products, product: null),
          ),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListenableBuilder(
        listenable: products,
        builder: (context, child) {
          final items = products.items;
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد منتجات، أضف أول منتج بزر +.',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final product = items[index];
              final category = categoryById[product.categoryId];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    _productThumb(product, category),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${product.price.toStringAsFixed(2)} ${AppConstants.currency} • ${category?.name ?? ''}',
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
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ProductFormScreen(
                            products: products,
                            product: product,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: const Color(0xFFD32F2F),
                      onPressed: () => _confirmDelete(context, product),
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

  Widget _productThumb(Product product, Category? category) {
    final url = product.imageUrl;
    if (url != null && url.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url.startsWith('http')
            ? Image.network(url, width: 56, height: 56, fit: BoxFit.cover)
            : Image.memory(base64Decode(url),
                width: 56, height: 56, fit: BoxFit.cover),
      );
    }
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: category?.color ?? AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(category?.icon ?? Icons.shopping_bag_outlined,
          color: AppColors.primary, size: 26),
    );
  }
}

class ProductFormScreen extends StatefulWidget {
  final ProductsController products;
  final Product? product;

  const ProductFormScreen({super.key, required this.products, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String? _categoryId;
  String? _imageUrl;
  bool _uploading = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = product.price.toString();
      _unitController.text = product.unit;
      _descriptionController.text = product.description;
      _categoryId = product.categoryId;
      _imageUrl = product.imageUrl;
    } else {
      _categoryId = AdminDefaults.categories.first.id;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 60,
      maxWidth: 512,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _uploading = true;
      _errorText = null;
    });
    try {
      final url = await SupabaseService.uploadImage(
        bytes,
        'product_${DateTime.now().millisecondsSinceEpoch}',
      );
      if (mounted) setState(() => _imageUrl = url);
    } catch (e) {
      debugPrint('Upload image error: $e');
      if (mounted) {
        setState(() => _errorText = 'فشل رفع الصورة، تحقق من الاتصال والـ Bucket.');
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final unit = _unitController.text.trim();

    if (name.isEmpty || price == null || unit.isEmpty) {
      setState(() => _errorText = 'أكمل الحقول المطلوبة (الاسم، السعر، الوحدة).');
      return;
    }

    String? imageUrl = _imageUrl;
    if (imageUrl != null &&
        imageUrl.isNotEmpty &&
        !imageUrl.startsWith('http')) {
      setState(() => _uploading = true);
      try {
        imageUrl = await SupabaseService.uploadImage(
          base64Decode(imageUrl),
          'product_${DateTime.now().millisecondsSinceEpoch}',
        );
      } catch (e) {
        debugPrint('Migrate image error: $e');
      } finally {
        if (mounted) setState(() => _uploading = false);
      }
    }

    if (!mounted) return;

    final product = Product(
      id: widget.product?.id ?? widget.products.nextId(),
      name: name,
      price: price,
      unit: unit,
      categoryId: _categoryId ?? AdminDefaults.categories.first.id,
      description: _descriptionController.text.trim(),
      imageUrl: imageUrl,
    );

    if (widget.product == null) {
      widget.products.add(product);
    } else {
      widget.products.update(product);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          widget.product == null ? 'إضافة منتج' : 'تعديل منتج',
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _uploading ? null : _pickImage,
            child: Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: _uploading
                  ? const Center(child: CircularProgressIndicator())
                  : _imageUrl != null && _imageUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: _imageUrl!.startsWith('http')
                              ? Image.network(_imageUrl!, fit: BoxFit.cover)
                              : Image.memory(base64Decode(_imageUrl!),
                                  fit: BoxFit.cover),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                size: 36, color: AppColors.textSecondary),
                            SizedBox(height: 8),
                            Text(
                              'إضافة صورة المنتج',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
            ),
          ),
          const SizedBox(height: 16),
          _field(_nameController, 'اسم المنتج'),
          const SizedBox(height: 12),
          _field(_priceController, 'السعر', keyboard: TextInputType.number),
          const SizedBox(height: 12),
          _field(_unitController, 'الوحدة (مثال: لكل كجم)'),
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
                value: _categoryId,
                isExpanded: true,
                items: [
                  for (final category in AdminDefaults.categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(
                        category.name,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(_descriptionController, 'الوصف', lines: 3),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFD32F2F),
              ),
            ),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _uploading ? null : _save,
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
              child: const Text(
                'حفظ',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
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
    int lines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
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
