// دالة الحافة الوحيدة التي تلمس دفتر الحسابات.
// لا تُرجع أي بيانات إلا بعد التحقق من رمز الإدمن على السيرفر (سر الدالة)،
// والمفتاح المستخدم هنا هو مفتاح الخدمة ولا يخرج للعميل أبداً.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-ledger-pin',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
}

// مقارنة بزمن ثابت حتى لا يُستنتج الرمز من فرق التوقيت.
function pinMatches(given: string, expected: string): boolean {
  if (given.length !== expected.length) return false;
  let diff = 0;
  for (let i = 0; i < given.length; i++) diff |= given.charCodeAt(i) ^ expected.charCodeAt(i);
  return diff === 0;
}

const str = (v: unknown, max: number) => (typeof v === 'string' ? v.trim().slice(0, max) : '');
const num = (v: unknown) => (typeof v === 'number' ? v : Number.parseFloat(String(v ?? '')));

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'method' }, 405);

  const expected = Deno.env.get('LEDGER_PIN') ?? '';
  const given = req.headers.get('x-ledger-pin') ?? '';
  if (!expected || !given || !pinMatches(given, expected)) {
    // رد واحد موحّد، بدون تفصيل يساعد على التخمين.
    return json({ error: 'unauthorized' }, 401);
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ error: 'bad_json' }, 400);
  }

  const admin = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    { auth: { persistSession: false } },
  );

  const branch = Number(body.branch_id);
  if (branch !== 1 && branch !== 2) return json({ error: 'bad_branch' }, 400);
  const action = str(body.action, 32);

  if (action === 'customers') {
    const { data, error } = await admin
      .from('debt_ledger_balances')
      .select('id, branch_id, name, phone, balance, last_entry_at')
      .eq('branch_id', branch)
      .order('name');
    if (error) return json({ error: 'db' }, 500);
    return json({ customers: data ?? [] });
  }

  if (action === 'entries') {
    const customerId = str(body.customer_id, 64);
    if (!customerId) return json({ error: 'bad_customer' }, 400);
    const { data, error } = await admin
      .from('debt_ledger_entries')
      .select('id, customer_id, kind, amount, note, created_at')
      .eq('customer_id', customerId)
      .eq('branch_id', branch)
      .order('created_at', { ascending: false })
      .limit(500);
    if (error) return json({ error: 'db' }, 500);
    return json({ entries: data ?? [] });
  }

  if (action === 'add_customer') {
    const name = str(body.name, 80);
    const phone = str(body.phone, 15).replace(/[^0-9]/g, '');
    if (name.length < 2) return json({ error: 'bad_name' }, 400);
    const { data, error } = await admin
      .from('debt_ledger_customers')
      .insert({ branch_id: branch, name, phone: phone || null })
      .select('id')
      .single();
    if (error) return json({ error: 'db' }, 500);
    return json({ customer_id: data.id });
  }

  if (action === 'add_entry') {
    const customerId = str(body.customer_id, 64);
    const kind = str(body.kind, 10);
    const amount = num(body.amount);
    const note = str(body.note, 300);
    if (!customerId) return json({ error: 'bad_customer' }, 400);
    if (kind !== 'debt' && kind !== 'payment') return json({ error: 'bad_kind' }, 400);
    if (!Number.isFinite(amount) || amount <= 0 || amount > 100000000) return json({ error: 'bad_amount' }, 400);
    const { data: owner } = await admin
      .from('debt_ledger_customers')
      .select('id, branch_id')
      .eq('id', customerId)
      .maybeSingle();
    if (!owner || owner.branch_id !== branch) return json({ error: 'not_found' }, 404);
    const { data, error } = await admin
      .from('debt_ledger_entries')
      .insert({ customer_id: customerId, branch_id: branch, kind, amount, note: note || null })
      .select('id')
      .single();
    if (error) return json({ error: 'db' }, 500);
    return json({ entry_id: data.id });
  }

  if (action === 'delete_entry') {
    const entryId = str(body.entry_id, 64);
    if (!entryId) return json({ error: 'bad_entry' }, 400);
    const { error } = await admin
      .from('debt_ledger_entries')
      .delete()
      .eq('id', entryId)
      .eq('branch_id', branch);
    if (error) return json({ error: 'db' }, 500);
    return json({ deleted: true });
  }

  return json({ error: 'bad_action' }, 400);
});
