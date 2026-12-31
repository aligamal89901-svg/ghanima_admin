import 'package:flutter/material.dart';
import 'product_model.dart';

enum OrderStatus { received, reviewing, preparing, ready, completed, cancelled }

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
  final String? note; final String? receiptUrl; final String? receiptName; final String? paymentCurrency; final String? paymentStatus;
  final String? driverId;
  final String? driverName;
  final double? deliveryFee;
  final String? customAddress;
  final double? latitude;
  final double? longitude;
  OrderStatus status;

  OrderModel({
    required this.id,
    required this.items,
    required this.total,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
    this.pickupLabel,
    this.note, this.receiptUrl, this.receiptName, this.paymentCurrency, this.paymentStatus,
    this.driverId,
    this.driverName,
    this.deliveryFee,
    this.customAddress,
    this.latitude,
    this.longitude,
    this.status = OrderStatus.received,
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  bool get isDelivery => driverId != null && driverId!.isNotEmpty;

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
    'driverId': driverId,
    'driverName': driverName,
    'deliveryFee': deliveryFee,
    'customAddress': customAddress,
    'latitude': latitude,
    'longitude': longitude,
    'status': status.name,
  };

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as String,
      items: [
        for (final element in json['items'] as List)
          OrderItem.fromJson(element as Map<String, dynamic>),
      ],
      total: ((json['total'] as num?) ?? 0).toDouble(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      pickupLabel: json['pickupLabel'] as String?,
      note: json['note'] as String?, receiptUrl: (json['receipt_url'] ?? json['receiptUrl']) as String?, receiptName: (json['receipt_name'] ?? json['receiptName']) as String?, paymentCurrency: (json['payment_currency'] ?? json['paymentCurrency']) as String?, paymentStatus: (json['payment_status'] ?? json['paymentStatus']) as String?,
      driverId: json['driverId'] as String?,
      driverName: json['driverName'] as String?,
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble(),
      customAddress: json['customAddress'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      status: OrderStatus.values.firstWhere(
        (s) => s.name == json['status'],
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
