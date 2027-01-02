import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/controllers/products_controller.dart';
import '../../../core/models/product_model.dart';
import '../../../core/services/background_remover.dart';
import '../../../core/media_host.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';

/// إضافة صور لعدة منتجات مرة واحدة: تختار صوراً كثيرة، تحدد كل صورة لمنتجها،
/// وتُنزع الخلفية تلقائياً على الأندرويد، ثم تُحفظ كلها بضغطة واحدة.
class AdminBulkImagesScreen extends StatefulWidget {
  final ProductsController products;
  const AdminBulkImagesScreen({super.key, required this.products});

  @override
  State<AdminBulkImagesScreen> createState() => _AdminBulkImagesScreenState();
}

class _BulkImage {
  Uint8List bytes;
  String name;
  Product? product;
  bool removed;
  bool saving;
  bool done;
  String? error;
  _BulkImage(this.bytes, this.name, {this.removed = false, this.saving = false, this.done = false});
}

class _AdminBulkImagesScreenState extends State<AdminBulkImagesScreen> {
  final List<_BulkImage> _items = [];
  bool _picking = false;
  bool _saving = false;
  String? _progress;
  String? _result;

  @override
  void initState() {
    super.initState();
    // منتقي المنتجات يحتاج القائمة كاملة، لا صفحة واحدة.
    if (!widget.products.isLoaded || widget.products.paged) widget.products.load(force: true);
  }

  Future<void> _pick() async {
    setState(() {
      _picking = true;
      _result = null;
    });
    try {
      final files = await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1024);
      for (final f in files) {
        final bytes = await f.readAsBytes();
        var current = bytes;
        var removed = false;
        if (BackgroundRemover.isSupported) {
          setState(() => _progress = 'إزالة الخلفية: ${_items.length + 1} من ${files.length}');
          final cleaned = await BackgroundRemover.removeToWhite(bytes: bytes, filePath: f.path);
          if (cleaned != null) {
            current = cleaned;
            removed = true;
          }
        }
        _items.add(_BulkImage(current, f.name, removed: removed));
        if (mounted) setState(() {});
      }
    } catch (_) {
      if (mounted) setState(() => _result = 'تعذّر فتح الصور. جرّب مرة أخرى.');
    }
    if (mounted) {
      setState(() {
        _picking = false;
        _progress = null;
      });
    }
  }

  Future<void> _chooseProduct(_BulkImage item) async {
    final picked = await showDialog<Product>(
      context: context,
      builder: (ctx) => _ProductPickerDialog(products: widget.products.items),
    );
    if (picked != null && mounted) setState(() => item.product = picked);
  }

  Future<void> _saveAll() async {
    final ready = _items.where((i) => i.product != null && !i.done).toList();
    if (ready.isEmpty) {
      setState(() => _result = 'حدد منتجاً لكل صورة أولاً.');
      return;
    }
    setState(() {
      _saving = true;
      _result = null;
    });
    var ok = 0;
    var failed = 0;
    for (var i = 0; i < ready.length; i++) {
      final item = ready[i];
      setState(() {
        item.saving = true;
        _progress = 'جارٍ الرفع: ${i + 1} من ${ready.length}';
      });
      try {
        final stamp = DateTime.now().millisecondsSinceEpoch;
        final url = await MediaHost.uploadImage(item.bytes, 'products/${item.product!.id}_$stamp');
        await widget.products.update(item.product!.copyWith(imageUrl: url));
        item.done = true;
        ok++;
      } catch (e) {
        item.error = 'فشل رفع الصورة';
        failed++;
      }
      item.saving = false;
      if (mounted) setState(() {});
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _progress = null;
      _result = 'تم حفظ صورة $ok منتجاً'
          '${failed > 0 ? '، وفشل $failed (تحقق من الاتصال وحاول مرة أخرى)' : ''}.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _items.where((i) => i.product != null && !i.done).length;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          'صور لعدة منتجات',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _picking || _saving ? null : _pick,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_photo_alternate_rounded),
        label: const Text('اختر صوراً'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Text(
            'اختر عدة صور مرة واحدة، وإزالة الخلفية تعمل تلقائياً على الجوال. بعدها حدد لكل صورة منتجها ثم اضغط حفظ الكل.',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
          if (_progress != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 8),
                Text(
                  _progress!,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          for (final item in _items)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(item.bytes, width: 56, height: 56, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.product?.name ?? 'لم تحدد منتجاً',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: item.product == null ? AppColors.secondary : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.error ??
                              (item.done
                                  ? 'تم الحفظ'
                                  : (item.removed ? 'أُزيلت الخلفية' : (BackgroundRemover.isSupported ? 'بلا إزالة خلفية' : 'إزالة الخلفية على الجوال فقط'))),
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11,
                            color: item.done ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: item.done || _saving ? null : () => _chooseProduct(item),
                    child: const Text('اختيار منتج'),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                    onPressed: _saving || item.done
                        ? null
                        : () => setState(() => _items.remove(item)),
                  ),
                ],
              ),
            ),
          if (_items.isNotEmpty)
            FilledButton.icon(
              onPressed: _saving || chosen == 0 ? null : _saveAll,
              icon: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.cloud_upload_rounded, size: 18),
              label: Text(_saving ? (_progress ?? 'جارٍ الحفظ…') : 'حفظ الكل ($chosen)'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          if (_result != null) ...[
            const SizedBox(height: 12),
            Text(
              _result!,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// بحث واختيار منتج من القائمة الكاملة.
class _ProductPickerDialog extends StatefulWidget {
  final List<Product> products;
  const _ProductPickerDialog({required this.products});

  @override
  State<_ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<_ProductPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final matches = q.length < 2
        ? const <Product>[]
        : widget.products.where((p) => p.name.toLowerCase().contains(q)).take(40).toList();
    return AlertDialog(
      title: const Text('اختر المنتج'),
      content: SizedBox(
        width: 420,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(hintText: 'اكتب حرفين على الأقل من اسم المنتج'),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: matches.isEmpty
                  ? Center(
                      child: Text(
                        q.length < 2 ? 'ابحث باسم المنتج' : 'لا نتائج',
                        style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (ctx, i) {
                        final p = matches[i];
                        return ListTile(
                          dense: true,
                          title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${p.price.toStringAsFixed(0)} ريال'),
                          trailing: p.hasImage ? const Icon(Icons.image, size: 16) : null,
                          onTap: () => Navigator.of(context).pop(p),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
      ],
    );
  }
}
