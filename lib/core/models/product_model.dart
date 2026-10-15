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
    this.unit = '',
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

  /// صف قاعدة البيانات بأسماء الأعمدة الصحيحة (snake_case)
  Map<String, dynamic> toRow() => {
        'id': id,
        'name': name,
        'price': price,
        'unit': unit.isEmpty ? null : unit,
        'category_id': categoryId,
        'description': description,
        'image_url': imageUrl,
      };

  Map<String, dynamic> toJson() => toRow();

  factory Product.fromJson(Map<String, dynamic> json) =>
      Product.fromRow(json);

  factory Product.fromRow(Map<String, dynamic> row) {
    return Product(
      id: row['id'] as String,
      name: row['name'] as String,
      price: double.parse(row['price'].toString()),
      unit: (row['unit'] as String?) ?? '',
      categoryId: (row['category_id'] as String?) ?? '',
      description: (row['description'] as String?) ?? '',
      imageUrl: (row['image_url'] as String?) ?? (row['imageUrl'] as String?),
    );
  }
}