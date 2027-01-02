-- حاضر — دفتر الحسابات المحمي بكود لكل محل (المرحلة أ: إضافة فقط)
-- لا يُلغي أي صلاحية قائمة، فلا يتعطل شيء في النسخ المنشورة الآن.
-- كل دالة ترجع jsonb فيه status، ولا ترمي استثناء قبل تسجيل المحاولة،
-- حتى تبقى محاولات الكود الخاطئ محفوظة ويشتغل حد المحاولات فعلاً.

create extension if not exists pgcrypto;

-- 1) الأكواد: كود لكل محل، مخزّن bcrypt فقط
create table if not exists public.ledger_codes (
  branch_id  int primary key,
  code_hash  text not null,
  updated_at timestamptz not null default now()
);

-- 2) توكن إعداد أول مرة (صف لكل محل، يُستهلك بعد التعيين)
create table if not exists public.ledger_setup (
  branch_id  int primary key,
  token_hash text not null,
  used       boolean not null default false,
  created_at timestamptz not null default now()
);

-- 3) المحاولات: حد 5 أخطاء في 15 دقيقة لكل محل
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

-- 4) التحقق: يسجّل المحاولة ويرجع حالة، ولا يرمي استثناء (فتبقى المحاولة محفوظة)
create or replace function public.ledger_verify(p_branch int, p_code text)
returns text
language plpgsql security definer set search_path = public, extensions
as $$
declare fails int; v_ok boolean;
begin
  if p_branch is null or coalesce(length(p_code), 0) < 4 then
    return 'bad_input';
  end if;
  select count(*) into fails
    from public.ledger_attempts
   where branch_id = p_branch and ok = false and at > now() - interval '15 minutes';
  if fails >= 5 then
    return 'too_many_attempts';
  end if;
  select exists (
    select 1 from public.ledger_codes c
     where c.branch_id = p_branch and c.code_hash = crypt(p_code, c.code_hash)
  ) into v_ok;
  insert into public.ledger_attempts(branch_id, ok) values (p_branch, v_ok);
  if v_ok then return 'ok'; end if;
  return 'wrong_code';
end $$;

-- 5) هل الجهاز تابع لهذا المحل؟ (الديون لا تُقرأ ولا تُعدَّل من محل آخر)
create or replace function public.ledger_device_in_branch(p_device text, p_branch int)
returns boolean
language plpgsql security definer set search_path = public, extensions
as $$
begin
  return exists (
    select 1 from public.credit_accounts a
     where a.device_id = p_device and coalesce(a.branch_id, p_branch) = p_branch
  );
end $$;

-- 6) أول تعيين للكود عبر توكن الإعداد
create or replace function public.ledger_bootstrap(p_branch int, p_token text, p_new_code text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare s public.ledger_setup;
begin
  select * into s from public.ledger_setup where branch_id = p_branch;
  if s is null or s.used then return jsonb_build_object('status', 'no_setup'); end if;
  if s.token_hash <> crypt(p_token, s.token_hash) then
    insert into public.ledger_attempts(branch_id, ok) values (p_branch, false);
    return jsonb_build_object('status', 'wrong_token');
  end if;
  if coalesce(length(p_new_code), 0) < 4 then return jsonb_build_object('status', 'short_code'); end if;
  insert into public.ledger_codes(branch_id, code_hash)
       values (p_branch, crypt(p_new_code, gen_salt('bf', 10)))
  on conflict (branch_id) do update set code_hash = excluded.code_hash, updated_at = now();
  update public.ledger_setup set used = true where branch_id = p_branch;
  return jsonb_build_object('status', 'ok');
end $$;

-- 7) تغيير الكود: يحتاج الكود الحالي
create or replace function public.ledger_set_code(p_branch int, p_old_code text, p_new_code text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare st text;
begin
  st := public.ledger_verify(p_branch, p_old_code);
  if st <> 'ok' then return jsonb_build_object('status', st); end if;
  if coalesce(length(p_new_code), 0) < 4 then return jsonb_build_object('status', 'short_code'); end if;
  update public.ledger_codes
     set code_hash = crypt(p_new_code, gen_salt('bf', 10)), updated_at = now()
   where branch_id = p_branch;
  return jsonb_build_object('status', 'ok');
end $$;

-- 8) فتح الدفتر: الحسابات والديون لهذا المحل فقط
create or replace function public.ledger_open(p_branch int, p_code text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare st text; rows jsonb;
begin
  st := public.ledger_verify(p_branch, p_code);
  if st <> 'ok' then return jsonb_build_object('status', st); end if;
  select coalesce(jsonb_agg(x order by x->>'customer_name'), '[]'::jsonb) into rows from (
    select jsonb_build_object(
      'device_id', a.device_id,
      'customer_name', a.customer_name,
      'enabled', a.enabled,
      'monthly_limit', a.monthly_limit,
      'balance', coalesce((
        select sum(case when e.kind = 'settlement' then -e.amount else e.amount end)
          from public.credit_entries e
         where e.device_id = a.device_id
           and coalesce(e.branch_id, p_branch) = p_branch
      ), 0)
    ) as x
    from public.credit_accounts a
    where coalesce(a.branch_id, p_branch) = p_branch
  ) t;
  return jsonb_build_object('status', 'ok', 'rows', rows);
end $$;

-- 9) إنشاء أو تعديل حساب آجل داخل المحل نفسه
create or replace function public.ledger_upsert_account(
  p_branch int, p_code text, p_device text, p_name text, p_enabled boolean, p_limit numeric)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare st text;
begin
  st := public.ledger_verify(p_branch, p_code);
  if st <> 'ok' then return jsonb_build_object('status', st); end if;
  if p_device is null or p_device = '' then return jsonb_build_object('status', 'bad_input'); end if;
  update public.credit_accounts
     set customer_name = p_name, enabled = p_enabled, monthly_limit = p_limit,
         branch_id = coalesce(branch_id, p_branch)
   where device_id = p_device and coalesce(branch_id, p_branch) = p_branch;
  if found then return jsonb_build_object('status', 'ok'); end if;
  if exists (select 1 from public.credit_accounts where device_id = p_device) then
    return jsonb_build_object('status', 'wrong_branch');
  end if;
  insert into public.credit_accounts(device_id, customer_name, enabled, monthly_limit, branch_id)
       values (p_device, p_name, p_enabled, p_limit, p_branch);
  return jsonb_build_object('status', 'ok');
end $$;

-- 10) حركات حساب واحد داخل المحل
create or replace function public.ledger_entries(p_branch int, p_code text, p_device text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare st text; rows jsonb;
begin
  st := public.ledger_verify(p_branch, p_code);
  if st <> 'ok' then return jsonb_build_object('status', st); end if;
  if not public.ledger_device_in_branch(p_device, p_branch) then
    return jsonb_build_object('status', 'wrong_branch');
  end if;
  select coalesce(jsonb_agg(jsonb_build_object(
           'amount', e.amount, 'kind', e.kind, 'note', e.note,
           'order_id', e.order_id, 'created_at', e.created_at) order by e.created_at desc), '[]'::jsonb)
    into rows
    from public.credit_entries e
   where e.device_id = p_device and coalesce(e.branch_id, p_branch) = p_branch;
  return jsonb_build_object('status', 'ok', 'rows', rows);
end $$;

-- 11) تصفية نهاية الشهر داخل المحل
create or replace function public.ledger_settle(p_branch int, p_code text, p_device text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare st text; bal numeric;
begin
  st := public.ledger_verify(p_branch, p_code);
  if st <> 'ok' then return jsonb_build_object('status', st); end if;
  if not public.ledger_device_in_branch(p_device, p_branch) then
    return jsonb_build_object('status', 'wrong_branch');
  end if;
  select coalesce(sum(case when kind = 'settlement' then -amount else amount end), 0)
    into bal
    from public.credit_entries
   where device_id = p_device and coalesce(branch_id, p_branch) = p_branch;
  if bal <= 0 then return jsonb_build_object('status', 'ok', 'settled', 0); end if;
  insert into public.credit_entries(device_id, amount, kind, note, branch_id)
       values (p_device, bal, 'settlement', 'تصفية نهاية الشهر', p_branch);
  return jsonb_build_object('status', 'ok', 'settled', bal);
end $$;

-- 12) إضافة حركة (عند إتمام طلب آجل) داخل المحل
create or replace function public.ledger_add_entry(
  p_branch int, p_code text, p_device text, p_amount numeric, p_kind text, p_order text, p_note text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare st text;
begin
  st := public.ledger_verify(p_branch, p_code);
  if st <> 'ok' then return jsonb_build_object('status', st); end if;
  if not public.ledger_device_in_branch(p_device, p_branch) then
    return jsonb_build_object('status', 'wrong_branch');
  end if;
  insert into public.credit_entries(device_id, amount, kind, note, order_id, branch_id)
       values (p_device, p_amount, coalesce(p_kind, 'charge'), p_note, p_order, p_branch);
  return jsonb_build_object('status', 'ok');
end $$;

-- 13) رؤية العميل لحسابه هو فقط، بلا كود، ومحصورة بفرع حسابه
create or replace function public.ledger_my_account(p_device text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare acc record; bal numeric;
begin
  select * into acc from public.credit_accounts where device_id = p_device limit 1;
  if not found then return jsonb_build_object('status', 'none'); end if;
  select coalesce(sum(case when kind = 'settlement' then -amount else amount end), 0)
    into bal
    from public.credit_entries
   where device_id = p_device
     and (branch_id is null or branch_id = acc.branch_id);
  return jsonb_build_object('status', 'ok', 'enabled', acc.enabled,
                            'monthly_limit', acc.monthly_limit, 'balance', bal);
end $$;

create or replace function public.ledger_my_entries(p_device text)
returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare acc record; rows jsonb;
begin
  select * into acc from public.credit_accounts where device_id = p_device limit 1;
  if not found then return jsonb_build_object('status', 'none', 'rows', '[]'::jsonb); end if;
  select coalesce(jsonb_agg(jsonb_build_object(
           'amount', e.amount, 'kind', e.kind, 'note', e.note, 'created_at', e.created_at)
           order by e.created_at desc), '[]'::jsonb)
    into rows
    from public.credit_entries e
   where e.device_id = p_device and (e.branch_id is null or e.branch_id = acc.branch_id);
  return jsonb_build_object('status', 'ok', 'rows', rows);
end $$;

-- 14) الصلاحيات: سحب من public أولاً ثم منح للعميل والدوال الداخلية فقط
revoke all on function public.ledger_verify(int, text) from public, anon, authenticated;
revoke all on function public.ledger_device_in_branch(text, int) from public, anon, authenticated;
revoke all on function public.ledger_bootstrap(int, text, text) from public;
revoke all on function public.ledger_set_code(int, text, text) from public;
revoke all on function public.ledger_open(int, text) from public;
revoke all on function public.ledger_upsert_account(int, text, text, text, boolean, numeric) from public;
revoke all on function public.ledger_entries(int, text, text) from public;
revoke all on function public.ledger_settle(int, text, text) from public;
revoke all on function public.ledger_add_entry(int, text, text, numeric, text, text, text) from public;
revoke all on function public.ledger_my_account(text) from public;
revoke all on function public.ledger_my_entries(text) from public;

grant execute on function public.ledger_bootstrap(int, text, text) to anon, authenticated;
grant execute on function public.ledger_set_code(int, text, text) to anon, authenticated;
grant execute on function public.ledger_open(int, text) to anon, authenticated;
grant execute on function public.ledger_upsert_account(int, text, text, text, boolean, numeric) to anon, authenticated;
grant execute on function public.ledger_entries(int, text, text) to anon, authenticated;
grant execute on function public.ledger_settle(int, text, text) to anon, authenticated;
grant execute on function public.ledger_add_entry(int, text, text, numeric, text, text, text) to anon, authenticated;
grant execute on function public.ledger_my_account(text) to anon, authenticated;
grant execute on function public.ledger_my_entries(text) to anon, authenticated;

-- ===== المرحلة ب (لا تُنفَّذ إلا بعد نشر بناءات تقرأ من الدوال) =====
-- revoke all on public.credit_accounts, public.credit_entries from anon, authenticated;
-- alter table public.credit_accounts enable row level security;
-- alter table public.credit_entries  enable row level security;
