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
  final String? imageUrl;
  final String cardType;
  final int branchId;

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
    this.imageUrl,
    this.cardType = 'text',
    this.branchId = 1,
  });

  Color get startColor => Color(colorStart);
  Color get endColor => Color(colorEnd);
  bool get isImageCard => cardType == 'image' && imageUrl != null && imageUrl!.trim().isNotEmpty;
  String get branchLabel => branchId == 2 ? 'تموينات بحران' : 'تموينات غنيمة';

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
        'image_url': isImageCard ? imageUrl : null,
        'card_type': cardType,
        'branch_id': branchId,
      };

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    return OfferModel(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: (json['subtitle'] as String?) ?? '',
      badge: (json['badge'] as String?) ?? '',
      discountPercent: (json['discount_percent'] as num?)?.toInt() ?? 0,
      categoryId: (json['category_id'] as String?) ?? '',
      colorStart: (json['color_start'] as num?)?.toInt() ?? 0xFF0F766E,
      colorEnd: (json['color_end'] as num?)?.toInt() ?? 0xFF14B8A6,
      endAt: DateTime.parse(json['end_at'] as String),
      imageUrl: json['image_url'] as String?,
      cardType: (json['card_type'] as String?) ?? 'text',
      branchId: (json['branch_id'] as num?)?.toInt() ?? 1,
    );
  }
}
