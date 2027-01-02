import 'package:flutter/material.dart';

import '../../../core/branch_filter.dart';
import '../../../core/controllers/products_controller.dart';
import '../../../core/models/product_model.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';

/// إضافة عدة منتجات مرة واحدة: تلصق قائمة «الاسم - السعر» أو تكتبها سطراً سطراً،
/// تختار القسم مرة واحدة، ثم يحفظها كلها بضغطة واحدة مع تقرير بما نُجح وما فشل.
class AdminBulkAddScreen extends StatefulWidget {
  final ProductsController products;
  const AdminBulkAddScreen({super.key, required this.products});

  @override
  State<AdminBulkAddScreen> createState() => _AdminBulkAddScreenState();
}

class _BulkRow {
  String name;
  double? price;
  _BulkRow(this.name, this.price);
}

class _AdminBulkAddScreenState extends State<AdminBulkAddScreen> {
  final _text = TextEditingController();
  final List<_BulkRow> _rows = [];
  List<Map<String, String>> _cats = [];
  String? _categoryId;
  bool _saving = false;
  String? _progress;
  String? _result;

  @override
  void initState() {
    super.initState();
    _loadCats();
    // الإضافة الجماعية تحتاج كل الأسماء الموجودة، فنُحمّل القائمة كاملة هنا.
    if (!widget.products.isLoaded || widget.products.paged) widget.products.load(force: true);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadCats() async {
    try {
      final s = await SupabaseService.client
          .from('store_settings')
          .select('category_order,category_names')
          .eq('branch_id', BranchFilter.settingsId)
          .maybeSingle();
      final order = List<String>.from((s?['category_order'] as List?) ?? []);
      final names = Map<String, dynamic>.from((s?['category_names'] as Map?) ?? {});
      final list = <Map<String, String>>[
        for (final id in order) {'id': id, 'name': (names[id] as String?) ?? id},
      ];
      if (!mounted) return;
      setState(() {
        _cats = list;
        _categoryId ??= list.isNotEmpty ? list.first['id'] : null;
      });
    } catch (_) {}
  }

  static final _numRe = RegExp(r'[0-9]+(?:[.,][0-9]+)?');
  static final _tailRe = RegExp(r'[\s\-–—|،:]+$');

  void _parse() {
    final lines = _text.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final out = <_BulkRow>[];
    for (final l in lines) {
      final matches = _numRe.allMatches(l).toList();
      if (matches.isEmpty) {
        out.add(_BulkRow(l, null));
        continue;
      }
      final m = matches.last;
      final name = l.substring(0, m.start).replaceAll(_tailRe, '').trim();
      final price = double.tryParse(m.group(0)!.replaceAll(',', ''));
      out.add(_BulkRow(name.isEmpty ? l : name, price));
    }
    setState(() {
      _rows
        ..clear()
        ..addAll(out);
      _result = null;
    });
  }

  Future<void> _saveAll() async {
    if (_rows.isEmpty) {
      setState(() => _result = 'لا أسطر للحفظ. الصق القائمة ثم اضغط «تحليل».');
      return;
    }
    if (_categoryId == null) {
      setState(() => _result = 'اختر القسم أولاً. إن لم تكن هناك أقسام، أضفها من صفحة الأقسام.');
      return;
    }
    final bad = _rows.where((r) => r.price == null || r.price! <= 0).length;
    final existing = widget.products.items.map((p) => p.name.trim()).toSet();
    var added = 0;
    var skipped = 0;
    var failed = 0;
    setState(() {
      _saving = true;
      _result = null;
    });
    for (var i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      if (r.price == null || r.price! <= 0) continue;
      final name = r.name.trim();
      if (name.isEmpty) continue;
      if (existing.contains(name)) {
        skipped++;
        continue;
      }
      setState(() => _progress = 'جارٍ الحفظ: ${i + 1} من ${_rows.length}');
      final product = Product(
        id: widget.products.nextId(),
        name: name,
        price: r.price!,
        unit: '',
        categoryId: _categoryId!,
        description: '',
      );
      try {
        await widget.products.add(product);
        existing.add(name);
        added++;
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _progress = null;
      _result = 'تمت إضافة $added منتجاً'
          '${skipped > 0 ? '، وتخطّي $skipped موجودة بنفس الاسم' : ''}'
          '${failed > 0 ? '، وفشل $failed (تحقق من الاتصال)' : ''}'
          '${bad > 0 ? '، و$bad سطراً بلا سعر صحيح لم يُحفظ' : ''}.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          'إضافة عدة منتجات',
          style: TextStyle(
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
          Text(
            'اكتب كل منتج في سطر: الاسم ثم السعر. مثال:\nشاي ليبتون 100 كيس - 2500\nصابون غسيل 5 كجم - 4800',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _text,
            minLines: 6,
            maxLines: 12,
            textDirection: TextDirection.rtl,
            decoration: InputDecoration(
              hintText: 'الاسم - السعر\nالاسم - السعر',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.divider),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _parse,
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: const Text('تحليل القائمة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _categoryId,
                  decoration: const InputDecoration(labelText: 'القسم للكل'),
                  items: [
                    for (final c in _cats)
                      DropdownMenuItem<String>(value: c['id'], child: Text(c['name'] ?? '')),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
              ),
            ],
          ),
          if (_rows.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              '${_rows.length} سطراً — راجع الأسعار قبل الحفظ',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < _rows.length; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _rows[i].name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        initialValue: _rows[i].price?.toStringAsFixed(0) ?? '',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(isDense: true, hintText: 'السعر'),
                        onChanged: (v) => _rows[i].price = double.tryParse(v.trim()),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حذف السطر',
                      icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                      onPressed: _saving
                          ? null
                          : () => setState(() => _rows.removeAt(i)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _saving ? null : _saveAll,
              icon: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_alt_rounded, size: 18),
              label: Text(_saving ? (_progress ?? 'جارٍ الحفظ…') : 'حفظ الكل'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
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
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
