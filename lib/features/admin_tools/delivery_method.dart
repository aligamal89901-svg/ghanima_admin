class DeliveryMethodInfo {
  static String of(Map<String, dynamic> r) {
    final col = '${r['delivery_method'] ?? ''}';
    if (col.isNotEmpty && col != 'null') return col;
    final name = '${r['product_name'] ?? ''}';
    final m = RegExp(r'^\[delivery:(\w+)\]').firstMatch(name);
    if (m != null) return m.group(1)!;
    final audio = '${r['audio_url'] ?? ''}';
    final a = RegExp(r'#delivery=(\w+)').firstMatch(audio);
    if (a != null) return a.group(1)!;
    return r['driver_id'] != null ? 'driver' : 'admin';
  }
  static String label(Map<String, dynamic> r) => switch (of(r)) {
        'store_pickup' => 'استلام من المتجر',
        'admin' => 'الإدارة',
        _ => 'مندوب',
      };
  static String cleanName(Map<String, dynamic> r) =>
      '${r['product_name'] ?? ''}'.replaceFirst(RegExp(r'^\[delivery:\w+\]\s*'), '');
}
