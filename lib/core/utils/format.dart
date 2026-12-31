import '../../core/utils/format.dart';
extension MoneyFormat on num {
  String toMoney() {
    final v = toDouble();
    if (v == v.roundToDouble()) {
      final s = v.abs().round().toString();
      final buf = StringBuffer();
      for (var i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
        buf.write(s[i]);
      }
      return v < 0 ? '-${buf.toString()}' : buf.toString();
    }
    return v.toMoney().replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
}
String cleanProductName(String name) {
  var n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  for (final m in RegExp(r'(\d+(?:\.\d+)?\s*(?:كجم|كيلو|جرام|غ|جم|لتر|مل|حبة|قطعة|علبة|كيس|kg|g|ml|l))', caseSensitive: false).allMatches(n).toList()) {
    final s = m.group(0)!;
    var count = 0;
    n = n.replaceAllMapped(RegExp(RegExp.escape(s), caseSensitive: false), (x) => ++count == 1 ? x.group(0)! : '');
  }
  return n.replaceAll(RegExp(r'\s+'), ' ').trim();
}
