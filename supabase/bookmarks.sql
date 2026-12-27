-- =====================================================================
-- InkLeaf: bookmarks (the ribbon in the Reader and the
-- Bookmarks tab of the Pages screen)
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.
--
-- Requires: public.books (from add_classic_book.sql).
--
-- A reader's bookmarks are always their own, even for a classic that every
-- reader can open, so one reader never sees another's.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Table
-- One row per reader, book and page: bookmarking the same page twice is
-- refused by the unique rule, not stored twice.
-- ---------------------------------------------------------------------
create table if not exists public.bookmarks (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  book_id    uuid not null references public.books (id) on delete cascade,
  page       integer not null
               check (page >= 1),
  label      text
               check (label is null or char_length(label) <= 200),
  created_at timestamptz not null default now(),
  unique (user_id, book_id, page)
);

create index if not exists bookmarks_user_book_idx
  on public.bookmarks (user_id, book_id, page);


-- ---------------------------------------------------------------------
-- 2. Row Level Security
-- A reader sees and changes only their own rows, and adds one only for a
-- book they are allowed to read. The EXISTS check on public.books runs
-- under the books policies, so a private book of someone else never passes.
-- ---------------------------------------------------------------------
alter table public.bookmarks enable row level security;

drop policy if exists bookmarks_select on public.bookmarks;
drop policy if exists bookmarks_insert on public.bookmarks;
drop policy if exists bookmarks_delete on public.bookmarks;

create policy bookmarks_select on public.bookmarks
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy bookmarks_insert on public.bookmarks
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.books b where b.id = book_id)
  );

create policy bookmarks_delete on public.bookmarks
  for delete to authenticated
  using (user_id = (select auth.uid()));
