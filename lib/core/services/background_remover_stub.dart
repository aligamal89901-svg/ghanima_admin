import 'dart:typed_data';

/// بديل الويب/غير المدعوم: لا إزالة خلفية، ويبقى رفع الصورة عادياً.
class BackgroundRemover {
  static String? lastError = 'ML Kit unsupported on this platform';
  static bool get isSupported => false;

  static Future<Uint8List?> removeToWhite({
    required Uint8List bytes,
    String? filePath,
  }) async =>
      null;
}
