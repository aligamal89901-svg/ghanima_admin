import 'dart:typed_data';
import '../branch_filter.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static const String _url = 'https://vulfjjlptgzbqiuxwpij.supabase.co';
  static const String _anonKey = 'sb_publishable_C4RQAuxR_D2KsNTHo6vaJQ_Jlyqf_fM';

  static late final SupabaseClient client;

  static Future<void> initialize() async {
    await Supabase.initialize(url: _url, publishableKey: _anonKey);
    client = Supabase.instance.client;
  }

  // ===== Offers =====
  static Future<List<Map<String, dynamic>>> fetchOffers() async {
    final response = await client.from('offers').select('id,title,subtitle,badge,discount_percent,category_id,color_start,color_end,end_at,card_type,branch_id,image_url,created_at').order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response).where((r) => BranchFilter.matches((r['branch_id'] as num?)?.toInt() ?? 1)).toList();
  }
  static Future<void> insertOffer(Map<String, dynamic> offer) async {
    // offers.id عمود نصّي بلا قيمة افتراضية في قاعدة البيانات، فلازم نرسل معرّفاً
    // مع كل صف. سابقاً كان المعرّف يُحذف قبل الإرسال فيفشل الحفظ بـ
    // null value in column "id".
    final data = Map<String, dynamic>.from(offer);
    final sentId = (data['id']?.toString().trim() ?? '');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final baseId = sentId.isNotEmpty ? sentId : 'offer_$stamp';
    if ((data['branch_id'] as num?)?.toInt() == 0) {
      // Both branches: one row per branch (DB allows 1/2 only and
      // the client queries eq branch_id), so it shows in both stores.
      // Each row needs its own id because id is the primary key.
      await client.from('offers').insert([
        {...data, 'id': baseId, 'branch_id': 1},
        {...data, 'id': 'offer_${stamp + 1}', 'branch_id': 2},
      ]);
      return;
    }
    data['id'] = baseId;
    data['branch_id'] = (data['branch_id'] as num?)?.toInt() == 2 ? 2 : 1;
    await client.from('offers').insert(data);
  }
  static Future<void> updateOffer(String id, Map<String, dynamic> offer) async {
    final data = Map<String, dynamic>.from(offer)..remove('id');
    if ((data['branch_id'] as num?)?.toInt() == 0) {
      final cur = await client.from('offers').select('branch_id').eq('id', id).maybeSingle();
      final keep = (cur?['branch_id'] as num?)?.toInt() == 2 ? 2 : 1;
      final other = keep == 1 ? 2 : 1;
      await client.from('offers').update({...data, 'branch_id': keep}).eq('id', id);
      var q = client.from('offers').select('id').eq('branch_id', other);
      if (data['title'] != null) q = q.eq('title', data['title']);
      if (data['image_url'] != null) q = q.eq('image_url', data['image_url']);
      final twins = await q.limit(1);
      if (twins.isEmpty) {
        await client.from('offers').insert({...data, 'branch_id': other});
      } else {
        await client.from('offers').update({...data, 'branch_id': other}).eq('id', twins.first['id']);
      }
      return;
    }
    data['branch_id'] = (data['branch_id'] as num?)?.toInt() == 2 ? 2 : 1;
    await client.from('offers').update(data).eq('id', id);
  }
  static Future<void> deleteOffer(String id) async { await client.from('offers').delete().eq('id', id); }

  // ===== Products =====
  static Future<List<Map<String, dynamic>>> fetchProducts() async {
    final all = <Map<String, dynamic>>[]; for (var from = 0; ; from += 1000) { final page = await client.from('products').select('id,name,price,unit,category_id,branch_id,image_url,is_hidden,is_out_of_stock,description,images,videos').order('id', ascending: true).range(from, from + 999).timeout(const Duration(seconds: 30)); final rows = List<Map<String, dynamic>>.from(page); all.addAll(rows); if (rows.length < 500) break; } final byId = <String, Map<String, dynamic>>{}; for (final r in all) { byId['${r['id']}'] = r; } final list = byId.values.toList(); list.sort((a, b) => '${a['name'] ?? ''}'.compareTo('${b['name'] ?? ''}')); return list;
  }
  static Future<List<Map<String, dynamic>>> fetchProductsPage({String search = '', int offset = 0, int limit = 200, bool? withImage}) async {
    var q = client.from('products').select('id,name,price,unit,category_id,branch_id,image_url,is_hidden,is_out_of_stock,description,images,videos');
    final term = search.trim();
    if (term.isNotEmpty) q = q.ilike('name', '%$term%');
    if (withImage == true) {
      q = q.not('image_url', 'is', null).neq('image_url', '');
    } else if (withImage == false) {
      q = q.isFilter('image_url', null);
    }
    final page = await q.order('name', ascending: true).range(offset, offset + limit - 1);
    return List<Map<String, dynamic>>.from(page);
  }

  /// عدد المنتجات بصورة وبلا صورة — بلا تحميل الصفوف (count فقط).
  static Future<List<int>> countProductsByImage({String search = ''}) async {
    final term = search.trim();
    var base = client.from('products').select('id');
    var withImg = client.from('products').select('id').not('image_url', 'is', null).neq('image_url', '');
    if (term.isNotEmpty) {
      base = base.ilike('name', '%$term%');
      withImg = withImg.ilike('name', '%$term%');
    }
    final total = await base.limit(1).count(CountOption.exact);
    final visible = await withImg.limit(1).count(CountOption.exact);
    final t = total.count ?? 0;
    final v = visible.count ?? 0;
    return [v, t - v];
  }
  static Future<List<Map<String, dynamic>>> fetchProductsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final page = await client.from('products').select('id,name,price,unit,category_id,branch_id,image_url,is_hidden,is_out_of_stock,description,images,videos').inFilter('id', ids);
    return List<Map<String, dynamic>>.from(page);
  }
  static Future<void> insertProduct(Map<String, dynamic> product) async {
     final rows = await client.from('products').insert(product).select('id,image_url,is_hidden'); if (rows.isEmpty) throw StateError('لم يتم تأكيد حفظ المنتج في قاعدة البيانات'); if ((product['image_url']?.toString().trim().isNotEmpty ?? false) && (rows.first['image_url']?.toString().trim().isEmpty ?? true)) throw StateError('لم تُحفظ صورة المنتج في قاعدة البيانات'); }
  static Future<void> updateProduct(String id, Map<String, dynamic> product) async {
     final rows = await client.from('products').update(product).eq('id', id).select('id,image_url,is_hidden'); if (rows.isEmpty) throw StateError('لم يتم تأكيد حفظ المنتج في قاعدة البيانات'); if ((product['image_url']?.toString().trim().isNotEmpty ?? false) && (rows.first['image_url']?.toString().trim().isEmpty ?? true)) throw StateError('لم تُحفظ صورة المنتج في قاعدة البيانات'); }
  static Future<void> deleteProduct(String id) async { final rows = await client.from('products').delete().eq('id', id).select('id'); if (rows.isEmpty) { final still = await client.from('products').select('id').eq('id', id).maybeSingle(); if (still != null) throw StateError('لم يتم حذف المنتج من قاعدة البيانات: تحقق من صلاحية الحذف أو ارتباطه بطلبات'); } }

  // ===== Store Settings =====
  static Future<Map<String, dynamic>?> fetchSettings(String id) async {
    final response = await client.from('store_settings').select().eq('branch_id', BranchFilter.settingsId).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }
  static Future<void> upsertSettings(Map<String, dynamic> row) async { await client.from('store_settings').upsert(row); }

  // ===== Orders =====
  static Future<List<Map<String, dynamic>>> fetchOrders() async {
    final response = await client.from('orders').select('id,branch_id,customer_name,customer_phone,pickup_label,note,total,status,created_at,latitude,longitude,custom_address,driver_id,payment_method_id,payment_currency,receipt_url,receipt_name,payment_status,customer_device_id').order('created_at', ascending: false).limit(200);
    return List<Map<String, dynamic>>.from(response).where((r) => BranchFilter.matches((r['branch_id'] as num?)?.toInt() ?? 1)).toList();
  }
  static Future<List<Map<String, dynamic>>> fetchOrderItems() async {
    final response = await client.from('order_items').select('id,order_id,product_id,product_name,product_price,quantity').limit(2000);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<Map<String, dynamic>?> fetchOrderById(String id) async {
    final response = await client.from('orders').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }
  static Future<void> insertOrder(Map<String, dynamic> orderRow, List<Map<String, dynamic>> itemRows) async {
    await client.from('orders').insert(orderRow);
    if (itemRows.isNotEmpty) {
      await client.from('order_items').insert(itemRows);
    }
  }
  static Future<void> updateOrderStatus(String id, String status) async {
    await client.from('orders').update({'status': status}).eq('id', id);
  }
  static Future<void> deleteOrderPermanent(String id) async {
    await client.from('orders').delete().eq('id', id);
  }

  // ===== Drivers =====
  static Future<List<Map<String, dynamic>>> fetchDrivers() async {
    final response = await client.from('drivers').select().order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response).where((r) => BranchFilter.matches((r['branch_id'] as num?)?.toInt() ?? 1)).toList();
  }
  static Future<Map<String, dynamic>?> fetchDriverById(String id) async {
    final response = await client.from('drivers').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }
  static Future<Map<String, dynamic>?> fetchDriverByPhone(String phone) async {
    final response = await client.from('drivers').select().eq('phone', phone).eq('is_active', true).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }
  static Future<void> insertDriver(Map<String, dynamic> driver) async {
    if (BranchFilter.formTouched) driver['branch_id'] = BranchFilter.formBranchId; await client.from('drivers').insert(driver); }
  static Future<void> updateDriver(String id, Map<String, dynamic> driver) async {
    if (BranchFilter.formTouched) driver['branch_id'] = BranchFilter.formBranchId; await client.from('drivers').update(driver).eq('id', id); }
  static Future<void> deleteDriver(String id) async { await client.from('drivers').delete().eq('id', id); }
  static Future<void> setDriverPassword(String id, String password) async {
    await client.from('drivers').update({'password': password}).eq('id', id);
  }

  // ===== Store pickup security (رمز الاستلام لكل محل لحاله) =====
  static Future<String?> fetchStorePickupCode() async {
    final rows = await client.from('store_security').select().eq('branch_id', BranchFilter.selectedId).limit(1);
    final list = List<Map<String, dynamic>>.from(rows as List);
    if (list.isNotEmpty) return list.first['pickup_code'] as String?;
    // توافق: الصف القديم «main» هو رمز غنيمة قبل الفصل.
    if (BranchFilter.selectedId == 1) {
      final legacy = await client.from('store_security').select().eq('id', 'main').maybeSingle();
      return legacy == null ? null : legacy['pickup_code'] as String?;
    }
    return null;
  }
  static Future<void> saveStorePickupCode(String code) async {
    if (BranchFilter.selectedId == 1) {
      await client.from('store_security').upsert({'id': 'main', 'pickup_code': code, 'branch_id': 1});
    } else {
      await client.from('store_security').upsert({'id': 'branch_${BranchFilter.selectedId}', 'pickup_code': code, 'branch_id': BranchFilter.selectedId});
    }
  }

  // ===== Deliveries =====
  static Future<List<Map<String, dynamic>>> fetchDeliveriesForDriver(String driverId) async {
    final response = await client.from('deliveries').select().eq('driver_id', driverId).order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<Map<String, dynamic>?> fetchDeliveryById(String id) async {
    final response = await client.from('deliveries').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }
  static Future<void> endDeliverySession(String deliveryId) async {
    await client.from('deliveries').update({
      'chat_enabled': false,
      'status': 'delivered',
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', deliveryId);
  }

  // ===== Messages =====
  static Future<List<Map<String, dynamic>>> fetchMessages(String deliveryId) async {
    final response = await client.from('messages').select().eq('delivery_id', deliveryId).order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<void> sendMessage({
    required String deliveryId,
    required String senderType,
    required String senderName,
    required String message,
  }) async {
    await client.from('messages').insert({
      'delivery_id': deliveryId,
      'sender_type': senderType,
      'sender_name': senderName,
      'message': message,
    });
  }

  // ===== Storage =====
  static Future<String> uploadOfferImage(Uint8List bytes, String fileName) async {
    final original = img.decodeImage(bytes);
    if (original == null) throw Exception('فشل قراءة بيانات الصورة');
    const targetWidth = 1200;
    const targetHeight = 500;
    const targetRatio = targetWidth / targetHeight;
    final sourceRatio = original.width / original.height;
    img.Image cropped;
    if (sourceRatio > targetRatio) {
      final cropWidth = (original.height * targetRatio).round();
      cropped = img.copyCrop(original, x: (original.width - cropWidth) ~/ 2, y: 0, width: cropWidth, height: original.height);
    } else {
      final cropHeight = (original.width / targetRatio).round();
      cropped = img.copyCrop(original, x: 0, y: (original.height - cropHeight) ~/ 2, width: original.width, height: cropHeight);
    }
    final resized = img.copyResize(cropped, width: targetWidth, height: targetHeight);
    final compressed = img.encodeJpg(resized, quality: 85);
    final path = 'offers/$fileName.jpg';
    await client.storage.from('store-images').uploadBinary(path, Uint8List.fromList(compressed), fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
    return client.storage.from('store-images').getPublicUrl(path);
  }

  /// فيديو المنتج — يُرفع كما هو إلى التخزين الحالي، وسيتحوّل إلى R2 من نفس هذه الدالة.
  static Future<String> uploadVideo(Uint8List bytes, String fileName) async {
    final path = '$fileName.mp4';
    await client.storage.from('store-images').uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(contentType: 'video/mp4', upsert: true),
    );
    return client.storage.from('store-images').getPublicUrl(path);
  }

  static Future<String> uploadImage(Uint8List bytes, String fileName) async {
    final original = img.decodeImage(bytes);
    if (original == null) throw Exception('فشل قراءة بيانات الصورة');
    final resized = img.copyResize(original, width: 600);
    final compressed = img.encodeJpg(resized, quality: 70);
    final path = '$fileName.jpg';
    await client.storage.from('store-images').uploadBinary(
      path,
      Uint8List.fromList(compressed),
      fileOptions: FileOptions(contentType: 'image/jpeg', upsert: true),
    );
    return client.storage.from('store-images').getPublicUrl(path);
  }
}
