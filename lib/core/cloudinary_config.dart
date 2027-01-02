/// إعدادات Cloudinary — الحساب أنشأه صاحب المتجر بنفسه (خطة مجانية، بلا بطاقة).
/// الرفع غير موقّع (unsigned) من التطبيق مباشرة، فلا مفاتيح سرية في الكود.
///
/// ما دام اسم الـ preset فاضياً، يبقى الرفع على Supabase Storage كما هو اليوم؛
/// وبمجرد وضع الاسم يتحوّل كل رفع صور/فيديو المنتجات إلى Cloudinary من مكان واحد.
class CloudinaryConfig {
  static const String cloudName = 'pkl46mop';

  /// اسم الـ Upload Preset غير الموقّع (Settings ← Upload ← Add upload preset).
  static const String uploadPreset = 'ghanima_unsigned';

  static bool get isConfigured =>
      cloudName.trim().isNotEmpty && uploadPreset.trim().isNotEmpty;
}
