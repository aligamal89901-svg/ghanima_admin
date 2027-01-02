import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'cloudinary_config.dart';
import 'cloudinary_upload.dart';
import 'services/supabase_service.dart';

/// نقطة واحدة لرفع الوسائط.
/// الشاشات لا تعرف أين تُخزَّن الصور والفيديوهات: تغيير المستضيف يقع هنا فقط.
///
/// الآن: Supabase Storage، وبمجرد وضع اسم الـ preset في [CloudinaryConfig]
/// يتحوّل الرفع تلقائياً إلى Cloudinary بلا أي تغيير في الشاشات.
class MediaHost {
  static Future<String> uploadImage(Uint8List bytes, String baseName) async {
    if (!CloudinaryConfig.isConfigured) {
      return SupabaseService.uploadImage(bytes, baseName);
    }
    // نفس تجهيز الصورة المستخدم مع التخزين الحالي: عرض ٦٠٠ بكسل وJPEG بجودة ٧٠.
    final original = img.decodeImage(bytes);
    if (original == null) throw Exception('فشل قراءة بيانات الصورة');
    final resized = img.copyResize(original, width: 600);
    final compressed = img.encodeJpg(resized, quality: 70);
    return CloudinaryUpload.upload(
      Uint8List.fromList(compressed),
      baseName,
      video: false,
    );
  }

  static Future<String> uploadVideo(Uint8List bytes, String baseName) async {
    if (!CloudinaryConfig.isConfigured) {
      return SupabaseService.uploadVideo(bytes, baseName);
    }
    return CloudinaryUpload.upload(bytes, baseName, video: true);
  }
}
