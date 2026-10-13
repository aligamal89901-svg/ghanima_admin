class StoreShift {
  final String id;
  final String label;
  final String openTime;
  final String closeTime;
  final String phone;
  final String? whatsapp;

  const StoreShift({
    required this.id,
    required this.label,
    required this.openTime,
    required this.closeTime,
    required this.phone,
    this.whatsapp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'openTime': openTime,
        'closeTime': closeTime,
        'phone': phone,
        'whatsapp': whatsapp,
      };

  factory StoreShift.fromJson(Map<String, dynamic> json) {
    return StoreShift(
      id: json['id'] as String,
      label: json['label'] as String,
      openTime: json['openTime'] as String,
      closeTime: json['closeTime'] as String,
      phone: json['phone'] as String,
      whatsapp: json['whatsapp'] as String?,
    );
  }
}

class StoreSettings {
  final String address;
  final String mapUrl;
  final String shopPhone;
  final String politeNote;
  final List<StoreShift> shifts;

  const StoreSettings({
    required this.address,
    required this.mapUrl,
    required this.shopPhone,
    required this.politeNote,
    required this.shifts,
  });

  Map<String, dynamic> toJson() => {
        'address': address,
        'mapUrl': mapUrl,
        'shopPhone': shopPhone,
        'politeNote': politeNote,
        'shifts': [for (final shift in shifts) shift.toJson()],
      };

  factory StoreSettings.fromJson(Map<String, dynamic> json) {
    return StoreSettings(
      address: json['address'] as String,
      mapUrl: json['mapUrl'] as String,
      shopPhone: json['shopPhone'] as String,
      politeNote: json['politeNote'] as String,
      shifts: [
        for (final e in json['shifts'] as List)
          StoreShift.fromJson(e as Map<String, dynamic>),
      ],
    );
  }

  Map<String, dynamic> toRow(String id) => {
        'id': id,
        'address': address,
        'map_url': mapUrl,
        'shop_phone': shopPhone,
        'polite_note': politeNote,
        'shifts': [for (final shift in shifts) shift.toJson()],
      };

  factory StoreSettings.fromRow(Map<String, dynamic> row) {
    return StoreSettings(
      address: row['address'] as String,
      mapUrl: (row['map_url'] as String?) ?? '',
      shopPhone: row['shop_phone'] as String,
      politeNote: (row['polite_note'] as String?) ?? '',
      shifts: [
        for (final e in (row['shifts'] as List? ?? const []))
          StoreShift.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
    );
  }
}
