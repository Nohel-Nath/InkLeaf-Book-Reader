-- =====================================================================
-- InkLeaf: reading progress (Home shows "Page 30 of 70, 43%")
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.
--
-- Requires: public.books (from add_classic_book.sql).
--
-- One row per reader and book. Progress is always the reader's own, even for
-- a classic that every reader can open, so one reader never sees another's.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Table
-- ---------------------------------------------------------------------
create table if not exists public.reading_progress (
  user_id     uuid not null references auth.users (id) on delete cascade,
  book_id     uuid not null references public.books (id) on delete cascade,
  last_page   integer not null default 1
                check (last_page >= 1),
  total_pages integer
                check (total_pages is null or total_pages >= 1),
  page_offset double precision not null default 0
                check (page_offset between 0 and 1),
  zoom        double precision not null default 1
                check (zoom > 0),
  is_finished boolean not null default false,
  updated_at  timestamptz not null default now(),
  primary key (user_id, book_id)
);


-- ---------------------------------------------------------------------
-- 2. Keep updated_at honest
-- ---------------------------------------------------------------------
create or replace function public.reading_progress_touch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists reading_progress_touch on public.reading_progress;
create trigger reading_progress_touch
  before update on public.reading_progress
  for each row execute function public.reading_progress_touch();


-- ---------------------------------------------------------------------
-- 3. Row Level Security
-- A reader sees and changes only their own rows, and only for books they
-- are allowed to read. The EXISTS check on public.books runs under the
-- books policies, so a private book of someone else never passes.
-- ---------------------------------------------------------------------
alter table public.reading_progress enable row level security;

drop policy if exists reading_progress_select on public.reading_progress;
drop policy if exists reading_progress_insert on public.reading_progress;
drop policy if exists reading_progress_update on public.reading_progress;
drop policy if exists reading_progress_delete on public.reading_progress;

create policy reading_progress_select on public.reading_progress
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy reading_progress_insert on public.reading_progress
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.books b where b.id = book_id)
  );

create policy reading_progress_update on public.reading_progress
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.books b where b.id = book_id)
  );

create policy reading_progress_delete on public.reading_progress
  for delete to authenticated
  using (user_id = (select auth.uid()));


-- ---------------------------------------------------------------------
-- 4. To try it before the reader screen exists
-- Replace the two ids, then run just this statement. Your user id is under
-- Authentication -> Users; a book id is in Table Editor -> books.
-- Reload Home (pull down) to see "Page 30 of 70".
--
-- insert into public.reading_progress (user_id, book_id, last_page, total_pages)
-- values ('YOUR-USER-ID', 'A-BOOK-ID', 30, 70)
-- on conflict (user_id, book_id)
-- do update set last_page = excluded.last_page,
--               total_pages = excluded.total_pages;
-- ---------------------------------------------------------------------
