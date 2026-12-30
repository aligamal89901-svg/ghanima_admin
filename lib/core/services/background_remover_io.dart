import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:image/image.dart' as img;

/// إزالة خلفية صورة المنتج على Android بـ ML Kit Subject Segmentation
/// (مجاني، على الجهاز، دون أي خادم/مفتاح)، ثم وضع المنتج مقصوصاً
/// ومتمركزاً على خلفية بيضاء مربعة 1024×1024 قبل الرفع.
/// يعيد null عند أي فشل/عدم دعم لتبقى الصورة الأصلية كما هي.
class BackgroundRemover {
  static String? lastError;
  static bool get isSupported => Platform.isAndroid;

  static Future<Uint8List?> removeToWhite({
    required Uint8List bytes,
    String? filePath,
  }) async {
    lastError = null;
    if (!Platform.isAndroid) { lastError = 'Android only'; return null; }
    File? tempFile;
    SubjectSegmenter? segmenter;
    try {
      var path = filePath;
      if (path == null || path.isEmpty || !File(path).existsSync()) {
        tempFile = File(
          '${Directory.systemTemp.path}/bg_remove_${DateTime.now().microsecondsSinceEpoch}.jpg',
        );
        await tempFile.writeAsBytes(bytes, flush: true);
        path = tempFile.path;
      }
      segmenter = SubjectSegmenter(
        options: SubjectSegmenterOptions(
          enableForegroundBitmap: true,
          enableForegroundConfidenceMask: false,
          enableMultipleSubjects: SubjectResultOptions(
            enableConfidenceMask: false,
            enableSubjectBitmap: false,
          ),
        ),
      );
      // أول استخدام قد ينزّل نموذج ML Kit عبر Play services.
      SubjectSegmentationResult? result;
      Object? lastErr;
      for (var i = 0; i < 4 && result == null; i++) {
        try {
          result = await segmenter.processImage(InputImage.fromFilePath(path)).timeout(const Duration(seconds: 60));
        } catch (e) {
          lastErr = e;
          if (i < 3) await Future<void>.delayed(Duration(seconds: 3 * (i + 1)));
        }
      }
      if (result == null) throw lastErr ?? StateError('ML Kit: no result');
      final foreground = result.foregroundBitmap;
      if (foreground == null || foreground.isEmpty) { lastError = 'ML Kit: empty foreground'; return null; }
      final fg = img.decodeImage(foreground);
      if (fg == null || fg.width < 8 || fg.height < 8) { lastError = 'ML Kit: bad foreground image'; return null; }

      // حدود المنتج الفعلية من قناة الشفافية + التحقق أنه ليس فارغاً.
      var minX = fg.width, minY = fg.height, maxX = -1, maxY = -1;
      var opaque = 0;
      for (final p in fg) {
        if (p.a > 16) {
          opaque++;
          if (p.x < minX) minX = p.x;
          if (p.y < minY) minY = p.y;
          if (p.x > maxX) maxX = p.x;
          if (p.y > maxY) maxY = p.y;
        }
      }
      if (maxX < 0 || opaque < fg.width * fg.height * 0.005) return null;

      final cropped = img.copyCrop(
        fg,
        x: minX,
        y: minY,
        width: maxX - minX + 1,
        height: maxY - minY + 1,
      );
      const size = 1024;
      const maxDim = 840; // المنتج ~82% من الإطار مع هامش أبيض حوله
      final scale = maxDim / math.max(cropped.width, cropped.height);
      final resized = img.copyResize(
        cropped,
        width: math.max(1, (cropped.width * scale).round()),
        height: math.max(1, (cropped.height * scale).round()),
        interpolation: img.Interpolation.average,
      );
      final canvas = img.Image(width: size, height: size, numChannels: 3);
      img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(
        canvas,
        resized,
        dstX: (size - resized.width) ~/ 2,
        dstY: (size - resized.height) ~/ 2,
      );
      return img.encodeJpg(canvas, quality: 90);
    } catch (e) { lastError = e.toString(); return null; } finally {
      try {
        await segmenter?.close();
      } catch (_) {}
      try {
        await tempFile?.delete();
      } catch (_) {}
    }
  }
}
