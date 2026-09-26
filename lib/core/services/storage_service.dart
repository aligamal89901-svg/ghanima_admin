import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../data/admin_defaults.dart';
import '../models/offer_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/store_settings_model.dart';

class StorageService {
  static const String _productsKey = 'admin_products_v1';
  static const String _ordersKey = 'admin_orders_v1';
  static const String _settingsKey = 'admin_settings_v1';
  static const String _offersKey = 'admin_offers_v1';

  static Future<List<Product>> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_productsKey);
    if (raw == null) return AdminDefaults.products;
    final list = jsonDecode(raw) as List;
    return [
      for (final element in list)
        Product.fromJson(element as Map<String, dynamic>),
    ];
  }

  static Future<void> saveProducts(List<Product> products) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _productsKey,
      jsonEncode([for (final product in products) product.toJson()]),
    );
  }

  static Future<List<OrderModel>> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ordersKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return [
      for (final element in list)
        OrderModel.fromJson(element as Map<String, dynamic>),
    ];
  }

  static Future<void> saveOrders(List<OrderModel> orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _ordersKey,
      jsonEncode([for (final order in orders) order.toJson()]),
    );
  }

  static Future<StoreSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return AdminDefaults.settings;
    return StoreSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> saveSettings(StoreSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  static Future<List<OfferModel>> loadOffers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_offersKey);
    if (raw == null) return AdminDefaults.offers;
    final list = jsonDecode(raw) as List;
    return [
      for (final element in list)
        OfferModel.fromJson(element as Map<String, dynamic>),
    ];
  }

  static Future<void> saveOffers(List<OfferModel> offers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _offersKey,
      jsonEncode([for (final offer in offers) offer.toJson()]),
    );
  }
}