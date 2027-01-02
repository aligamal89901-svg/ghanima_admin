import 'dart:async';
import 'dart:convert';
import '../../../../core/branch_filter.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/media_host.dart'; import '../../../../core/services/background_remover.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/data/admin_defaults.dart';
import '../../../../core/models/product_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';

class _ImageFrame extends StatelessWidget {
  final String? url;
  final double? aspect;
  final double size;
  final double radius;

  const _ImageFrame({required this.url, this.aspect, this.size = 56, this.radius = 12});

  Widget _raw(BoxFit fit) {
    final u = url;
    if (u == null || u.isEmpty) return _icon();
    if (u.startsWith('http')) {
      return Image.network(u, fit: fit, width: double.infinity, height: double.infinity, errorBuilder: (_, _, _) => _icon());
    }
    try {
      return Image.memory(base64Decode(u), fit: fit, width: double.infinity, height: double.infinity, errorBuilder: (_, _, _) => _icon());
    } catch (_) {
      return _icon();
    }
  }

  Widget _icon() => Center(child: Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: size * 0.45));

  @override
  Widget build(BuildContext context) {
    final has = url != null && url!.isNotEmpty;
    Widget frame = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.10), AppColors.primary.withValues(alpha: 0.04)]),
        ),
        child: has
            ? Stack(fit: StackFit.expand, children: [
                Transform.scale(
                  scale: 1.15,
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: _raw(BoxFit.cover),
                  ),
                ),
                Container(color: AppColors.surface.withValues(alpha: 0.62)),
                Padding(
                  padding: EdgeInsets.all(size * 0.08),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius * 0.8),
                    child: _raw(BoxFit.contain),
                  ),
                ),
              ])
            : _icon(),
      ),
    );
    if (aspect != null) return AspectRatio(aspectRatio: aspect!, child: frame);
    return SizedBox(width: size, height: size, child: frame);
  }
}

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

class _AdminProductsScreenState extends State<AdminProductsScreen> { final _searchController = TextEditingController(); String _query = ''; bool _showVisible = false; Timer? _debounce; @override void dispose() { _debounce?.cancel(); _searchController.dispose(); super.dispose(); }
  void _onQueryChanged(String v) { setState(() => _query = v); _debounce?.cancel(); _debounce = Timer(const Duration(milliseconds: 450), () => widget.products.startPaged(search: v, withImage: _showVisible)); }
  void _switchTab(bool visible) { if (_showVisible == visible) return; setState(() => _showVisible = visible); widget.products.startPaged(search: _query, withImage: visible); } Widget _tabsBar() { return ListenableBuilder(listenable: widget.products, builder: (context, child) { final loading = !widget.products.isLoaded; final visible = widget.products.visibleCount; final hidden = widget.products.hiddenCount; Widget tab(String label, bool selected, VoidCallback onTap) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(backgroundColor: selected ? AppColors.primary : AppColors.surface, foregroundColor: selected ? Colors.white : AppColors.textPrimary, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)))), child: Text(label, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700))))); return Container(color: AppColors.background, padding: const EdgeInsets.fromLTRB(12, 8, 12, 4), child: Row(children: [tab(loading ? 'غير ظاهر للعميل (…)' : 'غير ظاهر للعميل ($hidden)', !_showVisible, () => _switchTab(false)), tab(loading ? 'ظاهر للعميل (…)' : 'ظاهر للعميل ($visible)', _showVisible, () => _switchTab(true))])); }); } Widget _productActions(Product product) { Widget btn(String label, IconData icon, Color color, VoidCallback onTap) => Padding(padding: const EdgeInsets.only(top: 8, left: 6), child: OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 16), label: Text(label, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700)), style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))); void snack(String msg) { ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontFamily: AppTextStyles.fontFamily)))); } if (_showVisible && !product.isHidden) { return Wrap(children: [btn('إخفاء', Icons.visibility_off_outlined, const Color(0xFFD32F2F), () async { try { await widget.products.setHidden(product, true); } catch (_) { if (mounted) snack('فشل إخفاء المنتج من قاعدة البيانات'); return; } if (mounted) setState(() {}); if (mounted) snack('تم إخفاء «${product.name}» عن العميل'); }), btn(product.isOutOfStock ? 'إلغاء نفدت الكمية' : 'نفدت الكمية', Icons.inventory_2_outlined, product.isOutOfStock ? AppColors.primary : const Color(0xFFE65100), () async { await widget.products.setOutOfStock(product, !product.isOutOfStock); if (mounted) snack(product.isOutOfStock ? 'أصبح «${product.name}» متوفراً للطلب' : 'تم تعيين «${product.name}» كنفدت الكمية'); })]); } if (product.isHidden && product.hasImage) { return Wrap(children: [btn('إظهار للعميل', Icons.visibility_outlined, AppColors.primary, () async { try { await widget.products.setHidden(product, false); } catch (_) { if (mounted) snack('فشل إظهار المنتج من قاعدة البيانات'); return; } if (mounted) setState(() {}); if (mounted) snack('أصبح «${product.name}» ظاهراً للعميل'); })]); } return const Padding(padding: EdgeInsets.only(top: 6), child: Text('بلا صورة — أضف صورة ليظهر للعميل', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: Color(0xFFE65100), fontWeight: FontWeight.w700))); } Widget _searchBar() { return Container(color: AppColors.background, padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: TextField(controller: _searchController, onChanged: _onQueryChanged, textInputAction: TextInputAction.search, decoration: InputDecoration(hintText: 'ابحث عن منتج بالاسم…', hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary), prefixIcon: Icon(Icons.search, color: AppColors.primary), suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); setState(() => _query = ''); }), filled: true, fillColor: AppColors.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.35))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary, width: 1.5)), ), ), ); }
  Map<String, String> _names = {};

  @override
  void initState() {
    super.initState();
    _loadNames();
    if (!widget.products.paged || widget.products.items.isEmpty) widget.products.startPaged(withImage: _showVisible);
  }

  Future<void> _loadNames() async {
    try {
      final s = await Supabase.instance.client.from('store_settings').select('category_names').eq('branch_id', BranchFilter.settingsId).maybeSingle();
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
        title: Text('حذف المنتج', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text('هل تريد حذف «${product.name}» نهائيًا؟', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              () async { try { await widget.products.delete(product.id); if (mounted) { setState(() {}); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف المنتج نهائياً من قاعدة البيانات'))); } } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل حذف المنتج من قاعدة البيانات'))); } }();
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
        title: Text('المنتجات', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [
          IconButton(
            icon: Icon(Icons.settings_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AdminSettingsScreen(products: widget.products, orders: widget.orders, settings: widget.settings),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => ProductFormScreen(products: widget.products, product: null))),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(children: [_searchBar(), _tabsBar(), Expanded(child: ListenableBuilder(
        listenable: widget.products,
        builder: (context, child) {
          final items = widget.products.items; final more = widget.products.hasMore;
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.isEmpty ? 2 : items.length + 1 + (more ? 1 : 0),
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) return const SizedBox.shrink();
          if (items.isEmpty) {
            if (!widget.products.isLoaded) return Padding(padding: const EdgeInsets.all(32), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)), const SizedBox(height: 14), Text('جارٍ تحميل المنتجات…', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary))])));
            if (widget.products.loadError != null) return Padding(padding: const EdgeInsets.all(24), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off_rounded, size: 40, color: Color(0xFFD32F2F)), const SizedBox(height: 12), Text(widget.products.loadError!, textAlign: TextAlign.center, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12)), const SizedBox(height: 14), OutlinedButton.icon(onPressed: () => widget.products.startPaged(search: _query, withImage: _showVisible), icon: const Icon(Icons.refresh, size: 18), label: const Text('إعادة المحاولة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700)))])));
            return Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(_query.trim().isNotEmpty ? 'لا منتجات مطابقة لبحثك.' : (_showVisible ? 'لا منتجات ظاهرة للعميل.' : 'لا منتجات غير ظاهرة للعميل.'))));
          }
          if (items.isNotEmpty && index > items.length) {
            WidgetsBinding.instance.addPostFrameCallback((_) => widget.products.nextPage());
            return const Padding(padding: EdgeInsets.all(18), child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))));
          }
          final product = items[index - 1];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
                child: Row(
                  children: [
                    Opacity(opacity: product.isHidden ? 0.35 : 1, child: _ImageFrame(url: product.imageUrl, size: 56)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.name, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w600, color: product.isHidden ? AppColors.textSecondary : AppColors.textPrimary)), if (product.isHidden) Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF616161), borderRadius: BorderRadius.circular(999)), child: const Text('مخفي عن العميل', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                          const SizedBox(height: 2),
                          Text('${product.price.toStringAsFixed(2)} ${AppConstants.currency} • ${_catName(product.categoryId)}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
_productActions(product),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: AppColors.primary,
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => ProductFormScreen(products: widget.products, product: product))),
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
      ),
    ]),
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
  String? _imageBase64; String? _originalImageBase64; bool _bgRemoved = false; bool _processingImage = false; bool _cancelBgRemoval = false;
  List<String> _extraImages = <String>[]; List<String> _videos = <String>[]; bool _uploadingMedia = false;
  String? _errorText; bool _saving = false;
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
      _extraImages = List<String>.from(product.images);
      _videos = List<String>.from(product.videos);
    }
    _loadCats();
  }

  Future<void> _loadCats() async {
    try {
      final s = await Supabase.instance.client.from('store_settings').select('category_order,category_names').eq('branch_id', BranchFilter.settingsId).maybeSingle();
      final order = List<String>.from((s?['category_order'] as List?) ?? []);
      final names = Map<String, dynamic>.from((s?['category_names'] as Map?) ?? {});
      final list = <Map<String, String>>[
        for (final id in order) {'id': id, 'name': (names[id] as String?) ?? id},
      ];
      if (mounted) {
        setState(() {
          _cats = list;
          _categoryId ??= list.isNotEmpty ? list.first['id'] : null;
          if (_categoryId != null && !list.any((c) => c['id'] == _categoryId)) {
            list.add({'id': _categoryId!, 'name': (names[_categoryId] as String?) ?? _categoryId!});
          }
        });
      }
    } catch (_) {}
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
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1024);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() { _originalImageBase64 = base64Encode(bytes); _imageBase64 = _originalImageBase64; _bgRemoved = false; _cancelBgRemoval = false; _processingImage = BackgroundRemover.isSupported; }); if (!BackgroundRemover.isSupported) return; final cleaned = await BackgroundRemover.removeToWhite(bytes: bytes, filePath: file.path); if (!mounted || _cancelBgRemoval) return; if (cleaned != null) { setState(() { _imageBase64 = base64Encode(cleaned); _bgRemoved = true; _processingImage = false; }); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إزالة الخلفية ووضع المنتج على خلفية بيضاء'))); } else { setState(() => _processingImage = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّرت إزالة الخلفية، تم إبقاء الصورة الأصلية: ${BackgroundRemover.lastError ?? ''}'), duration: const Duration(seconds: 8))); }
  }

  Future<void> _save() async { if (_processingImage) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انتظر اكتمال إزالة الخلفية أو ألغها أولاً'))); return; } if (_saving) return;
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final unit = _unitController.text.trim();

    if (name.isEmpty || price == null || unit.isEmpty) {
      setState(() => _errorText = 'أكمل الحقول المطلوبة (الاسم، السعر، الوحدة).');
      return;
    }
    if (_categoryId == null) {
      setState(() => _errorText = 'اختر القسم الذي يظهر فيه المنتج (أضف أقساماً من صفحة الأقسام أولاً).');
      return;
    }

    var cover = _imageBase64;
    if (cover != null && cover.isNotEmpty && !cover.startsWith('http')) {
      setState(() => _saving = true);
      try {
        final id = widget.product?.id ?? widget.products.nextId();
        cover = await MediaHost.uploadImage(
          base64Decode(cover),
          'products/${id}_cover_${DateTime.now().millisecondsSinceEpoch}',
        );
        if (mounted) setState(() => _imageBase64 = cover);
      } catch (e) {
        if (mounted) {
          setState(() {
            _saving = false;
            _errorText = 'تعذّر رفع صورة المنتج: $e';
          });
        }
        return;
      }
    }

    final product = Product(
      id: widget.product?.id ?? widget.products.nextId(),
      name: name,
      price: price,
      unit: unit,
      categoryId: _categoryId!,
      description: _descriptionController.text.trim(),
      imageUrl: cover, isHidden: widget.product?.isHidden ?? false, isOutOfStock: widget.product?.isOutOfStock ?? false,
      images: _extraImages, videos: _videos,
    );

    setState(() { _saving = true; _errorText = null; }); try { if (widget.product == null) {
      await widget.products.add(product);
    } else {
      await widget.products.update(product);
    }
    if (!mounted) return; Navigator.of(context).pop(); } catch (e) { if (!mounted) return; setState(() { _saving = false; _errorText = 'لم يتم الحفظ في قاعدة البيانات: $e'; }); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('لم يتم حفظ المنتج: $e'), action: SnackBarAction(label: 'إعادة المحاولة', onPressed: _save))); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(widget.product == null ? 'إضافة منتج' : 'تعديل منتج', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Column(mainAxisSize: MainAxisSize.min, children: [_ImageFrame(url: _imageBase64, aspect: 1.0, size: 300, radius: 16), if (_processingImage) Padding(padding: const EdgeInsets.only(top: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: 8), const Text('جارٍ إزالة الخلفية…'), TextButton(onPressed: () => setState(() { _cancelBgRemoval = true; _processingImage = false; }), child: const Text('إلغاء وإبقاء الأصلية'))])), if (_bgRemoved && !_processingImage) TextButton.icon(onPressed: () => setState(() { _imageBase64 = _originalImageBase64; _bgRemoved = false; }), icon: const Icon(Icons.undo, size: 18), label: const Text('إلغاء إزالة الخلفية (إبقاء الأصلية)')), if (BackgroundRemover.isSupported && !_processingImage && !_bgRemoved) const Padding(padding: EdgeInsets.only(top: 4), child: Text('تُزال خلفية صورة المنتج تلقائياً على الجوال وتُحفظ على خلفية بيضاء', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)))]),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.crop_free_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('إرشادات صورة المنتج', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                ]),
                const SizedBox(height: 6),
                Text(
                  'المقاس الموصى به: مربع 1024×1024 أو أكبر، المنتج في المنتصف ويشغل ~80% من المساحة، خلفية سادة أو شفافة.\nالمعاينة أعلاه هي نفس إطار العرض في تطبيق العميل: المنتج يظهر كاملاً (contain) بحواف منحنية فوق خلفية ضبابية من نفس الصورة — لا قصّ للمنتج أبداً.\nالصور الطولية أو العرضية تعمل أيضاً: يُحتوى المنتج كاملاً وتُملأ المساحة بالخلفية الضبابية.',
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, height: 1.7, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StatefulBuilder(builder: (ctx, setLocal) => BranchChoiceField(value: BranchFilter.formBranchId, onChanged: (v) { BranchFilter.formBranchId = v; BranchFilter.formTouched = true; setLocal(() {}); })), _field(_nameController, 'اسم المنتج'),
          const SizedBox(height: 12),
          _field(_priceController, 'السعر', keyboard: TextInputType.number),
          const SizedBox(height: 12),
          _field(_unitController, 'الوحدة (مثال: لكل كجم)'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _categoryId,
                isExpanded: true,
                hint: Text('اختر القسم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)),
                items: [
                  for (final category in _cats)
                    DropdownMenuItem(
                      value: category['id'],
                      child: Text(category['name']!, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary)),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ),
          ),
          if (_cats.isEmpty) ...[
            const SizedBox(height: 8),
            Text('لا أقسام بعد — أضفها من لوحة الإدارة ← الأقسام والترتيب الموسمي.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.secondary)),
          ],
          const SizedBox(height: 12),
          _field(_descriptionController, 'الوصف', lines: 3),
          const SizedBox(height: 16),
          _mediaSection(),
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
                gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickExtraImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 85, maxWidth: 1400);
    if (files.isEmpty) return;
    setState(() => _uploadingMedia = true);
    final id = widget.product?.id ?? widget.products.nextId();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    var i = 0;
    var failedRemoval = 0;
    for (final f in files) {
      try {
        var bytes = await f.readAsBytes();
        // كل صورة إضافية تُزال خلفيتها مثل صورة الغلاف تماماً، وتُحفظ على أبيض.
        if (BackgroundRemover.isSupported) {
          final cleaned = await BackgroundRemover.removeToWhite(bytes: bytes, filePath: f.path);
          if (cleaned != null) {
            bytes = cleaned;
          } else {
            failedRemoval++;
          }
        }
        final url = await MediaHost.uploadImage(bytes, 'products/${id}_${stamp}_${i++}');
        if (mounted) setState(() => _extraImages.add(url));
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر رفع إحدى الصور')));
        }
      }
    }
    if (mounted) setState(() => _uploadingMedia = false);
    if (mounted && failedRemoval > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$failedRemoval صورة تعذّرت إزالة خلفيتها ورفعت كما هي'),
        duration: const Duration(seconds: 6),
      ));
    }
  }

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final file = await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 2));
    if (file == null) return;
    setState(() => _uploadingMedia = true);
    try {
      final bytes = await file.readAsBytes();
      final id = widget.product?.id ?? widget.products.nextId();
      final url = await MediaHost.uploadVideo(bytes, 'products/${id}_v_${DateTime.now().millisecondsSinceEpoch}');
      if (mounted) setState(() => _videos.add(url));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر رفع الفيديو')));
      }
    }
    if (mounted) setState(() => _uploadingMedia = false);
  }

  Widget _mediaSection() {
    final label = TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary);
    final hint = TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary, height: 1.6);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('صور إضافية', style: label)),
          TextButton.icon(
            onPressed: _uploadingMedia ? null : _pickExtraImages,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
            label: const Text('إضافة صور'),
          ),
        ]),
        if (_extraImages.isEmpty)
          Text(BackgroundRemover.isSupported
              ? 'الصورة أعلاه هي الغلاف. أضف هنا بقية صور المنتج — تُزال خلفية كل صورة تلقائياً وتُحفظ على أبيض.'
              : 'الصورة أعلاه هي الغلاف. أضف هنا بقية صور المنتج.', style: hint)
        else
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _extraImages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (c, i) => Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _extraImages[i],
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(width: 80, height: 80, color: AppColors.background, child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondary)),
                  ),
                ),
                Positioned(
                  top: 2,
                  left: 2,
                  child: InkWell(
                    onTap: () => setState(() => _extraImages.removeAt(i)),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.close, size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Text('فيديوهات', style: label)),
          TextButton.icon(
            onPressed: _uploadingMedia ? null : _pickVideo,
            icon: const Icon(Icons.videocam_outlined, size: 18),
            label: const Text('إضافة فيديو'),
          ),
        ]),
        if (_videos.isEmpty)
          Text('لا فيديوهات بعد — الفيديو القصير (حتى دقيقتين) يظهر للعميل في صفحة المنتج.', style: hint)
        else
          for (final v in _videos)
            Row(children: [
              Icon(Icons.movie_outlined, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(child: Text(v.split('/').last, style: hint, overflow: TextOverflow.ellipsis)),
              IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _videos.remove(v))),
            ]),
        if (_uploadingMedia)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 8),
              Text('جارٍ الرفع…', style: hint),
            ]),
          ),
      ]),
    );
  }

  Widget _field(TextEditingController controller, String hint, {TextInputType? keyboard, int lines = 1}) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.divider)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary)),
      ),
    );
  }
}
