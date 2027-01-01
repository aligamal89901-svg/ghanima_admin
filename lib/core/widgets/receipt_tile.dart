import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

/// سطر السند/الملف المرفق مع الطلب.
/// يظهر داخل بطاقة الطلب نفسها (مندوب أو استلام من المتجر)، ويعرض الصورة
/// داخل التطبيق أو يفتح ملف PDF في المتصفح.
class ReceiptTile extends StatelessWidget {
  final String url;
  final String? name;
  final String? currency;

  const ReceiptTile({super.key, required this.url, this.name, this.currency});

  static bool isImage(String u) {
    final l = u.toLowerCase().split('?').first;
    return l.endsWith('.png') ||
        l.endsWith('.jpg') ||
        l.endsWith('.jpeg') ||
        l.endsWith('.webp') ||
        l.endsWith('.gif');
  }

  static bool isPdf(String u) => u.toLowerCase().split('?').first.endsWith('.pdf');

  static String label(String u) => isPdf(u) ? 'ملف PDF' : (isImage(u) ? 'صورة السند' : 'ملف مرفق');

  Future<void> _open(BuildContext context) async {
    final uri = Uri.parse(url);
    if (isImage(url)) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  color: AppColors.surface,
                  child: InteractiveViewer(
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(28),
                        child: Icon(Icons.broken_image_outlined, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('فتح في المتصفح'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('إغلاق'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = [currency, name].where((e) => e != null && e.trim().isNotEmpty).join(' • ');
    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(isPdf(url) ? Icons.picture_as_pdf_outlined : Icons.receipt_long_outlined, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'السند المرفق — ${label(url)}',
                    style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
            Icon(isPdf(url) ? Icons.open_in_new : Icons.visibility_outlined, size: 18, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
