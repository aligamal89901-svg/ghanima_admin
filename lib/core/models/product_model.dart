class Product {
  final String id;
  final String name;
  final double price;
  final String unit;
  final String categoryId;
  final String description;
  final String? imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    this.unit = '', // جعل الوحدة اختيارية مع قيمة افتراضية فارغة
    required this.categoryId,
    required this.description,
    this.imageUrl,
  });

  Product copyWith({
    String? name,
    double? price,
    String? unit,
    String? categoryId,
    String? description,
    String? imageUrl,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'unit': unit.isEmpty ? null : unit, // إرسال null إذا كانت فارغة لتوفير المساحة
        'categoryId': categoryId,
        'description': description,
        'imageUrl': imageUrl,
      };

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      unit: (json['unit'] as String?) ?? '', // معالجة آمنة للـ null
      categoryId: json['categoryId'] as String,
      description: (json['description'] as String?) ?? '',
      imageUrl: json['imageUrl'] as String?,
    );
  }
}