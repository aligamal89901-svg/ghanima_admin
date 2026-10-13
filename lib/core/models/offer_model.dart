import 'package:flutter/material.dart';

class OfferModel {
  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final int discountPercent;
  final String categoryId;
  final int colorStart;
  final int colorEnd;
  final DateTime endAt;

  OfferModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.discountPercent,
    required this.categoryId,
    required this.colorStart,
    required this.colorEnd,
    required this.endAt,
  });

  Color get startColor => Color(colorStart);

  Color get endColor => Color(colorEnd);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'badge': badge,
        'discount_percent': discountPercent,
        'category_id': categoryId,
        'color_start': colorStart,
        'color_end': colorEnd,
        'end_at': endAt.toIso8601String(),
      };

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    return OfferModel(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: (json['subtitle'] as String?) ?? '',
      badge: (json['badge'] as String?) ?? '',
      discountPercent: (json['discount_percent'] as num).toInt(),
      categoryId: json['category_id'] as String,
      colorStart: (json['color_start'] as num).toInt(),
      colorEnd: (json['color_end'] as num).toInt(),
      endAt: DateTime.parse(json['end_at'] as String),
    );
  }
}