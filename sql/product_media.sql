-- ===== صور وفيديو متعددة للمنتج — إضافي فقط =====
-- لا يغيّر image_url ولا أي قراءة قائمة، ولا يحتاج تعديل بناءات قديمة.
-- قاعدة التعيين: الغلاف = images[0] إن وُجد، وإلا image_url كما هو اليوم.
-- لا ننسخ image_url إلى images حتى لا تتضاعف أحجام الصفوف المدفوعة مسبقاً (base64).

alter table public.products
  add column if not exists images jsonb not null default '[]'::jsonb,
  add column if not exists videos jsonb not null default '[]'::jsonb;

comment on column public.products.images is
  'روابط صور المنتج (R2)؛ الأولى هي الغلاف. image_url يبقى للتوافق مع البناءات القديمة وشبكة العميل.';
comment on column public.products.videos is
  'روابط فيديوهات المنتج (R2).';

-- لا RLS جديد: الجدول مقروء بالمفتاح العام كما هو، والكتابة تبقى كسابقتها.
