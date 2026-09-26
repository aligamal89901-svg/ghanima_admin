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

  const OfferModel({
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
        'discountPercent': discountPercent,
        'categoryId': categoryId,
        'colorStart': colorStart,
        'colorEnd': colorEnd,
        'endAt': endAt.millisecondsSinceEpoch,
      };

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    return OfferModel(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      badge: json['badge'] as String,
      discountPercent: json['discountPercent'] as int,
      categoryId: json['categoryId'] as String,
      colorStart: json['colorStart'] as int,
      colorEnd: json['colorEnd'] as int,
      endAt: DateTime.fromMillisecondsSinceEpoch(json['endAt'] as int),
    );
  }
}