// دفتر الحسابات — دالة الحافة الوحيدة التي تلمس الجدول المغلق.
//
// الهوية: توكن فايربيس (Google sign-in) يُتحقق منه هنا على السيرفر بتوقيع جوجل،
// ثم يُطابق بريد الحساب مع قائمة إدمن سرية (سر الدالة) تحدد فرع كل إدمن.
// الفرع لا يُقرأ من الطلب أبداً: يُؤخذ من القائمة فقط، فإدمن فرع لا يصل لفرع آخر.
//
// الأسرار المطلوبة في سوبابيز (Function secrets):
//   FIREBASE_PROJECT_ID  = ghanima-3b45f
//   ADMIN_ALLOWLIST      = {"someone@example.com": 1}   // بريد → رقم الفرع (1 أو 2)
// مفتاح الخدمة (SUPABASE_SERVICE_ROLE_KEY) يوفره سوبابيز تلقائياً ولا يخرج للعميل.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { createRemoteJWKSet, jwtVerify } from 'https://esm.sh/jose@5';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

const projectId = Deno.env.get('FIREBASE_PROJECT_ID') ?? '';
const jwks = createRemoteJWKSet(
  new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'),
);

const str = (v: unknown, max: number) => (typeof v === 'string' ? v.trim().slice(0, max) : '');
const num = (v: unknown) => (typeof v === 'number' ? v : Number.parseFloat(String(v ?? '')));

/** يتحقق من توكن فايربيس ويرجع البريد، أو null. */
async function verifiedEmail(req: Request): Promise<string | null> {
  const header = req.headers.get('authorization') ?? '';
  const token = header.toLowerCase().startsWith('bearer ') ? header.slice(7).trim() : '';
  if (!token || !projectId) return null;
  try {
    const { payload } = await jwtVerify(token, jwks, {
      issuer: `https://securetoken.google.com/${projectId}`,
      audience: projectId,
    });
    const email = typeof payload.email === 'string' ? payload.email.toLowerCase() : '';
    if (!email || payload.email_verified === false) return null;
    if (typeof payload.exp !== 'number' || payload.exp * 1000 < Date.now()) return null;
    return email;
  } catch {
    return null;
  }
}

/** الفرع المسموح لهذا البريد، من القائمة السرية فقط. */
function branchFor(email: string): number | null {
  const raw = Deno.env.get('ADMIN_ALLOWLIST') ?? '';
  try {
    const map = JSON.parse(raw) as Record<string, unknown>;
    const value = map[email.toLowerCase()];
    const branch = typeof value === 'number' ? value : Number.parseInt(String(value ?? ''), 10);
    return branch === 1 || branch === 2 ? branch : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'method' }, 405);

  const email = await verifiedEmail(req);
  if (!email) return json({ error: 'unauthorized' }, 401);
  const branch = branchFor(email);
  if (branch === null) return json({ error: 'forbidden' }, 403);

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

  // ملاحظة أمنية: لو وصل branch_id في الطلب نتجاهله تماماً.
  const action = str(body.action, 32);

  if (action === 'customers') {
    const { data, error } = await admin
      .from('debt_ledger_balances')
      .select('id, branch_id, name, phone, balance, last_entry_at')
      .eq('branch_id', branch)
      .order('name');
    if (error) return json({ error: 'db' }, 500);
    return json({ branch, customers: data ?? [] });
  }

  if (action === 'entries') {
    const customerId = str(body.customer_id, 64);
    if (!customerId) return json({ error: 'bad_customer' }, 400);
    const { data: owner } = await admin
      .from('debt_ledger_customers')
      .select('id, branch_id')
      .eq('id', customerId)
      .maybeSingle();
    if (!owner || owner.branch_id !== branch) return json({ error: 'not_found' }, 404);
    const { data, error } = await admin
      .from('debt_ledger_entries')
      .select('id, customer_id, kind, amount, note, created_at')
      .eq('customer_id', customerId)
      .order('created_at', { ascending: false })
      .limit(500);
    if (error) return json({ error: 'db' }, 500);
    return json({ branch, entries: data ?? [] });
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
    return json({ branch, customer_id: data.id });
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
    return json({ branch, entry_id: data.id });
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
    return json({ branch, deleted: true });
  }

  return json({ error: 'bad_action' }, 400);
});
