class Driver {
  final String id;
  final String name;
  final String phone;
  final String vehicleType; // 'motorcycle' أو 'car'
  final double deliveryFee;
  final double minOrder;
  final int avgTimeMinutes;
  final String? photoUrl;
  final bool isActive;

  Driver({
    required this.id,
    required this.name,
    required this.phone,
    required this.vehicleType,
    required this.deliveryFee,
    required this.minOrder,
    required this.avgTimeMinutes,
    this.photoUrl,
    this.isActive = true,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      vehicleType: json['vehicle_type'] as String,
      deliveryFee: double.parse(json['delivery_fee'].toString()),
      minOrder: double.parse(json['min_order'].toString()),
      avgTimeMinutes: (json['avg_time_minutes'] as num).toInt(),
      photoUrl: json['photo_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'vehicle_type': vehicleType,
      'delivery_fee': deliveryFee,
      'min_order': minOrder,
      'avg_time_minutes': avgTimeMinutes,
      'photo_url': photoUrl,
      'is_active': isActive,
    };
  }
}