import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/offer_model.dart';
import '../models/store_settings_model.dart';

class AdminDefaults {
  static const List<Category> categories = [
    Category(
      id: 'general',
      name: 'عام',
      icon: Icons.apps,
      color: Color(0xFF9E9E9E),
    ),
    Category(
      id: 'dairy',
      name: 'الألبان',
      icon: Icons.local_drink,
      color: Color(0xFF4CAF50),
    ),
    Category(
      id: 'beverages',
      name: 'المشروبات',
      icon: Icons.local_cafe,
      color: Color(0xFF2196F3),
    ),
  ];

  static final List<Product> products = [];
  static final List<OfferModel> offers = [];
  static final StoreSettings settings = StoreSettings(
    address: '',
    mapUrl: '',
    shopPhone: '',
    politeNote: '',
    shifts: [],
  );
}
