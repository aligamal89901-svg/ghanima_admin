import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static const String _url = 'https://vulfjjlptgzbqiuxwpij.supabase.co';
  static const String _anonKey = 'sb_publishable_C4RQAuxR_D2KsNTHo6vaJQ_Jlyqf_fM';

  static late final SupabaseClient client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: _url,
      publishableKey: _anonKey,
    );
    client = Supabase.instance.client;
  }

  // ===== Offers =====
  static Future<List<Map<String, dynamic>>> fetchOffers() async {
    final response = await client.from('offers').select().order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<void> insertOffer(Map<String, dynamic> offer) async { await client.from('offers').insert(offer); }
  static Future<void> updateOffer(String id, Map<String, dynamic> offer) async { await client.from('offers').update(offer).eq('id', id); }
  static Future<void> deleteOffer(String id) async { await client.from('offers').delete().eq('id', id); }

  // ===== Products =====
  static Future<List<Map<String, dynamic>>> fetchProducts() async {
    final response = await client.from('products').select().order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<void> insertProduct(Map<String, dynamic> product) async { await client.from('products').insert(product); }
  static Future<void> updateProduct(String id, Map<String, dynamic> product) async { await client.from('products').update(product).eq('id', id); }
  static Future<void> deleteProduct(String id) async { await client.from('products').delete().eq('id', id); }

  // ===== Store Settings =====
  static Future<Map<String, dynamic>?> fetchSettings(String id) async {
    final response = await client.from('store_settings').select().eq('id', id).maybeSingle();
    return response == null ? null : Map<String, dynamic>.from(response);
  }
  static Future<void> upsertSettings(Map<String, dynamic> row) async { await client.from('store_settings').upsert(row); }

  // ===== Orders =====
  static Future<List<Map<String, dynamic>>> fetchOrders() async {
    final response = await client.from('orders').select().order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<List<Map<String, dynamic>>> fetchOrderItems() async {
    final response = await client.from('order_items').select();
    return List<Map<String, dynamic>>.from(response);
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

  // ===== Drivers (جديد) =====
  static Future<List<Map<String, dynamic>>> fetchDrivers() async {
    final response = await client.from('drivers').select().order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }
  static Future<void> insertDriver(Map<String, dynamic> driver) async {
    await client.from('drivers').insert(driver);
  }
  static Future<void> updateDriver(String id, Map<String, dynamic> driver) async {
    await client.from('drivers').update(driver).eq('id', id);
  }
  static Future<void> deleteDriver(String id) async {
    await client.from('drivers').delete().eq('id', id);
  }

  // ===== Storage =====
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