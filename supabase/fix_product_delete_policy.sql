-- Run once in Supabase SQL Editor: admin app uses anon key + PIN, insert/update are allowed but delete was blocked by RLS (0 rows).
drop policy if exists "products_delete_anon" on public.products;
create policy "products_delete_anon" on public.products for delete to anon, authenticated using (true);
grant delete on public.products to anon, authenticated;
