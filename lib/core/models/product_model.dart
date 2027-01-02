class Product {
  final String id;
  final String name;
  final double price;
  final String unit;
  final String categoryId;
  final String description;
  final String? imageUrl; final bool isHidden; final bool isOutOfStock; bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty; bool get isVisibleToCustomer => hasImage && !isHidden;

  /// صور إضافية للمنتج (روابط) — الغلاف يبقى imageUrl.
  final List<String> images;

  /// فيديوهات المنتج (روابط).
  final List<String> videos;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    this.unit = '',
    required this.categoryId,
    required this.description,
    this.imageUrl, this.isHidden = false, this.isOutOfStock = false,
    this.images = const <String>[], this.videos = const <String>[],
  });

  Product copyWith({
    String? name,
    double? price,
    String? unit,
    String? categoryId,
    String? description,
    String? imageUrl, bool? isHidden, bool? isOutOfStock,
    List<String>? images, List<String>? videos,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl, isHidden: isHidden ?? this.isHidden, isOutOfStock: isOutOfStock ?? this.isOutOfStock,
      images: images ?? this.images, videos: videos ?? this.videos,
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
        'image_url': imageUrl, 'is_hidden': isHidden, 'is_out_of_stock': isOutOfStock,
        'images': images, 'videos': videos,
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
      imageUrl: (row['image_url'] as String?) ?? (row['imageUrl'] as String?), isHidden: row['is_hidden'] == true, isOutOfStock: row['is_out_of_stock'] == true,
      images: _mediaList(row['images']), videos: _mediaList(row['videos']),
    );
  }
}

List<String> _mediaList(dynamic raw) {
  if (raw is List) {
    return raw.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
  }
  return const <String>[];
}
