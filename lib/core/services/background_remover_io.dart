import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// On-device background removal using ML Kit Subject Segmentation.
///
/// Uses the foreground *confidence mask* (not foregroundBitmap, whose
/// native path can throw NullPointerException on some devices) and
/// composites the subject over white in Dart. The input is always
/// decoded, orientation-baked, resized and re-encoded as JPEG first,
/// so ML Kit never receives an empty/corrupt/HEIC file (a null bitmap
/// inside ML Kit is what produced "getClass on a null object").
class BackgroundRemover {
  /// Short, user-safe reason for the last failure (no stack traces).
  static String? lastError;
  static bool get isSupported => Platform.isAndroid;

  static Future<Uint8List?> removeToWhite({
    required Uint8List bytes,
    String? filePath,
  }) async {
    lastError = null;
    if (!Platform.isAndroid) {
      lastError = 'إزالة الخلفية متاحة على أندرويد فقط';
      return null;
    }
    if (bytes.isEmpty) {
      lastError = 'الصورة فارغة، اختر صورة أخرى';
      return null;
    }
    SubjectSegmenter? segmenter;
    File? temp;
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        lastError = 'تعذّرت قراءة الصورة، جرّب صورة أخرى';
        return null;
      }
      var image = img.bakeOrientation(decoded);
      if (image.width > 1024 || image.height > 1024) {
        image = img.copyResize(
          image,
          width: image.width >= image.height ? 1024 : null,
          height: image.height > image.width ? 1024 : null,
        );
      }
      final jpeg = img.encodeJpg(image, quality: 92);
      if (jpeg.isEmpty) {
        lastError = 'تعذّرت معالجة الصورة، جرّب صورة أخرى';
        return null;
      }
      final dir = await getTemporaryDirectory();
      temp = File('${dir.path}/bg_remove_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await temp.writeAsBytes(jpeg, flush: true);
      if (!await temp.exists() || await temp.length() == 0) {
        lastError = 'تعذّرت معالجة الصورة، جرّب صورة أخرى';
        return null;
      }
      segmenter = SubjectSegmenter(
        options: SubjectSegmenterOptions(
          enableForegroundConfidenceMask: true,
          enableForegroundBitmap: false,
          enableMultipleSubjects: SubjectResultOptions(enableConfidenceMask: false, enableSubjectBitmap: false),
        ),
      );
      SubjectSegmentationResult? result;
      Object? lastErr;
      // First use may need to download the ML Kit model via Play services.
      for (var i = 0; i < 4 && result == null; i++) {
        try {
          result = await segmenter
              .processImage(InputImage.fromFilePath(temp.path))
              .timeout(const Duration(seconds: 60));
        } catch (e) {
          lastErr = e;
          debugPrint('BackgroundRemover attempt ${i + 1} failed: $e');
          if (i < 3) await Future<void>.delayed(Duration(seconds: 3 * (i + 1)));
        }
      }
      if (result == null) throw lastErr ?? StateError('ML Kit: no result');
      final mask = result.foregroundConfidenceMask;
      if (mask == null || mask.length != image.width * image.height) {
        lastError = 'لم يتم العثور على منتج واضح في الصورة';
        return null;
      }
      final out = img.Image(width: image.width, height: image.height);
      var minX = image.width, minY = image.height, maxX = -1, maxY = -1;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final c = mask[y * image.width + x].clamp(0.0, 1.0);
          final a = ((c - 0.35) / 0.3).clamp(0.0, 1.0);
          final p = image.getPixel(x, y);
          out.setPixelRgb(
            x,
            y,
            (p.r * a + 255 * (1 - a)).round(),
            (p.g * a + 255 * (1 - a)).round(),
            (p.b * a + 255 * (1 - a)).round(),
          );
          if (c > 0.5) {
            if (x < minX) minX = x;
            if (y < minY) minY = y;
            if (x > maxX) maxX = x;
            if (y > maxY) maxY = y;
          }
        }
      }
      if (maxX < 0 || maxX - minX < 8 || maxY - minY < 8) {
        lastError = 'لم يتم العثور على منتج واضح في الصورة';
        return null;
      }
      const pad = 12;
      final x0 = (minX - pad).clamp(0, image.width - 1);
      final y0 = (minY - pad).clamp(0, image.height - 1);
      final x1 = (maxX + pad).clamp(0, image.width - 1);
      final y1 = (maxY + pad).clamp(0, image.height - 1);
      final cropped = img.copyCrop(out, x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1);
      return Uint8List.fromList(img.encodeJpg(cropped, quality: 92));
    } catch (e) {
      debugPrint('BackgroundRemover failed: $e');
      lastError = 'تحقق من الاتصال بالإنترنت لتنزيل نموذج إزالة الخلفية ثم حاول مجدداً';
      return null;
    } finally {
      await segmenter?.close();
      try { await temp?.delete(); } catch (_) {}
    }
  }
}
