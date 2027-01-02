-- حاضر — دفتر الحسابات المحمي بكود لكل محل
-- المرحلة أ: إضافة فقط. لا تُلغي وصولاً حالياً، فلا يتعطل شيء في النسخ المنشورة الآن.
-- كل الكود يُتحقق منه في السيرفر داخل دوال security definer، والجداول مقفلة عن anon.

create extension if not exists pgcrypto;

-- 1) مخزن الأكواد: لكل محل صف واحد، الكود مخزّن bcrypt ولا يُقرأ أبداً
create table if not exists public.ledger_codes (
  branch_id  int primary key,
  code_hash  text not null,
  updated_at timestamptz not null default now()
);

-- 2) توكن إعداد أول مرة: يُستهلك بعد أول تعيين كود لكل محل
create table if not exists public.ledger_setup (
  branch_id  int primary key,
  token_hash text not null,
  used       boolean not null default false,
  created_at timestamptz not null default now()
);

-- 3) محاولات الدخول: لحد المحاولات الخاطئة (5 في 15 دقيقة لكل محل)
create table if not exists public.ledger_attempts (
  id        bigserial primary key,
  branch_id int not null,
  ok        boolean not null,
  at        timestamptz not null default now()
);
create index if not exists ledger_attempts_branch_at on public.ledger_attempts (branch_id, at desc);

alter table public.ledger_codes    enable row level security;
alter table public.ledger_setup    enable row level security;
alter table public.ledger_attempts enable row level security;
revoke all on public.ledger_codes, public.ledger_setup, public.ledger_attempts from anon, authenticated;
revoke all on sequence public.ledger_attempts_id_seq from anon, authenticated;

-- 4) التحقق: يرمي استثناء عند الخطأ أو تجاوز المحاولات
create or replace function public.ledger_check(p_branch int, p_code text)
returns void
language plpgsql security definer set search_path = public, extensions
as $$
declare fails int;
begin
  if p_branch is null or coalesce(length(p_code), 0) < 4 then
    raise exception 'bad_input';
  end if;
  select count(*) into fails
    from public.ledger_attempts
   where branch_id = p_branch and ok = false and at > now() - interval '15 minutes';
  if fails >= 5 then
    raise exception 'too_many_attempts';
  end if;
  if exists (select 1 from public.ledger_codes c
              where c.branch_id = p_branch
                and c.code_hash = crypt(p_code, c.code_hash)) then
    insert into public.ledger_attempts(branch_id, ok) values (p_branch, true);
    return;
  end if;
  insert into public.ledger_attempts(branch_id, ok) values (p_branch, false);
  raise exception 'wrong_code';
end $$;
revoke all on function public.ledger_check(int, text) from public, anon, authenticated;

-- 5) أول تعيين للكود: يحتاج توكن الإعداد (يُسلَّم للمالك وحده، لا يمر في الشات)
create or replace function public.ledger_bootstrap(p_branch int, p_token text, p_new_code text)
returns void
language plpgsql security definer set search_path = public, extensions
as $$
declare s public.ledger_setup;
begin
  select * into s from public.ledger_setup where branch_id = p_branch;
  if s is null or s.used then raise exception 'no_setup'; end if;
  if s.token_hash <> crypt(p_token, s.token_hash) then raise exception 'wrong_token'; end if;
  if coalesce(length(p_new_code), 0) < 4 then raise exception 'short_code'; end if;
  insert into public.ledger_codes(branch_id, code_hash)
       values (p_branch, crypt(p_new_code, gen_salt('bf', 10)))
  on conflict (branch_id) do update set code_hash = excluded.code_hash, updated_at = now();
  update public.ledger_setup set used = true where branch_id = p_branch;
end $$;

-- 6) تغيير الكود لاحقاً: يحتاج الكود الحالي
create or replace function public.ledger_set_code(p_branch int, p_old_code text, p_new_code text)
returns void
language plpgsql security definer set search_path = public, extensions
as $$
begin
  perform public.ledger_check(p_branch, p_old_code);
  if coalesce(length(p_new_code), 0) < 4 then raise exception 'short_code'; end if;
  update public.ledger_codes
     set code_hash = crypt(p_new_code, gen_salt('bf', 10)), updated_at = now()
   where branch_id = p_branch;
end $$;

-- 7) قراءة الحسابات والديون: الكود مطلوب
create or replace function public.ledger_accounts(p_branch int, p_code text)
returns table (device_id text, customer_name text, enabled boolean, monthly_limit numeric, balance numeric)
language plpgsql security definer set search_path = public, extensions
as $$
begin
  perform public.ledger_check(p_branch, p_code);
  return query
    select a.device_id, a.customer_name, a.enabled, a.monthly_limit,
           coalesce((select sum(case when e.kind = 'settlement' then -e.amount else e.amount end)
                       from public.credit_entries e
                      where e.device_id = a.device_id), 0)::numeric as balance
      from public.credit_accounts a
     where coalesce(a.branch_id, p_branch) = p_branch
     order by a.created_at desc;
end $$;

-- 8) إنشاء/تعديل حساب آجل
create or replace function public.ledger_upsert_account(
  p_branch int, p_code text, p_device text, p_name text, p_enabled boolean, p_limit numeric)
returns void
language plpgsql security definer set search_path = public, extensions
as $$
begin
  perform public.ledger_check(p_branch, p_code);
  insert into public.credit_accounts(device_id, customer_name, enabled, monthly_limit, branch_id)
       values (p_device, p_name, p_enabled, p_limit, p_branch)
  on conflict (device_id) do update
     set customer_name = excluded.customer_name,
         enabled = excluded.enabled,
         monthly_limit = excluded.monthly_limit,
         branch_id = coalesce(public.credit_accounts.branch_id, excluded.branch_id);
end $$;

-- 9) حركات حساب واحد
create or replace function public.ledger_entries(p_branch int, p_code text, p_device text)
returns table (id bigint, amount numeric, kind text, note text, order_id text, created_at timestamptz)
language plpgsql security definer set search_path = public, extensions
as $$
begin
  perform public.ledger_check(p_branch, p_code);
  return query
    select e.id, e.amount, e.kind, e.note, e.order_id, e.created_at
      from public.credit_entries e
     where e.device_id = p_device
     order by e.created_at desc;
end $$;

-- 10) تصفية نهاية الشهر
create or replace function public.ledger_settle(p_branch int, p_code text, p_device text)
returns numeric
language plpgsql security definer set search_path = public, extensions
as $$
declare bal numeric;
begin
  perform public.ledger_check(p_branch, p_code);
  select coalesce(sum(case when kind = 'settlement' then -amount else amount end), 0)
    into bal from public.credit_entries where device_id = p_device;
  if bal <= 0 then return 0; end if;
  insert into public.credit_entries(device_id, amount, kind, note, branch_id)
       values (p_device, bal, 'settlement', 'تصفية نهاية الشهر', p_branch);
  return bal;
end $$;

-- 11) إضافة حركة عند إتمام طلب آجل (للطلبات القادمة من المتجر)
create or replace function public.ledger_add_entry(
  p_branch int, p_code text, p_device text, p_amount numeric, p_kind text, p_order text, p_note text)
returns void
language plpgsql security definer set search_path = public, extensions
as $$
begin
  perform public.ledger_check(p_branch, p_code);
  insert into public.credit_entries(device_id, amount, kind, note, order_id, branch_id)
       values (p_device, p_amount, coalesce(p_kind, 'charge'), p_note, p_order, p_branch);
end $$;

-- 12) رؤية العميل لحسابه هو فقط (بلا كود: جهازه هو المفتاح، كما هو اليوم)
create or replace function public.ledger_my_account(p_device text)
returns table (enabled boolean, monthly_limit numeric, balance numeric)
language plpgsql security definer set search_path = public, extensions
as $$
begin
  return query
    select a.enabled, a.monthly_limit,
           coalesce((select sum(case when e.kind = 'settlement' then -e.amount else e.amount end)
                       from public.credit_entries e where e.device_id = a.device_id), 0)::numeric
      from public.credit_accounts a
     where a.device_id = p_device;
end $$;

create or replace function public.ledger_my_entries(p_device text)
returns table (amount numeric, kind text, note text, created_at timestamptz)
language plpgsql security definer set search_path = public, extensions
as $$
begin
  return query
    select e.amount, e.kind, e.note, e.created_at
      from public.credit_entries e
     where e.device_id = p_device
     order by e.created_at desc;
end $$;

-- 13) الصلاحيات: الدوال فقط، والجداول مقفلة
revoke all on function public.ledger_bootstrap(int, text, text) from public;
revoke all on function public.ledger_set_code(int, text, text) from public;
revoke all on function public.ledger_accounts(int, text) from public;
revoke all on function public.ledger_upsert_account(int, text, text, text, boolean, numeric) from public;
revoke all on function public.ledger_entries(int, text, text) from public;
revoke all on function public.ledger_settle(int, text, text) from public;
revoke all on function public.ledger_add_entry(int, text, text, numeric, text, text, text) from public;
revoke all on function public.ledger_my_account(text) from public;
revoke all on function public.ledger_my_entries(text) from public;

grant execute on function public.ledger_bootstrap(int, text, text) to anon, authenticated;
grant execute on function public.ledger_set_code(int, text, text) to anon, authenticated;
grant execute on function public.ledger_accounts(int, text) to anon, authenticated;
grant execute on function public.ledger_upsert_account(int, text, text, text, boolean, numeric) to anon, authenticated;
grant execute on function public.ledger_entries(int, text, text) to anon, authenticated;
grant execute on function public.ledger_settle(int, text, text) to anon, authenticated;
grant execute on function public.ledger_add_entry(int, text, text, numeric, text, text, text) to anon, authenticated;
grant execute on function public.ledger_my_account(text) to anon, authenticated;
grant execute on function public.ledger_my_entries(text) to anon, authenticated;

-- ملاحظة: توكن الإعداد يُحسب خارج قاعدة البيانات ويُدرج مشفّراً، مثال الشكل فقط:
-- insert into public.ledger_setup(branch_id, token_hash) values
--   (1, crypt('<التوكن>', gen_salt('bf', 10))),
--   (2, crypt('<التوكن>', gen_salt('bf', 10)));

-- ===== المرحلة ب (لا تُنفَّذ إلا بعد نشر بناءات جديدة تقرأ من الدوال) =====
-- revoke all on public.credit_accounts, public.credit_entries from anon, authenticated;
-- alter table public.credit_accounts enable row level security;
-- alter table public.credit_entries  enable row level security;
