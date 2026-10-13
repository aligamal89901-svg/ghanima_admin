import 'package:flutter/material.dart';
import 'product_model.dart';

enum OrderStatus { received, reviewing, preparing, ready, completed, cancelled }

String? _nullIfEmpty(dynamic value) {
  final s = value as String?;
  return (s == null || s.isEmpty) ? null : s;
}

class OrderItem {
  final Product product;
  final int quantity;

  const OrderItem({required this.product, required this.quantity});

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'quantity': quantity,
      };

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      product: Product.fromJson(json['product'] as Map<String, dynamic>),
      quantity: json['quantity'] as int,
    );
  }
}

class OrderModel {
  final String id;
  final List<OrderItem> items;
  final double total;
  final DateTime createdAt;
  final String? customerName;
  final String? customerPhone;
  final String? pickupLabel;
  final String? note;
  OrderStatus status;

  OrderModel({
    required this.id,
    required this.items,
    required this.total,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
    this.pickupLabel,
    this.note,
    this.status = OrderStatus.received,
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  bool get cancellable =>
      status == OrderStatus.received ||
      status == OrderStatus.reviewing ||
      status == OrderStatus.preparing;

  bool get advanceable =>
      status == OrderStatus.received ||
      status == OrderStatus.reviewing ||
      status == OrderStatus.preparing ||
      status == OrderStatus.ready;

  void advanceStatus() {
    switch (status) {
      case OrderStatus.received:
        status = OrderStatus.reviewing;
        break;
      case OrderStatus.reviewing:
        status = OrderStatus.preparing;
        break;
      case OrderStatus.preparing:
        status = OrderStatus.ready;
        break;
      case OrderStatus.ready:
        status = OrderStatus.completed;
        break;
      case OrderStatus.completed:
      case OrderStatus.cancelled:
        break;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'items': [for (final item in items) item.toJson()],
        'total': total,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'pickupLabel': pickupLabel,
        'note': note,
        'status': status.name,
      };

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as String,
      items: [
        for (final element in json['items'] as List)
          OrderItem.fromJson(element as Map<String, dynamic>),
      ],
      total: (json['total'] as num).toDouble(),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      pickupLabel: json['pickupLabel'] as String?,
      note: json['note'] as String?,
      status: OrderStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => OrderStatus.received,
      ),
    );
  }

  Map<String, dynamic> toRow() => {
        'id': id,
        'customer_name': customerName ?? '',
        'customer_phone': customerPhone ?? '',
        'pickup_label': pickupLabel ?? '',
        'note': note,
        'total': total,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
      };

  List<Map<String, dynamic>> itemsToRows() => [
        for (final item in items)
          {
            'order_id': id,
            'product_id': item.product.id,
            'product_name': item.product.name,
            'product_price': item.product.price,
            'quantity': item.quantity,
          },
      ];

  factory OrderModel.fromRow(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> itemRows,
  ) {
    return OrderModel(
      id: row['id'] as String,
      items: [
        for (final r in itemRows)
          OrderItem(
            product: Product(
              id: (r['product_id'] as String?) ?? '',
              name: (r['product_name'] as String?) ?? '',
              price: double.parse(r['product_price'].toString()),
              unit: '',
              categoryId: '',
              description: '',
            ),
            quantity: (r['quantity'] as num).toInt(),
          ),
      ],
      total: double.parse(row['total'].toString()),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      customerName: _nullIfEmpty(row['customer_name']),
      customerPhone: _nullIfEmpty(row['customer_phone']),
      pickupLabel: _nullIfEmpty(row['pickup_label']),
      note: _nullIfEmpty(row['note']),
      status: OrderStatus.values.firstWhere(
        (s) => s.name == row['status'],
        orElse: () => OrderStatus.received,
      ),
    );
  }
}

String orderStatusLabel(OrderStatus status) {
  switch (status) {
    case OrderStatus.received:
      return 'تم الاستلام';
    case OrderStatus.reviewing:
      return 'قيد المراجعة';
    case OrderStatus.preparing:
      return 'جاري التجهيز';
    case OrderStatus.ready:
      return 'جاهز للاستلام';
    case OrderStatus.completed:
      return 'مكتمل';
    case OrderStatus.cancelled:
      return 'ملغي';
  }
}

Color orderStatusColor(OrderStatus status) {
  switch (status) {
    case OrderStatus.received:
      return const Color(0xFF2E9E63);
    case OrderStatus.reviewing:
      return const Color(0xFFE8833A);
    case OrderStatus.preparing:
      return const Color(0xFFC2185B);
    case OrderStatus.ready:
      return const Color(0xFF1E6E42);
    case OrderStatus.completed:
      return const Color(0xFF6B7280);
    case OrderStatus.cancelled:
      return const Color(0xFFD32F2F);
  }
}
