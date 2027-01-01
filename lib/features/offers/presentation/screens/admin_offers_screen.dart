import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/branch_filter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/controllers/offers_controller.dart';
import '../../../../core/controllers/orders_controller.dart';
import '../../../../core/controllers/products_controller.dart';
import '../../../../core/controllers/settings_controller.dart';
import '../../../../core/data/admin_defaults.dart';
import '../../../../core/models/offer_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../products/presentation/screens/admin_products_screen.dart';
import '../../../settings/presentation/screens/admin_settings_screen.dart';

const List<List<int>> _gradients = [
  [0xFF2E9E63, 0xFF1E6E42],
  [0xFFE8833A, 0xFFC2571B],
  [0xFFC2185B, 0xFF8E1043],
  [0xFF1E88E5, 0xFF0D47A1],
  [0xFF8E24AA, 0xFF4A148C],
  [0xFF6B7280, 0xFF374151],
];

class AdminOffersScreen extends StatefulWidget {
  final ProductsController products;
  final OrdersController orders;
  final SettingsController settings;
  final OffersController offers;

  const AdminOffersScreen({
    super.key,
    required this.products,
    required this.orders,
    required this.settings,
    required this.offers,
  });

  @override
  State<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends State<AdminOffersScreen> {
  Map<String, String> _names = {};

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    try {
      final s = await Supabase.instance.client.from('store_settings').select('category_names').eq('branch_id', BranchFilter.settingsId).maybeSingle();
      final m = Map<String, dynamic>.from((s?['category_names'] as Map?) ?? {});
      if (mounted) setState(() => _names = {for (final e in m.entries) e.key: e.value as String});
    } catch (_) {}
  }

  String _catName(String id) => _names[id] ?? AdminDefaults.categories.where((c) => c.id == id).map((c) => c.name).firstOrNull ?? id;

  String _endLabel(DateTime endAt) {
    final hour = endAt.hour.toString().padLeft(2, '0');
    final minute = endAt.minute.toString().padLeft(2, '0');
    return '${endAt.day}/${endAt.month}/${endAt.year} · $hour:$minute';
  }

  void _confirmDelete(BuildContext context, OfferModel offer) {
    
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('حذف العرض', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        content: Text('هل تريد حذف «${offer.title}» نهائيًا؟', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary))),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              widget.offers.delete(offer.id);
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
        title: const Text('إدارة العروض', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            tooltip: 'إعادة الجلب',
            onPressed: () => widget.offers.load(),
          ),
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminProductsScreen(products: widget.products, orders: widget.orders, settings: widget.settings))),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdminSettingsScreen(products: widget.products, orders: widget.orders, settings: widget.settings))),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => OfferFormScreen(offers: widget.offers, offer: null))),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListenableBuilder(
        listenable: widget.offers,
        builder: (context, child) {
          final items = widget.offers.items;
          final err = widget.offers.loadError;
          return Column(
            children: [
 StatefulBuilder(builder: (ctx, setLocal) => BranchChoiceField(value: BranchFilter.formBranchId, onChanged: (v) { BranchFilter.formBranchId = v; BranchFilter.formTouched = true; setLocal(() {}); })),
 BranchFilterBar(onChanged: () { widget.offers.load(); }),
              if (err != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD32F2F).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFD32F2F).withValues(alpha: 0.4)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.error_outline, size: 18, color: Color(0xFFD32F2F)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(err, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFD32F2F)))),
                  ]),
                ),
              if (widget.offers.expiredCount > 0)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(children: [
                    const Icon(Icons.history_rounded, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${widget.offers.expiredCount} عرض منتهي مخفي عن التطبيق — آخرها «${widget.offers.expired.first.title}» انتهى ${_endLabel(widget.offers.expired.first.endAt)}',
                        style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                    ),
                  ]),
                ),
              Expanded(
                child: items.isEmpty
                    ? const Center(child: Text('لا توجد عروض، أضف أول عرض بزر +.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final offer = items[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.divider)),
                            child: Column(
                              children: [
                                ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: offer.isImageCard
                        ? AspectRatio(aspectRatio: 1200 / 500, child: Image.network(offer.imageUrl!, width: double.infinity, fit: BoxFit.contain))
                        : Container(
                            width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [offer.startColor, offer.endColor], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(20)),
                                              child: Text(offer.badge, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white)),
                                            ),
                                            const Spacer(),
                                            Text('-${offer.discountPercent}٪', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(offer.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                                        const SizedBox(height: 4),
                                        Text(offer.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: Colors.white.withValues(alpha: 0.85))),
                                        const Spacer(),
                                        Text('ينتهي: ${_endLabel(offer.endAt)}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10, color: Colors.white.withValues(alpha: 0.75))),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(child: Text('${_catName(offer.categoryId)} · ${offer.branchLabel} · ${offer.isImageCard ? 'بطاقة صورة' : 'بطاقة نص'}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary))),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 20),
                                      color: AppColors.primary,
                                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => OfferFormScreen(offers: widget.offers, offer: offer))),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, size: 20),
                                      color: const Color(0xFFD32F2F),
                                      onPressed: () => _confirmDelete(context, offer),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class OfferFormScreen extends StatefulWidget {
  final OffersController offers;
  final OfferModel? offer;

  const OfferFormScreen({super.key, required this.offers, this.offer});

  @override
  State<OfferFormScreen> createState() => _OfferFormScreenState();
}

class _OfferFormScreenState extends State<OfferFormScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subtitleController = TextEditingController();
  final TextEditingController _badgeController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();

  String? _categoryId;
  int _gradientIndex = 0;
  DateTime? _endDate;
  TimeOfDay? _endTime;
  String? _errorText;
  List<Map<String, String>> _cats = [];
  String _cardType = 'text';
  int _branchId = 1;
  String? _imageUrl;
  Uint8List? _imageBytes;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final offer = widget.offer;
    if (offer != null) {
      _titleController.text = offer.title;
      _subtitleController.text = offer.subtitle;
      _badgeController.text = offer.badge;
      _discountController.text = offer.discountPercent.toString();
      _categoryId = offer.categoryId;
      _cardType = offer.cardType;
      _branchId = offer.branchId == 2 ? 2 : (offer.branchId == 0 ? 0 : 1);
      _imageUrl = offer.imageUrl;
      _gradientIndex = _gradients.indexWhere((g) => g[0] == offer.colorStart && g[1] == offer.colorEnd);
      if (_gradientIndex == -1) _gradientIndex = 0;
      _endDate = offer.endAt;
      _endTime = TimeOfDay(hour: offer.endAt.hour, minute: offer.endAt.minute);
    } else {
      _branchId = BranchFilter.formBranchId == 2 ? 2 : (BranchFilter.formBranchId == 0 ? 0 : 1);
      _endDate = DateTime.now().add(const Duration(days: 7));
      _endTime = const TimeOfDay(hour: 21, minute: 0);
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
    _titleController.dispose();
    _subtitleController.dispose();
    _badgeController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? const TimeOfDay(hour: 21, minute: 0),
    );
    if (picked != null) setState(() => _endTime = picked);
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _imageBytes = bytes);
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final discount = int.tryParse(_discountController.text.trim()) ?? 0;

    if (_cardType == 'text' && (title.isEmpty || discount < 1 || discount > 99)) {
      setState(() => _errorText = 'أدخل عنوانًا ونسبة خصم بين 1 و 99.');
      return;
    }
    if (_endDate == null || _endTime == null) {
      setState(() => _errorText = 'حدد تاريخ ووقت نهاية العرض.');
      return;
    }

    final endAt = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, _endTime!.hour, _endTime!.minute);
    if (!endAt.isAfter(DateTime.now())) {
      setState(() => _errorText = 'وقت النهاية مضى — اختر وقتًا في المستقبل وإلا سيختفي العرض فورًا.');
      return;
    }

    if (_cardType == 'image' && _imageBytes == null && (_imageUrl == null || _imageUrl!.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختر صورة البطاقة أولاً — المقاس المطلوب 1200×500 بكسل')));
      return;
    }
    String? imageUrl = _cardType == 'image' ? _imageUrl : null;
    if (_cardType == 'image' && _imageBytes != null) {
      setState(() => _uploading = true);
      try {
        imageUrl = await SupabaseService.uploadOfferImage(_imageBytes!, 'offer_${DateTime.now().millisecondsSinceEpoch}');
      } catch (_) {
        if (mounted) setState(() => _uploading = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر رفع الصورة، حاول مرة أخرى')));
        return;
      }
      if (mounted) setState(() => _uploading = false);
    }
    if (!mounted) return;
    final offer = OfferModel(
      id: widget.offer?.id ?? widget.offers.nextId(),
      title: _cardType == 'image' ? (title.isEmpty ? 'بطاقة صورة' : title) : title,
      subtitle: _cardType == 'image' ? '' : _subtitleController.text.trim(),
      badge: _cardType == 'image' ? '' : _badgeController.text.trim(),
      discountPercent: _cardType == 'image' ? 0 : discount,
      categoryId: _categoryId ?? AdminDefaults.categories.first.id,
      colorStart: _gradients[_gradientIndex][0],
      colorEnd: _gradients[_gradientIndex][1],
      endAt: endAt,
      imageUrl: imageUrl,
      cardType: _cardType,
      branchId: _branchId,
    );

    setState(() { _errorText = null; _uploading = true; });
    final String? err;
    if (widget.offer == null) {
      err = await widget.offers.add(offer);
    } else {
      err = await widget.offers.update(offer);
    }
    if (!mounted) return;
    if (err != null) {
      setState(() { _errorText = err; _uploading = false; });
      return;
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
        title: Text(widget.offer == null ? 'إضافة عرض' : 'تعديل عرض', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('فرع هذه البطاقة', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          BranchChoiceField(value: _branchId, onChanged: (value) => setState(() => _branchId = value)),
          const Text('ستظهر هذه البطاقة في الفرع المختار فقط، ولن تظهر في الفرع الآخر.', style: TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 16),
          const Text('نوع البطاقة', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('بطاقة نص'), selected: _cardType == 'text', onSelected: (_) => setState(() => _cardType = 'text')),
            ChoiceChip(label: const Text('بطاقة صورة'), selected: _cardType == 'image', onSelected: (_) => setState(() => _cardType = 'image')),
          ]),
          if (_cardType == 'image') ...[
            const SizedBox(height: 12),
            AspectRatio(
              aspectRatio: 1200 / 500,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _imageBytes != null
                    ? Image.memory(_imageBytes!, fit: BoxFit.contain)
                    : (_imageUrl != null && _imageUrl!.trim().isNotEmpty
                        ? Image.network(_imageUrl!, fit: BoxFit.contain)
                        : Container(color: Colors.grey.shade200, alignment: Alignment.center, child: const Icon(Icons.image_outlined, size: 44, color: Colors.black38))),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _uploading ? null : _pickImage, icon: const Icon(Icons.upload_file), label: Text(_imageBytes == null && (_imageUrl == null || _imageUrl!.isEmpty) ? 'اختيار صورة البطاقة' : 'تغيير صورة البطاقة')),
                const Text('المقاس المطلوب لصورة العرض: 1200×500 بكسل (2.4:1) وستظهر الصورة كاملة دون قص'),
          ],
          const SizedBox(height: 16),
          _field(_titleController, _cardType == 'image' ? 'اسم البطاقة (للإدارة فقط، لا يظهر فوق الصورة)' : 'عنوان العرض'),
          if (_cardType == 'text') ...[
          const SizedBox(height: 12),
          _field(_subtitleController, 'وصف مختصر', lines: 2),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _field(_badgeController, 'الشارة (مثال: عرض اليوم)')),
              const SizedBox(width: 12),
              Expanded(child: _field(_discountController, 'نسبة الخصم ٪', keyboard: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.divider)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _categoryId,
                isExpanded: true,
                hint: Text('اختر القسم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary)),
                items: [
                  for (final category in _cats)
                    DropdownMenuItem(
                      value: category['id'],
                      child: Text(category['name']!, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textPrimary)),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ),
          ),
          ],
          if (_cardType == 'text') ...[
          const SizedBox(height: 16),
          const Text('لون البطاقة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (int i = 0; i < _gradients.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _gradientIndex = i),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Color(_gradients[i][0]), Color(_gradients[i][1])], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: i == _gradientIndex ? AppColors.primary : Colors.transparent, width: 3),
                    ),
                    child: i == _gradientIndex ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                  ),
                ),
            ],
          ),
          ],
          const SizedBox(height: 16),
          const Text('مدة ظهور العرض', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text(
            _cardType == 'image'
                ? 'تظهر البطاقة حتى هذا الوقت ثم تختفي تلقائيًا من التطبيق.'
                : 'يختفي العرض من التطبيق تلقائيًا بعد هذا الوقت.',
            style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.divider)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text('${_endDate?.day ?? '-'}/${_endDate?.month ?? '-'}/${_endDate?.year ?? '-'}', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: _pickTime,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.divider)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.access_time, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text('${(_endTime?.hour ?? 21).toString().padLeft(2, '0')}:${(_endTime?.minute ?? 0).toString().padLeft(2, '0')}', textDirection: TextDirection.ltr, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(_errorText!, style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFD32F2F))),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _uploading ? null : _save,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(_uploading ? 'جارٍ الحفظ…' : 'حفظ العرض', style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String hint, {TextInputType? keyboard, int lines = 1}) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
      style: const TextStyle(fontFamily: AppTextStyles.fontFamily),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: AppColors.divider)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: AppColors.primary)),
      ),
    );
  }
}
