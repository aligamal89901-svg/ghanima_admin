-- دفتر الحسابات (دين العملاء) — جدول مغلق تماماً.
-- RLS مفعّل ولا توجد أي سياسة: لا anon ولا authenticated يقدر يقرأ أو يكتب.
-- كل قراءة/كتابة تمر عبر دالة الحافة ledger وهي الوحيدة التي تملك مفتاح الخدمة.
-- شغّل هذا الملف من SQL Editor في لوحة سوبابيز.

create extension if not exists pgcrypto;

create table if not exists public.debt_ledger_customers (
  id uuid primary key default gen_random_uuid(),
  branch_id int not null check (branch_id in (1, 2)),
  name text not null check (length(btrim(name)) between 2 and 80),
  phone text check (phone is null or phone ~ '^[0-9]{6,15}$'),
  created_at timestamptz not null default now(),
  created_by text not null default 'admin'
);

create table if not exists public.debt_ledger_entries (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.debt_ledger_customers(id) on delete cascade,
  branch_id int not null check (branch_id in (1, 2)),
  kind text not null check (kind in ('debt', 'payment')),
  amount numeric(12, 2) not null check (amount > 0 and amount <= 100000000),
  note text check (note is null or length(note) <= 300),
  created_at timestamptz not null default now(),
  created_by text not null default 'admin'
);

create index if not exists debt_ledger_customers_branch_idx
  on public.debt_ledger_customers (branch_id, name);
create index if not exists debt_ledger_entries_customer_idx
  on public.debt_ledger_entries (customer_id, created_at desc);

alter table public.debt_ledger_customers enable row level security;
alter table public.debt_ledger_entries enable row level security;
alter table public.debt_ledger_customers force row level security;
alter table public.debt_ledger_entries force row level security;

-- تأكيد: لا توجد أي سياسة. أي وصول بـ anon أو authenticated يرجع صفر صفوف/خطأ.
revoke all on public.debt_ledger_customers from anon, authenticated;
revoke all on public.debt_ledger_entries from anon, authenticated;

-- رصيد كل عميل في فرعه (يستخدمها الإدمن عبر الدالة فقط).
create or replace view public.debt_ledger_balances
with (security_invoker = true) as
select c.id,
       c.branch_id,
       c.name,
       c.phone,
       coalesce(sum(case when e.kind = 'debt' then e.amount else -e.amount end), 0) as balance,
       max(e.created_at) as last_entry_at
from public.debt_ledger_customers c
left join public.debt_ledger_entries e on e.customer_id = c.id
group by c.id, c.branch_id, c.name, c.phone;
