import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/data/admin_defaults.dart';
import '../../../../core/models/product_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';

class AdminProductsScreen extends StatefulWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;

  const AdminProductsScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
  });

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  Map<String, String> _names = {};

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    try {
      final s = await Supabase.instance.client.from('store_settings').select('category_names').maybeSingle();
      final m = Map<String, dynamic>.from((s?['category_names'] as Map?) ?? {});
      if (mounted) setState(() => _names = {for (final e in m.entries) e.key: e.value as String});
    } catch (_) {}
  }

  String _catName(String id) => _names[id] ?? AdminDefaults.categories.where((c) => c.id == id).map((c) => c.name).firstOrNull ?? id;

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
              widget.products.delete(product.id);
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
                  products: widget.products,
                  orders: widget.orders,
                  settings: widget.settings,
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
                ProductFormScreen(products: widget.products, product: null),
          ),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListenableBuilder(
        listenable: widget.products,
        builder: (context, child) {
          final items = widget.products.items;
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
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    _productThumb(product),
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
                            '${product.price.toStringAsFixed(2)} ${AppConstants.currency} • ${_catName(product.categoryId)}',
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
                            products: widget.products,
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

  Widget _productThumb(Product product) {
    if (product.imageUrl != null && product.imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          base64Decode(product.imageUrl!),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: 26),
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
  String? _imageBase64;
  String? _errorText;
  List<Map<String, String>> _cats = [];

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
      _imageBase64 = product.imageUrl;
    }
    _loadCats();
  }

  Future<void> _loadCats() async {
    try {
      final s = await Supabase.instance.client.from('store_settings').select('category_order,category_names').maybeSingle();
      final order = List<String>.from((s?['category_order'] as List?) ?? []);
      final names = Map<String, dynamic>.from((s?['category_names'] as Map?) ?? {});
      final list = <Map<String, String>>[
        for (final id in order) {'id': id, 'name': (names[id] as String?) ?? id},
      ];
      if (list.isEmpty) {
        for (final c in AdminDefaults.categories) {
          list.add({'id': c.id, 'name': c.name});
        }
      }
      if (mounted) {
        setState(() {
          _cats = list;
          _categoryId ??= list.isNotEmpty ? list.first['id'] : null;
          if (_categoryId != null && !list.any((c) => c['id'] == _categoryId)) {
            list.add({'id': _categoryId!, 'name': (names[_categoryId] as String?) ?? _categoryId!});
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cats = [for (final c in AdminDefaults.categories) {'id': c.id, 'name': c.name}];
          _categoryId ??= _cats.isNotEmpty ? _cats.first['id'] : null;
        });
      }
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
    setState(() => _imageBase64 = base64Encode(bytes));
  }

  void _save() {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final unit = _unitController.text.trim();

    if (name.isEmpty || price == null || unit.isEmpty) {
      setState(() => _errorText = 'أكمل الحقول المطلوبة (الاسم، السعر، الوحدة).');
      return;
    }
    if (_categoryId == null) {
      setState(() => _errorText = 'اختر القسم الذي يظهر فيه المنتج.');
      return;
    }

    final product = Product(
      id: widget.product?.id ?? widget.products.nextId(),
      name: name,
      price: price,
      unit: unit,
      categoryId: _categoryId!,
      description: _descriptionController.text.trim(),
      imageUrl: _imageBase64,
    );

    if (widget.product == null) {
      widget.products.add(product);
    } else {
      widget.products.update(product);
    }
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
            onTap: _pickImage,
            child: Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: _imageBase64 != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        base64Decode(_imageBase64!),
                        fit: BoxFit.cover,
                      ),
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
                hint: Text('اختر القسم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)),
                items: [
                  for (final category in _cats)
                    DropdownMenuItem(
                      value: category['id'],
                      child: Text(
                        category['name']!,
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
            onTap: _save,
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