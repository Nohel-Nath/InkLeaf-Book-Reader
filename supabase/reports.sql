-- =====================================================================
-- Reports
--
-- A reader flags an item in Explore ("It copies a published book", ...).
-- Only the admin can read and decide reports; readers can only add their
-- own. Deleting a book or an account removes its reports (cascade).
--
-- Run once in the Supabase SQL editor (after add_classic_book.sql, which
-- creates public.books and public.is_admin()). Safe to run again.
-- =====================================================================

create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users (id) on delete cascade,
  book_id     uuid not null references public.books (id) on delete cascade,
  reason      text not null
                check (char_length(btrim(reason)) between 1 and 200),
  details     text
                check (details is null or char_length(details) <= 1000),
  status      text not null default 'open'
                check (status in ('open', 'dismissed', 'removed')),
  created_at  timestamptz not null default now()
);

create index if not exists reports_status_book_idx
  on public.reports (status, book_id);

alter table public.reports enable row level security;

drop policy if exists reports_insert on public.reports;
drop policy if exists reports_select on public.reports;
drop policy if exists reports_update on public.reports;

-- Add: your own report, on a book you are allowed to see (the books policy
-- applies inside this check), always starting as open.
create policy reports_insert on public.reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and status = 'open'
    and exists (select 1 from public.books b where b.id = book_id)
  );

-- Read and decide: admin only.
create policy reports_select on public.reports
  for select to authenticated
  using (public.is_admin());

create policy reports_update on public.reports
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());
