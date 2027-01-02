import 'dart:typed_data';

import 'services/supabase_service.dart';

/// نقطة واحدة لرفع الوسائط.
/// الشاشات لا تعرف أين تُخزَّن الصور والفيديوهات: تغيير المستضيف
/// (Supabase Storage اليوم، أو أي مستضيف مجاني آخر لاحقاً) يقع هنا فقط.
class MediaHost {
  static Future<String> uploadImage(Uint8List bytes, String baseName) =>
      SupabaseService.uploadImage(bytes, baseName);

  static Future<String> uploadVideo(Uint8List bytes, String baseName) =>
      SupabaseService.uploadVideo(bytes, baseName);
}
