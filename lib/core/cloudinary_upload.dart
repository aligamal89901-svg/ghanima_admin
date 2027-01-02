import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'cloudinary_config.dart';

/// رفع غير موقّع إلى Cloudinary (بلا مفاتيح سرية في التطبيق).
/// الصور إلى /image/upload والفيديوهات إلى /video/upload، ونُرجع secure_url
/// الذي يُحفظ في صف المنتج كما هو.
class CloudinaryUpload {
  static Future<String> upload(
    Uint8List bytes,
    String baseName, {
    required bool video,
  }) async {
    if (!CloudinaryConfig.isConfigured) {
      throw StateError('Cloudinary غير مهيّأ');
    }
    final kind = video ? 'video' : 'image';
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${CloudinaryConfig.cloudName}/$kind/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = CloudinaryConfig.uploadPreset;
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: '${_safeName(baseName)}.${video ? 'mp4' : 'jpg'}',
    ));

    final response = await request.send();
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('فشل رفع الوسائط (${response.statusCode}): ${_reason(body)}');
    }
    final decoded = jsonDecode(body);
    final url = decoded is Map && decoded['secure_url'] is String
        ? decoded['secure_url'] as String
        : '';
    if (url.isEmpty) throw Exception('لم يُرجع المستضيف رابطاً للوسائط');
    return url;
  }

  /// Cloudinary يقبل الأحرف اللاتينية والأرقام والشرطة والشرطة السفلية في الاسم.
  static String _safeName(String name) {
    final cleaned = name
        .replaceAll(RegExp(r'[^A-Za-z0-9_\-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final trimmed = cleaned.replaceAll(RegExp(r'^_|_$'), '');
    if (trimmed.isEmpty) return 'media_${DateTime.now().millisecondsSinceEpoch}';
    return trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
  }

  /// سبب مختصر من رد المستضيف بلا تفاصيل تقنية طويلة.
  static String _reason(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        final message = decoded['error']['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim().length > 160
              ? message.trim().substring(0, 160)
              : message.trim();
        }
      }
    } catch (_) {}
    return body.trim().isEmpty ? 'بلا تفاصيل' : body.trim().substring(0, body.trim().length > 160 ? 160 : body.trim().length);
  }
}
