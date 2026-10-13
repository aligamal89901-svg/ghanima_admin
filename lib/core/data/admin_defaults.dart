import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/offer_model.dart';
import '../models/product_model.dart';
import '../models/store_settings_model.dart';

class AdminDefaults {
  static const List<Category> categories = [
    Category(
      id: 'general',
      name: 'عام',
      icon: Icons.apps_outlined,
      color: Color(0xFFF0F0F0),
    ),
    Category(
      id: 'veg',
      name: 'خضار وفواكه',
      icon: Icons.eco_outlined,
      color: Color(0xFFFCE4EC),
    ),
    Category(
      id: 'bakery',
      name: 'مخبوزات',
      icon: Icons.bakery_dining_outlined,
      color: Color(0xFFF7EBDD),
    ),
    Category(
      id: 'drinks',
      name: 'مشروبات',
      icon: Icons.local_drink_outlined,
      color: Color(0xFFE3F0F5),
    ),
    Category(
      id: 'dairy',
      name: 'ألبان وأجبان',
      icon: Icons.breakfast_dining_outlined,
      color: Color(0xFFFDF6E3),
    ),
    Category(
      id: 'cleaning',
      name: 'منظفات',
      icon: Icons.cleaning_services_outlined,
      color: Color(0xFFEDEBF7),
    ),
  ];

  static List<Product> get products => [
        const Product(
          id: 'p1',
          name: 'طماطم طازجة',
          price: 6.5,
          unit: 'لكل كجم',
          categoryId: 'veg',
          description: 'طماطم بلدية طازجة تصل يوميًا، متماسكة ومناسبة للسلطات والطبخ.',
        ),
        const Product(
          id: 'p4',
          name: 'خبز بر عربي',
          price: 2.5,
          unit: 'ربطة',
          categoryId: 'bakery',
          description: 'خبز بر طازج يُخبز عدة مرات يوميًا، طري ومناسب للفطور والعشاء.',
        ),
      ];

  static List<OfferModel> get offers => [
        OfferModel(
          id: 'o1',
          title: 'عرض اليوم: الألبان',
          subtitle: 'خصم 20% على جميع الألبان الطازجة حتى إغلاق الفترة المسائية.',
          badge: 'عرض اليوم',
          discountPercent: 20,
          categoryId: 'dairy',
          colorStart: 0xFF2E9E63,
          colorEnd: 0xFF1E6E42,
          endAt: DateTime.now().add(const Duration(hours: 8)),
        ),
      ];

  static StoreSettings get settings => const StoreSettings(
        address: 'حضرموت - مديرية القطن - غنيمة - عرض الشارع العام',
        mapUrl: 'https://maps.app.goo.gl/fzFHnoFKUYU21r6F9',
        shopPhone: '967776085405',
        politeNote: 'يرجى عدم الإزعاج خارج أوقات العمل.',
        shifts: [
          StoreShift(
            id: 's1',
            label: 'الفترة الصباحية',
            openTime: '7:20 ص',
            closeTime: '1:15 ظ',
            phone: '967776476721',
            whatsapp: '967776476721',
          ),
          StoreShift(
            id: 's2',
            label: 'الفترة المسائية',
            openTime: '3:30 ع',
            closeTime: '9:00 م',
            phone: '967770254502',
            whatsapp: '967770254502',
          ),
        ],
      );
}